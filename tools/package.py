#!/usr/bin/env python3
"""Builds the release ZIP and its SHA-256 checksum.

The archive holds exactly one top level folder, GuildEssentialsERROR, with the TOC at
its root - the layout the client and the CurseForge app expect. Timestamps are fixed so
rebuilding the same sources produces an identical archive.
"""
import hashlib
import html
import os
import re
import sys
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ADDON_NAME = "GuildEssentialsERROR"
ADDON_DIR = os.path.join(ROOT, ADDON_NAME)
TOC = os.path.join(ADDON_DIR, ADDON_NAME + ".toc")
DIST = os.path.join(ROOT, "dist")

CHANGELOG = os.path.join(ROOT, "CHANGELOG.md")

FIXED_TIME = (2026, 12, 3, 0, 0, 0)
EXCLUDED_NAMES = {".DS_Store", "Thumbs.db"}
EXCLUDED_SUFFIXES = (".zip", ".sha256", ".swp", "~")


def version():
    with open(TOC, encoding="utf-8") as handle:
        for line in handle:
            if line.startswith("## Version:"):
                return line.split(":", 1)[1].strip()
    raise SystemExit("TOC has no Version field")


def changelog_section(version_string):
    """Returns the CHANGELOG body for one version, so the release page cannot go stale."""
    try:
        with open(CHANGELOG, encoding="utf-8") as handle:
            text = handle.read()
    except OSError:
        return []
    heading = f"## [{version_string}]"
    start = text.find(heading)
    if start < 0:
        return []
    body = text.find("\n", start) + 1
    end = text.find("\n## [", body)
    section = text[body:] if end < 0 else text[body:end]
    return [line.rstrip() for line in section.strip().splitlines()]


def render_section(lines):
    """Turns the CHANGELOG section into small HTML. Source line wrapping is joined back up."""
    blocks = []
    for line in lines:
        text = line.strip()
        if not text:
            continue
        if text.startswith("### "):
            blocks.append(["h", text[4:]])
        elif text.startswith("- "):
            blocks.append(["li", text[2:]])
        elif blocks and blocks[-1][0] in ("li", "p"):
            blocks[-1][1] = blocks[-1][1] + " " + text
        else:
            blocks.append(["p", text])

    def inline(value):
        value = html.escape(value, quote=False)
        value = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", value)
        return re.sub(r"`(.+?)`", r"<code>\1</code>", value)

    out, in_list = [], False
    for kind, text in blocks:
        if kind == "li":
            if not in_list:
                out.append('<ul class="muted">')
                in_list = True
            out.append(f"<li>{inline(text)}</li>")
            continue
        if in_list:
            out.append("</ul>")
            in_list = False
        out.append(f"<h2>{inline(text)}</h2>" if kind == "h" else f'<p class="muted">{inline(text)}</p>')
    if in_list:
        out.append("</ul>")
    return "\n".join(out)


LANDING = """<!doctype html>
<meta charset="utf-8">
<title>GuildEssentials.ERROR {version}</title>
<style>
 body{{background:#111114;color:#edeae3;font-family:system-ui,sans-serif;padding:40px;line-height:1.55;max-width:800px}}
 a{{color:#f5d17a}} code{{background:#1d1d21;padding:2px 6px;border-radius:3px;font-size:13px}}
 .muted{{color:#9e9c95;font-size:13px}} h2{{margin-top:32px;font-size:16px;color:#f5d17a}}
 ul{{padding-left:22px}} li{{margin:4px 0}}
</style>
<h1>GuildEssentials.ERROR {version}</h1>
<p><a href="{archive}">{archive}</a><br>
<span class="muted">sha256 <code>{checksum}</code></span></p>
<p><a href="{archive}.sha256">checksum file</a></p>
{body}
"""


def write_landing(version_string, archive_name, checksum):
    page = LANDING.format(
        version=version_string,
        archive=archive_name,
        checksum=checksum,
        body=render_section(changelog_section(version_string)),
    )
    with open(os.path.join(DIST, "index.html"), "w", encoding="utf-8", newline="\n") as handle:
        handle.write(page)


def collect():
    entries = []
    for base, dirs, names in os.walk(ADDON_DIR):
        dirs.sort()
        for name in sorted(names):
            if name in EXCLUDED_NAMES or name.endswith(EXCLUDED_SUFFIXES):
                continue
            path = os.path.join(base, name)
            relative = os.path.relpath(path, ADDON_DIR).replace(os.sep, "/")
            entries.append((path, f"{ADDON_NAME}/{relative}"))
    return entries


def build():
    version_string = version()
    os.makedirs(DIST, exist_ok=True)
    archive = os.path.join(DIST, f"{ADDON_NAME}-{version_string}.zip")

    entries = collect()
    if not any(name.endswith(".toc") for _, name in entries):
        raise SystemExit("no TOC collected, refusing to package")

    with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as bundle:
        for path, name in entries:
            info = zipfile.ZipInfo(name, FIXED_TIME)
            info.compress_type = zipfile.ZIP_DEFLATED
            info.external_attr = 0o644 << 16
            with open(path, "rb") as handle:
                bundle.writestr(info, handle.read())

    # Verify the structure of what we just wrote.
    with zipfile.ZipFile(archive) as bundle:
        names = bundle.namelist()
        bad = bundle.testzip()
        if bad:
            raise SystemExit(f"archive is corrupt at {bad}")
        if f"{ADDON_NAME}/{ADDON_NAME}.toc" not in names:
            raise SystemExit("TOC is not at the archive root")
        for name in names:
            if not name.startswith(ADDON_NAME + "/"):
                raise SystemExit(f"file outside the addon folder: {name}")
            if name.endswith(("/.gitignore", ".pkgmeta")) or "/tests/" in name or "/docs/" in name:
                raise SystemExit(f"development file leaked into the archive: {name}")

    digest = hashlib.sha256()
    with open(archive, "rb") as handle:
        for block in iter(lambda: handle.read(65536), b""):
            digest.update(block)
    checksum = digest.hexdigest()
    checksum_path = archive + ".sha256"
    with open(checksum_path, "w", encoding="utf-8", newline="\n") as handle:
        handle.write(f"{checksum}  {os.path.basename(archive)}\n")

    write_landing(version_string, os.path.basename(archive), checksum)

    size = os.path.getsize(archive)
    print(f"{os.path.relpath(archive, ROOT)}")
    print(f"  files:    {len(entries)}")
    print(f"  size:     {size} bytes ({size / 1024:.1f} KiB)")
    print(f"  sha256:   {checksum}")
    return 0


if __name__ == "__main__":
    sys.exit(build())
