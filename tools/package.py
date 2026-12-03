#!/usr/bin/env python3
"""Builds the release ZIP and its SHA-256 checksum.

The archive holds exactly one top level folder, GuildEssentialsERROR, with the TOC at
its root - the layout the client and the CurseForge app expect. Timestamps are fixed so
rebuilding the same sources produces an identical archive.
"""
import hashlib
import os
import sys
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ADDON_NAME = "GuildEssentialsERROR"
ADDON_DIR = os.path.join(ROOT, ADDON_NAME)
TOC = os.path.join(ADDON_DIR, ADDON_NAME + ".toc")
DIST = os.path.join(ROOT, "dist")

FIXED_TIME = (2026, 12, 3, 0, 0, 0)
EXCLUDED_NAMES = {".DS_Store", "Thumbs.db"}
EXCLUDED_SUFFIXES = (".zip", ".sha256", ".swp", "~")


def version():
    with open(TOC, encoding="utf-8") as handle:
        for line in handle:
            if line.startswith("## Version:"):
                return line.split(":", 1)[1].strip()
    raise SystemExit("TOC has no Version field")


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

    size = os.path.getsize(archive)
    print(f"{os.path.relpath(archive, ROOT)}")
    print(f"  files:    {len(entries)}")
    print(f"  size:     {size} bytes ({size / 1024:.1f} KiB)")
    print(f"  sha256:   {checksum}")
    return 0


if __name__ == "__main__":
    sys.exit(build())
