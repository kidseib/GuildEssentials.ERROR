#!/usr/bin/env python3
"""Static checks for the GuildEssentials.ERROR addon folder.

Verifies the TOC, the packaging metadata, that every file is listed, that every Lua
file compiles with Lua 5.1, and that no forbidden client API or debugging leftover
slipped in. Exit code 1 on any error, so it can gate CI.
"""
import os
import re
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ADDON_DIR = os.path.join(ROOT, "GuildEssentialsERROR")
TOC_PATH = os.path.join(ADDON_DIR, "GuildEssentialsERROR.toc")

REQUIRED_PROJECTS = [
    # (slug, project id, installed folder)
    ("profession-master", "574050", "ProfessionMaster"),
    ("fdb-loot-rolls", "1818063", "FDBLootRolls"),
    ("guildtool", "1791591", "GuildTool"),
]
RECOMMENDED_PROJECTS = [
    ("spoken-english", "Spoken_Quests"),
    ("cheap-upgrades", "CheapUpgrades"),
    ("layer", "LayerSwap"),
    ("guild-roster-manager", "Guild_Roster_Manager"),
    ("auctionator", "Auctionator"),
    ("dungeonjournal", "ForeverDungeonJournal"),
]

FORBIDDEN_PATTERNS = [
    (r"COMBAT_LOG_EVENT_UNFILTERED", "combat log event is restricted on this client"),
    (r"\bGetSpellInfo\s*\(", "removed global, use C_Spell.GetSpellInfo"),
    (r"\bGetItemInfo\s*\(", "removed global, use C_Item.GetItemInfo"),
    (r"\bGetSpellBookItemName\s*\(", "removed global, use C_SpellBook"),
    (r"\bGetNumTalentTabs\s*\(", "removed global, use C_Traits"),
    (r"ChatFrame_OpenChat", "protected chat call"),
    (r"ChatEdit_ActivateChat", "protected chat edit call"),
    (r"C_SuperTrack\.SetSuperTrackedUserWaypoint", "protected waypoint call"),
    (r"\brunsecure\b", "secure snippet execution is unreliable on this client"),
    (r"\bloadstring\b", "no secure snippet dependency allowed"),
    (r"\bio\.(open|read|write|popen)\b", "no file IO in addons"),
    (r"\bos\.(execute|remove|rename|exit)\b", "no OS calls in addons"),
    (r"\brequire\s*\(", "no require in addons; the TOC is the loader"),
    (r"\bdofile\s*\(", "no dofile in addons"),
    (r"\bSetAttribute\s*\(", "no secure attributes"),
    (r"\bTODO\b", "unfinished marker"),
    (r"\bFIXME\b", "unfinished marker"),
]

errors = []
warnings = []


def fail(message):
    errors.append(message)


def warn(message):
    warnings.append(message)


def read(path):
    with open(path, encoding="utf-8") as handle:
        return handle.read()


def expected_version():
    """The single source of truth is the newest changelog heading."""
    with open(os.path.join(ROOT, "CHANGELOG.md"), encoding="utf-8") as handle:
        for line in handle:
            match = re.match(r"## \[([0-9]+\.[0-9]+\.[0-9]+)\]", line)
            if match:
                return match.group(1)
    return "0.0.0"


TOC_VERSION = expected_version()


def check_toc():
    text = read(TOC_PATH)
    lines = [line.strip() for line in text.splitlines() if line.strip()]
    directives = {}
    files = []
    for line in lines:
        if line.startswith("##"):
            key, _, value = line[2:].partition(":")
            directives[key.strip()] = value.strip()
        elif line.startswith("#"):
            continue
        else:
            files.append(line)

    expected = {
        "Interface": "16001",
        "Title": "GuildEssentials.ERROR",
        "Author": "Error.Seib",
        "Version": TOC_VERSION,
        "SavedVariables": "GuildEssentialsERRORDB",
    }
    for key, value in expected.items():
        if directives.get(key) != value:
            fail(f"TOC {key} should be {value!r}, found {directives.get(key)!r}")

    if "Dependencies" in directives:
        fail("TOC must not hard-require third party addons (found ## Dependencies)")

    optional = [part.strip() for part in directives.get("OptionalDeps", "").split(",") if part.strip()]
    for _, _, folder in REQUIRED_PROJECTS:
        if folder not in optional:
            fail(f"OptionalDeps should list {folder} so it loads first when present")
    if len(optional) != 3:
        fail(f"OptionalDeps should list exactly the three essentials, found {optional}")

    for key in ("IconTexture", "Notes", "Category", "X-Website", "X-License", "AddonCompartmentFunc"):
        if key not in directives:
            fail(f"TOC is missing {key}")

    util = read(os.path.join(ADDON_DIR, "Core", "Util.lua"))
    fallback = re.search(r'ns\.version = tostring\(tocField\("Version"\) or "([0-9.]+)"\)', util)
    if not fallback:
        fail("Util.lua is missing the version fallback")
    elif fallback.group(1) != TOC_VERSION:
        fail(f"Util.lua version fallback {fallback.group(1)} does not match TOC {TOC_VERSION}")

    for entry in files:
        path = os.path.join(ADDON_DIR, entry.replace("\\", "/"))
        if not os.path.isfile(path):
            fail(f"TOC lists a missing file: {entry}")
    if not files:
        fail("TOC lists no files")

    listed = {os.path.normpath(entry.replace("\\", "/")) for entry in files}
    for base, _, names in os.walk(ADDON_DIR):
        for name in names:
            relative = os.path.normpath(os.path.relpath(os.path.join(base, name), ADDON_DIR))
            if relative.lower().endswith(".lua") and relative not in listed:
                fail(f"Lua file not loaded by the TOC: {relative}")
            if relative.lower().endswith((".toc", ".lua")) is False and not relative.startswith("Media"):
                warn(f"unexpected file in the addon folder: {relative}")

    return files, directives


def check_lua_syntax(files):
    luac = shutil.which("luac5.1") or shutil.which("luac")
    local = os.path.join(ROOT, "tools", "bin", "luac")
    if not luac and os.path.isfile(local):
        luac = local
    if not luac:
        warn("luac 5.1 not found, syntax check skipped")
        return
    util = read(os.path.join(ADDON_DIR, "Core", "Util.lua"))
    fallback = re.search(r'ns\.version = tostring\(tocField\("Version"\) or "([0-9.]+)"\)', util)
    if not fallback:
        fail("Util.lua is missing the version fallback")
    elif fallback.group(1) != TOC_VERSION:
        fail(f"Util.lua version fallback {fallback.group(1)} does not match TOC {TOC_VERSION}")

    for entry in files:
        if not entry.lower().endswith(".lua"):
            continue
        path = os.path.join(ADDON_DIR, entry.replace("\\", "/"))
        result = subprocess.run([luac, "-p", path], capture_output=True, text=True)
        if result.returncode != 0:
            fail(f"Lua 5.1 syntax error in {entry}: {result.stderr.strip()}")


def check_forbidden_patterns(files):
    util = read(os.path.join(ADDON_DIR, "Core", "Util.lua"))
    fallback = re.search(r'ns\.version = tostring\(tocField\("Version"\) or "([0-9.]+)"\)', util)
    if not fallback:
        fail("Util.lua is missing the version fallback")
    elif fallback.group(1) != TOC_VERSION:
        fail(f"Util.lua version fallback {fallback.group(1)} does not match TOC {TOC_VERSION}")

    for entry in files:
        if not entry.lower().endswith(".lua"):
            continue
        path = os.path.join(ADDON_DIR, entry.replace("\\", "/"))
        text = read(path)
        for pattern, reason in FORBIDDEN_PATTERNS:
            for match in re.finditer(pattern, text):
                line = text[:match.start()].count("\n") + 1
                fail(f"{entry}:{line} {reason} ({match.group(0)})")

        # OnUpdate is only allowed for the minimap drag and for one-shot work that removes
        # itself. A handler that clears OnUpdate in the same file is a single frame of work,
        # not a loop.
        self_clearing = 'SetScript("OnUpdate", nil)' in text
        for match in re.finditer(r'SetScript\(\s*"OnUpdate"', text):
            line = text[:match.start()].count("\n") + 1
            normalized = entry.replace("\\", "/")
            if normalized == "Modules/Minimap.lua" or self_clearing:
                continue
            fail(f"{entry}:{line} OnUpdate outside the minimap drag handler")

        if re.search(r"[^\x00-\x7F]", text):
            warn(f"{entry} contains non-ASCII characters")


def check_registry_metadata():
    text = read(os.path.join(ADDON_DIR, "Core", "Registry.lua"))
    for slug, project_id, folder in REQUIRED_PROJECTS:
        if f'slug = "{slug}"' not in text:
            fail(f"registry is missing required slug {slug}")
        if project_id and f"projectId = {project_id}" not in text:
            fail(f"registry is missing project id {project_id} for {slug}")
        if f'"{folder}"' not in text:
            fail(f"registry is missing folder {folder} for {slug}")
    for slug, folder in RECOMMENDED_PROJECTS:
        if f'slug = "{slug}"' not in text:
            fail(f"registry is missing recommended slug {slug}")
        if f'"{folder}"' not in text:
            fail(f"registry is missing folder {folder} for {slug}")
    required_blocks = text.count("required = true")
    if required_blocks != 3:
        fail(f"exactly three entries may be required, found {required_blocks}")


def check_pkgmeta():
    path = os.path.join(ROOT, ".pkgmeta")
    if not os.path.isfile(path):
        fail(".pkgmeta is missing")
        return
    text = read(path)
    if "package-as: GuildEssentialsERROR" not in text:
        fail(".pkgmeta must package as GuildEssentialsERROR")
    block = re.search(r"required-dependencies:(.*?)(?=\n\S|\Z)", text, re.S)
    if not block:
        fail(".pkgmeta has no required-dependencies block")
        return
    entries = [line.strip().lstrip("- ").strip() for line in block.group(1).splitlines() if line.strip().startswith("-")]
    slugs = sorted(entry.split("/")[0] for entry in entries)
    expected = sorted(slug for slug, _, _ in REQUIRED_PROJECTS)
    if slugs != expected:
        fail(f".pkgmeta required-dependencies should be {expected}, found {slugs}")
    if "optional-dependencies:" in text:
        fail(".pkgmeta must not add recommended addons as dependencies")


def check_docs_consistency():
    """The landing page and README must name the same essentials the registry ships."""
    registry = read(os.path.join(ADDON_DIR, "Core", "Registry.lua"))
    names = []
    for block in registry.split("    {")[1:]:
        if "required = true" not in block:
            continue
        match = re.search(r'name = "([^"]+)"', block)
        if match:
            names.append(match.group(1))
    if len(names) != 3:
        fail(f"could not read three required names from the registry, found {names}")
        return
    landing = os.path.join(ROOT, "docs/index.html")
    readme = os.path.join(ROOT, "README.md")
    for doc, path in (("docs/index.html", landing), ("README.md", readme)):
        if not os.path.isfile(path):
            fail(f"{doc} is missing")
            continue
        text = read(path)
        for name in names:
            if name not in text:
                fail(f"{doc} does not name the required addon {name}")

    # The landing page table repeats each essential's one-line pitch; a registry rewrite used to
    # leave the old pitch behind.
    landing_text = read(landing) if os.path.isfile(landing) else ""
    for block in registry.split("    {")[1:]:
        if "required = true" not in block:
            continue
        tagline = re.search(r'tagline = "([^"]+)"', block)
        if not tagline:
            fail("a required registry entry has no tagline")
            continue
        pitch = tagline.group(1).rstrip(".")
        if pitch not in landing_text:
            fail(f"docs/index.html does not carry the current pitch: {pitch}")
    for doc in ("docs/index.html", "README.md", "docs/CURSEFORGE.md"):
        path = os.path.join(ROOT, doc)
        if not os.path.isfile(path):
            continue
        for line in read(path).splitlines():
            if re.search(r"foreverdb", line, re.I) and not re.search(r"remov", line, re.I):
                fail(f"{doc} still recommends ForeverDB, which left the catalog in 1.8.0: {line.strip()[:80]}")


def check_release_page():
    """dist/index.html is generated by tools/package.py; a stale copy used to ship with a new
    version number in the TOC but the previous version's checksum."""
    page = os.path.join(ROOT, "dist", "index.html")
    if not os.path.isfile(page):
        return
    text = read(page)
    if f"GuildEssentials.ERROR {TOC_VERSION}" not in text:
        fail(f"dist/index.html does not name version {TOC_VERSION}; run make package")
    archive = f"GuildEssentialsERROR-{TOC_VERSION}.zip"
    checksum = os.path.join(ROOT, "dist", archive + ".sha256")
    if os.path.isfile(checksum):
        digest = read(checksum).split()[0]
        if digest not in text:
            fail(f"dist/index.html carries a different checksum than dist/{archive}.sha256")


def main():
    if not os.path.isfile(TOC_PATH):
        print("TOC not found; run from the repository root")
        return 1

    files, _ = check_toc()
    check_lua_syntax(files)
    check_forbidden_patterns(files)
    check_registry_metadata()
    check_pkgmeta()
    check_release_page()
    check_docs_consistency()

    for message in warnings:
        print(f"warn: {message}")
    for message in errors:
        print(f"error: {message}")
    print(f"\n{len(files)} files checked, {len(errors)} errors, {len(warnings)} warnings")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
