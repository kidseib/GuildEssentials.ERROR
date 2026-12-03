# GuildEssentials.ERROR

[![CI](https://github.com/kidseib/GuildEssentials.ERROR/actions/workflows/ci.yml/badge.svg)](https://github.com/kidseib/GuildEssentials.ERROR/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/kidseib/GuildEssentials.ERROR?label=release)](https://github.com/kidseib/GuildEssentials.ERROR/releases/latest)
[![Licence](https://img.shields.io/badge/licence-MIT-blue)](LICENSE)

**One link. One installation. Three essentials. A curated set of optional extras.**

GuildEssentials.ERROR is a free, open-source guild companion for **World of Warcraft: Forever**
(interface `16001`). It installs the three addons our guild runs, explains the optional extras,
and shows a private, opt-in guild readiness overview.

![GuildEssentials.ERROR icon](docs/icon-512.png)

## The three essentials (installed automatically)

Installing GuildEssentials.ERROR through the CurseForge app also installs these three projects,
because they are declared as required project relations on the CurseForge project:

| Addon | CurseForge | Installed folder | Why the guild uses it |
| --- | --- | --- | --- |
| Profession Master | [profession-master](https://www.curseforge.com/wow/addons/profession-master) | `ProfessionMaster` | Guild crafting, recipes, cooldowns |
| FDB Loot Rolls | [fdb-loot-rolls](https://www.curseforge.com/wow/addons/fdb-loot-rolls) | `FDBLootRolls` (folder alias, not independently verified) | Loot roll advice |
| GuildTool | [guildtool](https://www.curseforge.com/wow/addons/guildtool) | `GuildTool` | Members, alts, trade board, group finder |

The addon itself still loads when none of them are installed, and then explains what is missing
and how to fix it. Nothing is ever enabled, configured or edited on your behalf.

## Optional extras (never installed for you)

Twenty-four recommendations, grouped by what they actually do. Category names are the ones in
the addon's own catalog, so the README and the game show the same thing.

| Addon | CurseForge | Category | What it does |
| --- | --- | --- | --- |
| Auctionator | [auctionator](https://www.curseforge.com/wow/addons/auctionator) | Economy | Prices in tooltips, scans and shopping lists |
| Baganator | [baganator](https://www.curseforge.com/wow/addons/baganator) | Gear | Bags and bank in one searchable window |
| Bug Grabber | [bug-grabber](https://www.curseforge.com/wow/addons/bug-grabber) | Debug & Performance | Catches Lua errors before they cover your screen |
| Bug Sack | [bugsack](https://www.curseforge.com/wow/addons/bugsack) | Debug & Performance | The window that shows the errors Bug Grabber catches |
| Cheap Upgrades | [cheap-upgrades](https://www.curseforge.com/wow/addons/cheap-upgrades) | Gear | The cheapest real upgrade per slot, from the auction house |
| Deadly Boss Mods | [deadly-boss-mods](https://www.curseforge.com/wow/addons/deadly-boss-mods) | Dungeons | Boss timers and warnings for dungeons and raids |
| DungeonJournal | [dungeonjournal](https://www.curseforge.com/wow/addons/dungeonjournal) | Dungeons | Dungeon quests, locations and boss loot |
| DungeonManager | [dungeonmanager](https://www.curseforge.com/wow/addons/dungeonmanager) | Dungeons | Every dungeon quest in one run, planned by level |
| Goblin Pawn Stars | [goblin-pawn-stars](https://www.curseforge.com/wow/addons/goblin-pawn-stars) | Economy | A pawnshop management minigame |
| Guild Roster Manager | [guild-roster-manager](https://www.curseforge.com/wow/addons/guild-roster-manager) | Guild Leadership | Join dates, promotion history and a guild change log |
| Habibi Perf | [habibi-perf-fps-ping-lag-addon-performance-monitor](https://www.curseforge.com/wow/addons/habibi-perf-fps-ping-lag-addon-performance-monitor) | Debug & Performance | FPS, ping, stutter log and per-addon CPU use |
| Layer-Swap | [layer](https://www.curseforge.com/wow/addons/layer) | Exploration | Swap layers with one click and host swaps |
| MaxDps Rotation Helper | [maxdps-rotation-helper](https://www.curseforge.com/wow/addons/maxdps-rotation-helper) | Gear | Highlights the next ability on your action bars |
| OneForAll | [oneforall-forever](https://www.curseforge.com/wow/addons/oneforall-forever) | Immersion | One window for sets, quests, professions and pets |
| OpenMap | [openmap](https://www.curseforge.com/wow/addons/openmap) | Exploration | A seamless world map you can zoom and pan |
| Polestar | [polestar](https://www.curseforge.com/wow/addons/polestar) | Exploration | Leveling routes from 1 to 60 with an arrow |
| Posty Forever | [posty-forever](https://www.curseforge.com/wow/addons/posty-forever) | Economy | Postal for Forever: open all mail in one click |
| Questie | [questie](https://www.curseforge.com/wow/addons/questie) | Exploration | Quest markers on the map and minimap |
| Ready Forever | [ready-forever](https://www.curseforge.com/wow/addons/ready-forever) | Guild Leadership | Attunements and dungeon keys for the whole guild |
| SNRN Rummage - Smart Consumables | [snrn-rummage](https://www.curseforge.com/wow/addons/snrn-rummage) | Economy | One macro per item type, always the best in your bags |
| Social Diary | [social-diary](https://www.curseforge.com/wow/addons/social-diary) | Immersion | A diary of the players you meet |
| Spoken: English | [spoken-english](https://www.curseforge.com/wow/addons/spoken-english) | Immersion | Quest, zone and book text read aloud in English |
| Syndicator | [syndicator](https://www.curseforge.com/wow/addons/syndicator) | Gear | Knows what every character owns |
| Trade Board | [trade-board](https://www.curseforge.com/wow/addons/trade-board) | Economy | Trade chat offers and requests in two lists |

Project links are distinct from verified compatibility and version snapshots. Choose compatible
Forever files. Where the catalog marks an install folder as unverified, the addon falls back to
matching the addon title, and says so in its own detail panel.

## Outdated addons

The catalog compares each installed addon against the version this build was tested with. A
version older than that snapshot is flagged as an update, with both numbers shown. Newer
versions are not flagged, and the addon never claims to know the newest release because the
client cannot query CurseForge.

Spoken: English is listed as an optional recommendation precisely because it works best when the
CurseForge app installs it and its voice packs. It holds no code or audio of its own; the app
resolves the English packs from its own dependencies. Adding it as a required relation of this
addon would drag several gigabytes of audio into every installation.

## What the addon does

**Overview** - a readiness score from 0/3 to 3/3, with the real state of each essential addon:
loaded, enabled but not loaded, disabled, missing, or incompatible. Installed versions are shown
when the client exposes them, together with a concrete troubleshooting line.

**Guild Readiness** - the members who opted in, their score and per-addon versions, sorted by
state (ready, incomplete, stale, offline, unverified). A member without this addon never appears
and is never labelled as missing addons.

**Recommended Addons** - searchable, categorized catalog with descriptions, benefits, install
steps and overlap warnings ("do not install this next to that, they do the same job"). Entries can
be ignored; ignoring only hides them from you.

**Settings** - sharing, minimap button, login notification (off by default), diagnostics, data
reset, and the welcome card replay.

## What it looks like

| | |
| --- | --- |
| ![Overview](docs/screenshots/01-overview-3of3.png) | ![Recommended addons](docs/screenshots/03-recommended-addons.png) |
| Overview: three essentials, real versions | Recommended addons: searchable, never forced |
| ![Guild readiness](docs/screenshots/04-guild-readiness.png) | ![Settings](docs/screenshots/05-settings.png) |
| Guild readiness: opted-in members only | Settings: sharing, pinning, diagnostics |

These are layout renders generated from the addon's own measurements, colours and strings by
`tools/render_screens.py` - not in-game screenshots. `docs/screenshots/README.md` explains why and
how to regenerate them.

## Any guild, no setup

Every copy serves the guild its player is in. Nothing has to be claimed or configured: install
it, join a guild, and the roster is that guild's roster.

Data separation is structural rather than a setting:

- Readiness travels only on the `GUILD` addon channel, which never reaches players outside the
  guild.
- Every incoming message is rejected unless the sender resolves as a guild member.
- The cached roster is keyed by guild and wiped when the guild changes, so a transfer or a new
  guild never shows the old roster.

**Optional pin.** A player can tie their own copy to one guild with `/ge pin` (or Settings →
Guild). A release can be pinned for everyone by setting `homeGuild` in
`GuildEssentialsERROR/Core/Config.lua` before building the ZIP. Pinning is never required;
`/ge unpin` restores the follow-the-guild behaviour.

## Privacy contract

When sharing is on, the addon sends exactly one small record over the guild addon channel:

```
GEX1|S|111|3|7.3.1|1.4.0|1.15.9|1767225600|1.0.0
 |   | |  |    |       |       |          |        addon version
 |   | |  |    |       |       |          +- when the state was measured
 |   | |  |    +-------+-------+------------ installed version per essential addon ("-" unknown)
 |   | |  +-------------------------------- essentials that are loaded (0-3)
 |   | +----------------------------------- 1 loaded, 2 installed but unusable, 0 missing
 |   +------------------------------------- S = state, H = probe
 +----------------------------------------- protocol header
```

Status digits: `1` loaded, `2` installed but not usable (disabled, incompatible or not loaded),
`0` missing. No name, level, class, gear, location, note, play time or target is ever sent.
There is no server component and no telemetry; the message goes from client to client inside
the game.

Sharing is on by default because a readiness overview with nobody in it is useless, it is
explained before anything is sent, and it can be switched off in one click in Settings or with
`/ge share off`. Incoming messages are validated, rate limited (one per peer per 45 s), only
accepted from current guild members, and cached data is cleared when you change guilds.

## Plain view

If the tabbed window ever draws badly on a client, `/ge simple` shows the same facts as one
block of plain text - no scroll frames, no cards, no templates. The addon switches to it
automatically when the window has no drawing area, and `/ge simple` switches back.

## Commands

| Command | Effect |
| --- | --- |
| `/ge` or `/guildessentials` | Open or close the window |
| `/ge help` | List every command |
| `/ge share on\|off` | Toggle guild sharing |
| `/ge refresh` | Ask the guild for readiness |
| `/ge diagnostics` | Print what the addon sees |
| `/ge minimap` | Toggle the minimap button |
| `/ge reset` | Reset window position and welcome card |
| `/ge scan` | Rescan installed addons |

## Installation

**GitHub release:** download `GuildEssentialsERROR-<version>.zip` from the
[latest release](https://github.com/kidseib/GuildEssentials.ERROR/releases/latest), verify the
`.sha256` next to it, and unzip it into `Interface/AddOns/` so you get
`Interface/AddOns/GuildEssentialsERROR/`.

**CurseForge app (recommended):** search for *GuildEssentials.ERROR*, click Install. The three
essentials arrive with it.

**Manual:** download the release ZIP, extract `GuildEssentialsERROR` into
`World of Warcraft\_forever_\Interface\AddOns\`, and install the three essentials yourself.

Requires the Forever client (interface `16001`). It is not built for Retail, Classic Era or a
1.12 private server client.

## Development

```bash
make lint      # TOC, metadata, forbidden API and Lua 5.1 syntax checks
make test      # mocked-client test suite (152 tests)
make package   # dist/GuildEssentialsERROR-<version>.zip + SHA-256
make all       # lint, test, package
```

The test suite runs against a mock of the client (`tests/mock_wow.lua`), not against the game.
See `docs/TESTING.md` for what is covered and what still needs a human in game, and
`docs/DEPENDENCIES.md` for the verified CurseForge relations.

## Repository layout

```
GuildEssentialsERROR/        the addon itself (this folder goes into AddOns)
  Core/                      registry, detection, storage, comms, event wiring
  UI/                        theme, widgets, window and tabs
  Modules/                   onboarding, minimap button
  Media/icon.tga             addon icon
tests/                       Lua 5.1 test suite and client mock
tools/                       linter, packager, icon generator
docs/                        research, dependencies, CurseForge, testing
```

## Design reference

`docs/ui-preview.html` is a static layout reference for the Overview and Recommended Addons tabs,
drawn from the same measurements as the Lua code. It is explicitly **not** a game screenshot;
none exists yet.

## Status

Version 1.9.0 is the public release candidate. Every recommended addon's published package was
downloaded and its TOC read, so detection now knows the folder each one really installs into, and
loose title patterns that could match the wrong addon (`^Bug`, `^Trade`, `^Dungeon`) are anchored
and specific. Guild readiness keeps every version a member reports even when one essential is
missing, and says "Asking the guild..." in the tab while replies arrive. The window stays readable
at the 660px minimum: settings text follows the tab width and the overview's recommended rows no
longer run underneath their status pill.

Version 1.8.2, reported from inside the client by a guild member and fixed with regression tests,
is the previous release: SNRN Rummage was detected as "Not installed" because it installs into a
folder called `Rummage`, colour markup in a TOC title defeated title matching, a window-wide gold
rule floated over the tab content, status pills wrapped onto two lines, and the category chips
overlapped.

The addon has **not** been executed in the live game client by this project: no screenshots,
benchmarks or CurseForge installation results are claimed. See `docs/TESTING.md`.

## License

MIT. Third-party addons are never bundled or redistributed; each one stays an independent
project with its own license.
