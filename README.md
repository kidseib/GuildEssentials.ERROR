<div align="center">

<img src="docs/icon-512.png" width="132" alt="GuildEssentials.ERROR icon">

<h3>GuildEssentials.ERROR</h3>

<p><strong>One link. One installation. Three essentials.<br>A curated set of optional extras.</strong></p>

<p>A free, open-source guild companion for <strong>World of Warcraft: Forever</strong>.</p>

<a href="https://github.com/kidseib/GuildEssentials.ERROR/actions/workflows/ci.yml"><img src="https://github.com/kidseib/GuildEssentials.ERROR/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
<a href="https://github.com/kidseib/GuildEssentials.ERROR/releases/latest"><img src="https://img.shields.io/github/v/release/kidseib/GuildEssentials.ERROR?label=release&color=d6ab54" alt="Latest release"></a>
<img src="https://img.shields.io/badge/interface-16001-d6ab54" alt="Interface 16001">
<img src="https://img.shields.io/badge/tests-165%20passing-6bc278" alt="165 tests passing">
<img src="https://img.shields.io/badge/Lua-5.1-8cb3eb" alt="Lua 5.1">
<a href="LICENSE"><img src="https://img.shields.io/badge/licence-MIT-blue" alt="MIT licence"></a>

</div>

---

GuildEssentials.ERROR installs the three addons our guild runs, explains the optional extras, and
shows a private, opt-in guild readiness overview. It never installs, enables or reconfigures
another addon - CurseForge delivers the essentials, the addon only reads what is there.

| | |
| --- | --- |
| **Version** | 1.10.0 ([release notes](https://github.com/kidseib/GuildEssentials.ERROR/releases/latest) · [changelog](CHANGELOG.md)) |
| **Client** | WoW Forever, interface `16001` (not Retail, not Classic Era, not 1.12) |
| **Install size** | 22 files, 71 KB |
| **Dependencies** | 3 required project relations on CurseForge, 24 optional recommendations |
| **Data sent** | Three status digits and three version numbers, guild channel only, opt-out |
| **Licence** | MIT |

**Contents** · [Install](#install) · [The three essentials](#the-three-essentials-installed-automatically) ·
[Optional extras](#optional-extras-never-installed-for-you) · [Screens](#what-it-looks-like) ·
[What it does](#what-the-addon-does) · [Privacy](#privacy-contract) · [Commands](#commands) ·
[Development](#development) · [Documentation](#documentation) · [Release status](#release-status)

## Install

**GitHub release (available now).** Download `GuildEssentialsERROR-1.10.0.zip` from the
[latest release](https://github.com/kidseib/GuildEssentials.ERROR/releases/latest), check it against
the `.sha256` published next to it, and unzip into `Interface/AddOns/` so you end up with
`Interface/AddOns/GuildEssentialsERROR/`. Then install the three essentials below.

**CurseForge.** The project is prepared and awaiting review; the listing is not live yet. Once it
is, one install brings the three essentials with it, because they are declared as required project
relations.

**Manual.** Extract the ZIP to
`World of Warcraft\_forever_\Interface\AddOns\GuildEssentialsERROR\` and install Profession Master,
FDB Loot Rolls and GuildTool yourself. The addon still loads without them and tells you exactly
what is missing.

## The three essentials (installed automatically)

These three are declared as required project relations on the CurseForge project, so the app
fetches them with GuildEssentials.ERROR. They are installation dependencies, not load-time
dependencies: this addon loads fine without them and then shows what is missing and how to fix it.

| Addon | CurseForge | Installed folder | Why the guild uses it |
| --- | --- | --- | --- |
| Profession Master | [profession-master](https://www.curseforge.com/wow/addons/profession-master) | `ProfessionMaster` | Guild crafting, recipes, cooldowns |
| FDB Loot Rolls | [fdb-loot-rolls](https://www.curseforge.com/wow/addons/fdb-loot-rolls) | `FDBLootRolls` (folder alias, not independently verified) | Loot roll advice |
| GuildTool | [guildtool](https://www.curseforge.com/wow/addons/guildtool) | `GuildTool` | Members, alts, trade board, group finder |

## Optional extras (never installed for you)

Twenty-four recommendations, grouped by what they actually do. Category names are the ones in the
addon's own catalog, so the README and the game show the same thing. None of them is a dependency
of this project, none is installed for you, and missing one never lowers your score.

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

### Why Spoken: English stays optional

It works best when the CurseForge app installs it and its voice packs. The project holds no code
or audio of its own; the app resolves the English packs from its own dependencies. Adding it as a
required relation here would drag several gigabytes of audio into every installation of a 71 KB
addon.

### Outdated addons

The catalog compares each installed addon against the version this build was tested with. A
version older than that snapshot is flagged as an update, with both numbers shown. Newer versions
are not flagged, and the addon never claims to know the newest release because the client cannot
query CurseForge.

## What it looks like

<table>
<tr>
<td width="50%"><a href="docs/screenshots/01-overview-3of3.png"><img src="docs/screenshots/01-overview-3of3.png" alt="Overview at 3/3"></a><br><sub><b>Overview</b> - the three essentials, real versions, one-click fixes</sub></td>
<td width="50%"><a href="docs/screenshots/03-recommended-addons.png"><img src="docs/screenshots/03-recommended-addons.png" alt="Recommended addons"></a><br><sub><b>Recommended Addons</b> - searchable, categorised, never forced</sub></td>
</tr>
<tr>
<td><a href="docs/screenshots/04-guild-readiness.png"><img src="docs/screenshots/04-guild-readiness.png" alt="Guild readiness"></a><br><sub><b>Guild Readiness</b> - opted-in members only, never a shaming list</sub></td>
<td><a href="docs/screenshots/05-settings.png"><img src="docs/screenshots/05-settings.png" alt="Settings"></a><br><sub><b>Settings</b> - sharing, pinning, diagnostics</sub></td>
</tr>
<tr>
<td><a href="docs/screenshots/06-whole-guild-audit.png"><img src="docs/screenshots/06-whole-guild-audit.png" alt="Whole guild audit"></a><br><sub><b>Whole guild audit</b> - who is in, and who has not answered yet</sub></td>
<td><a href="docs/screenshots/02-first-launch.png"><img src="docs/screenshots/02-first-launch.png" alt="First launch"></a><br><sub><b>First launch</b> - what is required, what is optional, what is shared</sub></td>
</tr>
</table>

> **These are layout renders, not in-game screenshots.** They are generated from the addon's own
> measurements, colours and strings by [`tools/render_screens.py`](tools/render_screens.py),
> because no WoW Forever client exists in the build environment.
> [`docs/screenshots/README.md`](docs/screenshots/README.md) explains how to regenerate them and
> how to replace them with real captures after the in-game pass.

## What the addon does

**Overview** - a readiness score from 0/3 to 3/3, with the real state of each essential addon:
loaded, enabled but not loaded, disabled, missing, or incompatible. Installed versions are shown
when the client exposes them, together with a concrete troubleshooting line.

**Guild Readiness** - the members who opted in, their score and per-addon versions, sorted by
state (ready, incomplete, stale, offline, unverified). A member without this addon never appears
and is never labelled as missing addons.

**Whole guild audit** - one checkbox on Guild Readiness swaps the participant list for the entire
roster: `Guild: 47 | Answered: 12 | No data: 35 | Online now: 3`. Members who answered keep their
real state and score; everyone else is a single neutral row, **No data**, with no score and no
verdict, because a silent member may be not installed, sharing off, or simply not logged in since
the request - and the client cannot tell those apart. It is off by default, reads cached data only
and sends nothing, so it never turns into a roll call of who is "missing addons".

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
| `/ge overview` · `readiness` · `recommended` · `settings` | Open that tab |
| `/ge help` | List every command |
| `/ge share on\|off` | Toggle guild sharing |
| `/ge refresh` | Ask the guild for readiness |
| `/ge diagnostics` | Print what the addon sees |
| `/ge minimap` | Toggle the minimap button |
| `/ge reset` | Reset window position and welcome card |
| `/ge scan` | Rescan installed addons |

## Development

```bash
make lint      # TOC, metadata, forbidden API and Lua 5.1 syntax checks
make test      # mocked-client test suite (165 tests, 1476 assertions)
make package   # dist/GuildEssentialsERROR-<version>.zip + SHA-256
make all       # lint, test, package
```

The test suite runs against a mock of the client (`tests/mock_wow.lua`), not against the game.
See [`docs/TESTING.md`](docs/TESTING.md) for what is covered and what still needs a human in game,
and [`docs/DEPENDENCIES.md`](docs/DEPENDENCIES.md) for the verified CurseForge relations.

### Repository layout

```
GuildEssentialsERROR/        the addon itself (this folder goes into AddOns)
  Core/                      registry, detection, storage, comms, event wiring
  UI/                        theme, widgets, window and tabs
  Modules/                   onboarding, minimap button
  Media/icon.tga             addon icon
tests/                       Lua 5.1 test suite and client mock
tools/                       linter, packager, icon generator, screenshot renderer
docs/                        research, dependencies, CurseForge, testing, screenshots
```

## Documentation

| Document | What is in it |
| --- | --- |
| [`CHANGELOG.md`](CHANGELOG.md) | Every release, with the defects each one fixed |
| [`docs/RESEARCH.md`](docs/RESEARCH.md) | Client APIs and restrictions verified against Forever |
| [`docs/DEPENDENCIES.md`](docs/DEPENDENCIES.md) | The dependency line of every addon, read from its published TOC |
| [`docs/CURSEFORGE.md`](docs/CURSEFORGE.md) | Submission materials, relations, gallery captions |
| [`docs/TESTING.md`](docs/TESTING.md) | Automated coverage and the in-game checklist |
| [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) | Module map and event flow |
| [`PROGRESS.md`](PROGRESS.md) | Recovery notes: state of play and the exact next action |
| [`docs/ui-preview.html`](docs/ui-preview.html) | Static layout reference, explicitly not a screenshot |

## Release status

| | |
| --- | --- |
| **1.10.0 shipped on GitHub** | ZIP, `.sha256` and release notes published by CI |
| **CurseForge listing** | Prepared, awaiting review - the three required relations are a website step |
| **In-game verification** | **Not done.** No WoW Forever client exists in the build environment |

Version 1.10.0 adds the whole guild audit: the readiness tab can now list the entire roster, with
answered members keeping their real state and everyone else shown as one neutral **No data** row -
no score, no verdict, because a silent member may be not installed, have sharing off, or simply not
have logged in since the request. It is off by default and sends nothing.

Version 1.9.0 came from four QA passes over 1.8.2. Every recommended addon's published package
was downloaded and its TOC read, so detection knows the folder each one really installs into, and
loose title patterns that could match the wrong addon (`^Bug`, `^Trade`, `^Dungeon`) are anchored
and specific. Guild readiness keeps every version a member reports even when one essential is
missing, and counts replies in the tab ("Asking the guild...") instead of narrating in chat. The
window stays readable at the 660px minimum: settings text follows the tab width and the overview's
recommended rows no longer run underneath their status pill.

1.8.2 was reported from inside the client by a guild member and fixed with regression tests: SNRN
Rummage showed as "Not installed" because it installs into a folder called `Rummage`, colour markup
in a TOC title defeated title matching, a window-wide gold rule floated over the tab content,
status pills wrapped onto two lines, and the category chips overlapped.

**Honest limits.** No screenshot, benchmark or CurseForge installation result is claimed here. The
165 automated tests run against a mock, not the game. The checks in
[`docs/TESTING.md`](docs/TESTING.md) - [1.10.0](docs/TESTING.md#1100-regression-checks---whole-guild-audit)
and [1.9.0](docs/TESTING.md#190-regression-checks) - are what a human still has to run.

## Contributing

Bug reports are welcome - include your client version, the output of `/ge diagnostics`, and
whether the three essentials are installed. Please do not open a pull request that bundles another
addon's code: every dependency stays an independent project with its own licence and its own
release cycle.

## License

MIT. Third-party addons are never bundled or redistributed; each one stays an independent
project with its own license.
