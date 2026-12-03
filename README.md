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

| Addon | CurseForge | Category |
| --- | --- | --- |
| Guild Roster Manager | [guild-roster-manager](https://www.curseforge.com/wow/addons/guild-roster-manager) | Guild Leadership |
| Spoken: English | [spoken-english](https://www.curseforge.com/wow/addons/spoken-english) | Immersion |
| Cheap Upgrades | [cheap-upgrades](https://www.curseforge.com/wow/addons/cheap-upgrades) | Gear |
| Layer-Swap | [layer](https://www.curseforge.com/wow/addons/layer) | Exploration |
| Auctionator | [auctionator](https://www.curseforge.com/wow/addons/auctionator) | Economy |
| DungeonJournal | [dungeonjournal](https://www.curseforge.com/wow/addons/dungeonjournal) | Dungeons |
| Trade Board | [trade-board](https://www.curseforge.com/wow/addons/trade-board) | Economy |
| Posty Forever | [posty-forever](https://www.curseforge.com/wow/addons/posty-forever) | Guild Leadership |
| Bug Grabber | [bug-grabber](https://www.curseforge.com/wow/addons/bug-grabber) | Immersion |
| Bug Sack | [bugsack](https://www.curseforge.com/wow/addons/bugsack) | Immersion |
| Ready Forever | [ready-forever](https://www.curseforge.com/wow/addons/ready-forever) | Guild Leadership |
| Dungeon Manager | [dungeonmanager](https://www.curseforge.com/wow/addons/dungeonmanager) | Dungeons |
| GuildByMorricette (GBM) | [guildbymorricette](https://www.curseforge.com/wow/addons/guildbymorricette) | Guild Leadership |
| Open Map | [openmap](https://www.curseforge.com/wow/addons/openmap) | Exploration |
| Polestar | [polestar](https://www.curseforge.com/wow/addons/polestar) | Exploration |
| Goblin Pawn Stars | [goblin-pawn-stars](https://www.curseforge.com/wow/addons/goblin-pawn-stars) | Economy |
| Max DPS | [maxdps-rotation-helper](https://www.curseforge.com/wow/addons/maxdps-rotation-helper) | Gear |
| Habibi Perf | [habibi-perf-fps-ping-lag-addon-performance-monitor](https://www.curseforge.com/wow/addons/habibi-perf-fps-ping-lag-addon-performance-monitor) | Gear |
| OneForAll | [oneforall-forever](https://www.curseforge.com/wow/addons/oneforall-forever) | Immersion |
| Social Diary | [social-diary](https://www.curseforge.com/wow/addons/social-diary) | Immersion |
| SNRN Rummage - Smart Consumables | [snrn-rummage](https://www.curseforge.com/wow/addons/snrn-rummage) | Gear |
| Questie | [questie](https://www.curseforge.com/wow/addons/questie) | Immersion |
| Deadly Boss Mods | [deadly-boss-mods](https://www.curseforge.com/wow/addons/deadly-boss-mods) | Dungeons |
| Baganator | [baganator](https://www.curseforge.com/wow/addons/baganator) | Gear |
| Syndicator | [syndicator](https://www.curseforge.com/wow/addons/syndicator) | Gear |

Project links are distinct from verified compatibility and version snapshots. Choose compatible Forever files. Trade Board stays optional and supports Profession Master.

## Outdated addons

The catalog compares each installed addon against the version this build was tested with. A
version older than that snapshot is flagged as an update, with both numbers shown. Newer
versions are not flagged, and the addon never claims to know the newest release because the
client cannot query CurseForge.

Spoken: English is listed as an optional recommendation precisely because it works best when the
CurseForge app installs it and its voice packs. Adding it as a required relation of this addon
would drag several gigabytes of audio into every installation.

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
make test      # mocked-client test suite (120 tests)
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

Version 1.8.0 removes ForeverDB from the catalog and fixes a set of UI, detection and
compatibility bugs. It has **not** been executed in
the live game client by this project: no screenshots, benchmarks or CurseForge installation
results are claimed. See `docs/TESTING.md`.

## License

MIT. Third-party addons are never bundled or redistributed; each one stays an independent
project with its own license.
