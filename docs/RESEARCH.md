# Verified platform and dependency research (M1)

All facts below were checked against live sources on 2026-12-03. Anything not verified is
marked **unverified**. No in-game test has been performed by this project (see PROGRESS.md).

## WoW Forever client facts

| Fact | Value | Source |
| --- | --- | --- |
| Client family | Mainline (internal game type `camelot`) | Blizzard UI code mirror, live build 1.60.1.71139 |
| TOC interface | `16001` | Questie `Questie_Forever.toc`, Warcraft Wiki TOC table |
| Lua | 5.1 (no `goto`, `//`, `_ENV`, `require`, `io`, `os`) | Warcraft Wiki, wowforeverguides.com |
| `WOW_PROJECT_ID` | `18` (`WOW_PROJECT_CAMELOT`) | Camelot `ProjectConstants.lua`, live build 71139 |
| Install path | `World of Warcraft\_forever_\Interface\AddOns\<Folder>` | CurseForge migration article, Oct 2026 |
| Combat log | `COMBAT_LOG_EVENT_UNFILTERED` restricted | `CombatLogDocumentation.lua`, live build 71139 |
| Secret values | active (`UnitHealth` marked `SecretReturns`) | `UnitDocumentation.lua`, live build 71139 |
| Addon messages | `C_ChatInfo.SendAddonMessage`, prefix must be registered, arguments `NotAllowed` to be secret | `ChatInfoDocumentation.lua`, live build 71139 |
| Guild roster | `C_GuildInfo.GuildRoster()`, `GetNumGuildMembers()`, `GetGuildRosterInfo(i)`, `GetGuildRosterLastOnline(i)` | Warcraft Wiki (Mainline) |
| Addon queries | `C_AddOns.GetAddOnInfo(name)` returns name, title, notes, loadable, reason, security; `C_AddOns.GetAddOnMetadata`, `C_AddOns.IsAddOnLoaded`, `C_AddOns.GetAddOnInterfaceVersion`, `C_AddOns.DoesAddOnExist` | `AddOnsDocumentation.lua`, live build 71139 |
| Officer check | `C_GuildInfo.IsGuildOfficer()` | `GuildInfoDocumentation.lua`, live build 71139 |

Implications for this addon: no combat log parsing, no health arithmetic, no `OnUpdate`
polling, SavedVariables read inside `ADDON_LOADED`, addon messages sent only outside combat
and rate limited, guild roster read only on `GUILD_ROSTER_UPDATE` / tab open.

## Required addons (CurseForge project relations)

| Addon | Slug | Project ID | Installed folder | TOC interface | Forever file verified |
| --- | --- | --- | --- | --- | --- |
| Profession Master | `profession-master` | 574050 | `ProfessionMaster` | multi-TOC incl. `ProfessionMaster_Camelot.toc` | 7.3.1 (file 9969134) lists `1.60.1` |
| GuildTool | `guildtool` | 1791591 | `GuildTool` | `16001` | 1.15.9 (file 9936529) |

Verification method: CurseForge metadata (`api.cfwidget.com`, which mirrors CurseForge
project IDs), plus the actual published ZIP downloaded from
`https://www.curseforge.com/api/v1/mods/<id>/files/<file>/download` and inspected for its
`.toc` header and folder name.

## Recommended addons (never auto-installed)

| Addon | Slug | Project ID | Installed folder | Verified command |
| --- | --- | --- | --- | --- |
| Spoken: English | `spoken-english` | not exposed by metadata API | `SpokenAll` (**unverified**) | none (meta package) |
| Cheap Upgrades | `cheap-upgrades` | 1796167 | `CheapUpgrades` | `/cu`, `/cheapupgrades` |
| Layer-Swap | `layer` | 1710286 | `LayerSwap` | `/ls`, `/layerswap` |
| Guild Roster Manager | `guild-roster-manager` | 269644 | `Guild_Roster_Manager` | `/grm` |
| Auctionator | `auctionator` | 6124 | `Auctionator` | `/auctionator`, `/atr` |
| DungeonJournal | `dungeonjournal` | 1707971 | `ForeverDungeonJournal` (title: DungeonJournal) | `/dj` |

Notes:
* Spoken: English is a meta package that "holds no audio and no code" and names Spoken plus
  the English voice packs as its own required dependencies. CurseForge's page states it is
  "NOT for manual download, install only via CurseForge app" - the reason it is recommended
  rather than required by us.
* `guild-roster-manager` and `dungeonjournal` install into folders that do not match their
  project slug (`Guild_Roster_Manager`, `ForeverDungeonJournal`). Detection therefore matches
  folder aliases first and the addon title second.
* Auctionator and GRM also ship files for other game versions; the Forever file is the one
  whose game version list contains `1.60.1`.

## Transitive dependencies

| Addon | Transitive requirements |
| --- | --- |
| Profession Master | none (bundles its own libraries) |
| GuildTool | bundles Ace3 (AceConsole, AceComm, AceSerializer, AceEvent, AceTimer) inside the ZIP |

No transitive CurseForge project relation is needed for the three required addons. If a future
file adds one, it will be documented here and in `docs/CURSEFORGE.md`.

## CurseForge mechanics

* A **Required Dependency** relation is downloaded automatically by the CurseForge app
  (Support article 9000197241: "Projects/files that are linked as Required Dependency will be
  automatically downloaded in the client.").
* `.pkgmeta` supports `required-dependencies:` / `optional-dependencies:` with project short
  names (Support article 9000197952). These only declare relations; nothing is added to the ZIP.
* Relations are declared on the project, so they must also be set in the CurseForge web UI
  (Relations tab) when the project is created - the `.pkgmeta` is the reproducible record.
* Precedent: `forever-addon-hub` lists its Forever modules as Required Dependencies;
  `spoken-english` lists Spoken plus the English voice packs as Required Dependencies.

## Catalog correction (1.7.2)
FDB Loot Rolls: https://www.curseforge.com/wow/addons/fdb-loot-rolls, project ID 1818063, published v1.4.0 on 2026-12-02. Folder and client behavior not independently verified. Current direct project links are listed in README.md.
