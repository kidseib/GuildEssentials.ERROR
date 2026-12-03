# Contributing

Small, focused changes with a test are always welcome. There are three rules this project will not
bend, because they are the reason it exists.

## The three rules

1. **Never bundle another addon.** No vendored folders, no copied functions, no embedded libraries
   from a third-party addon. Each dependency stays an independent project with its own licence and
   its own release cycle.
2. **Never install, enable or reconfigure anything.** The addon reads state and, in one place,
   opens a URL. Installing is CurseForge's job; configuring is the player's.
3. **Never claim a result nobody measured.** No screenshot presented as a capture if it is a
   render, no "tested in game" without a person having run it, no benchmark invented from reading
   code.

## Build and test

```bash
make lint      # TOC, metadata, forbidden API and Lua 5.1 syntax checks
make test      # 152 tests against tests/mock_wow.lua
make package   # dist/GuildEssentialsERROR-<version>.zip + SHA-256
make all
```

The suite runs against a hand-written mock of the client, not the game. `tests/framework.lua` has
the helpers (`F.test`, `F.NewAddon({addons = {...}})`) if you need a new case; a bug fix should
come with the case that would have caught it.

If you change a layout offset, run `python3 tools/render_screens.py` (needs Pillow) so
`docs/screenshots/` keeps matching the Lua.

## Adding a recommendation to the catalog

Everything the window knows about an addon lives in `GuildEssentialsERROR/Core/Registry.lua`: key,
name, CurseForge slug and project id, install folder (and aliases), category, tagline, summary,
"why it helps", benefits, overlap warning and install steps.

Before adding an entry, read the published package's TOC so the folder and version snapshot are
real rather than guessed:

1. Download the ZIP from CurseForge, open the `.toc` inside it, note `## Title`, `## Version`,
   `## Dependencies` and `## OptionalDeps`.
2. Put the real folder in `folders` and keep the pattern anchored (`^Auctionator$`, not `^Auction`).
3. Record the version you read as the tested snapshot, and add a line to
   [`docs/DEPENDENCIES.md`](docs/DEPENDENCIES.md) with the dependency line you actually saw.

An entry never becomes a CurseForge relation. The project keeps exactly three required relations,
and the catalog count is allowed to grow without touching them.

## Commits and releases

Conventional prefixes (`fix:`, `feat:`, `docs:`, `chore:`) with a body that says what broke and
why. The version lives in `GuildEssentialsERROR/GuildEssentialsERROR.toc`; the release workflow
publishes on a tag that matches it (`v1.10.0`), runs lint and the tests first, and attaches the ZIP
plus its SHA-256.
