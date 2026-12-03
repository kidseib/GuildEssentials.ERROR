# Dependencies and CurseForge relations

This document is the exact configuration record for the three required addons and the
optional recommendations.

Every row below was checked against the published package on 2026-12-03: the ZIP was downloaded
from the ForgeCDN copy of its current CurseForge file and the TOC inside it was read, so project
IDs, versions, install folders and dependency lines are evidence rather than guesses. This
document separates three things:

1. **CurseForge installation relations** - what the CurseForge app downloads automatically.
2. **TOC load order hints** - `OptionalDeps`, which only makes another addon load first.
3. **Runtime detection** - what GuildEssentials.ERROR checks and reports.

## 1. CurseForge required project relations (auto-install)

Exactly three relations, no more:

| Project | Slug | Project ID | Verified file | Installed folder |
| --- | --- | --- | --- | --- |
| Profession Master | `profession-master` | 574050 | 7.3.1 (file 9969134) | `ProfessionMaster` |
| FDB Loot Rolls | `fdb-loot-rolls` | 1818063 | 1.4.0 (published) | `FDBLootRolls` (alias `FDB_LootRolls`, `FDBLootRoll`, `LootRollsForever`) |
| GuildTool | `guildtool` | 1791591 | 1.15.9 (file 9936529) | `GuildTool` |

Reproducible declaration (`.pkgmeta`, already committed at the repository root):

```yaml
required-dependencies:
  - profession-master
  - fdb-loot-rolls
  - guildtool
```

**Manual step on the CurseForge website (cannot be automated from this repository):**

1. Open the project, **Relations** tab.
2. **Add relation** -> *Required Dependency* for each of the three projects above.
3. Leave **Optional Dependency** empty. The 24 recommendations must not be relations, or the
   CurseForge app would install them for everyone and the "optional" promise would be false.
4. Save. Then upload a file (see `docs/CURSEFORGE.md`); the relations apply to the project, so
   the next approved file carries them.

Why not `## Dependencies` in the TOC: a TOC dependency makes the client refuse to load this addon
when the dependency is missing. Our addon must load and explain the problem instead. `OptionalDeps`
only asks the client to load those addons earlier when they exist, which is all we need.

## 2. TOC load order hints

```
## OptionalDeps: ProfessionMaster, FDBLootRolls, GuildTool
```

This is a load-order hint, not an installation instruction. Removing it does not break anything;
keeping it means the three addons finish loading before our detection runs on login.

## 3. Transitive dependencies

Read from the `## Dependencies` and `## OptionalDeps` lines of the published TOCs.

| Addon | Hard dependency | Optional dependency | Extra CurseForge relation needed |
| --- | --- | --- | --- |
| Profession Master 7.3.1 | none | LibMasterAddons, TradeBoard, Auctionizer, Auctionator, TradeSkillMaster, Syndicator | none |
| FDB Loot Rolls 1.4.0 | none | none | none |
| GuildTool 1.15.9 | none | none | none |

The three essentials therefore pull in nothing else: one CurseForge install of
GuildEssentials.ERROR delivers exactly three addons. `## OptionalDeps` in our TOC lists the three
by folder name so they load before detection runs; it installs nothing.

Recommended addons have their own dependency lines, which matters when the catalog tells a
player what to expect:

| Recommended addon | Hard dependency | Optional dependency |
| --- | --- | --- |
| DungeonManager 1.5.3 | QuestieDB (ships inside the Questie package) | LegacyManager, Questie, TomTom, Pawn, AtlasLootClassic, ForeverDungeonJournal |
| DBM-Core 12.1.0 | DBM-StatusBarTimers (ships in the same package) | - |
| Social Diary 5.1.2 | none | QuestieDB, Questie, RoadToSixty |
| Baganator 871 | none | Syndicator, Masque |
| Cheap Upgrades 0.18.18 | none | Pawn, BagBrother, Bagnon, EllesmereUIBags |
| BugSack 12.1.9 | none | Ace3, LibSharedMedia-3.0, LibDBIcon-1.0, !BugGrabber |
| Auctionator | none | LibAHTab |
| OneForAll 6.7.1 | none | Baganator |
| OpenMap 0.8.16 | none | Leatrix_Maps, Mapster, Magnify |
| Posty Forever 1.0.15 | none | Ace3 |
| Profession Master, Trade Board, Goblin Pawn Stars, Layer-Swap, DungeonJournal, Questie | none | see their own TOC |

None of these become CurseForge relations of our project. A player who installs DungeonManager
without Questie will see it refuse to load; the catalog says so in the entry itself rather than
letting the player guess.

## 4. Recommended addons (never relations)

24 entries. Project IDs and folders were read from the ForgeCDN author response and from the TOC
inside each published ZIP.

| Project | Slug | Project ID | Installed folder | Detection |
| --- | --- | --- | --- | --- |
| Spoken: English | `spoken-english` | not exposed by the API | `Spoken_Quests`, `Spoken_Places`, `Spoken_Readables`, `Spoken_Bosses` plus the three `Spoken*Audio` packs | folder list only |
| Cheap Upgrades | `cheap-upgrades` | 1796167 | `CheapUpgrades` | folder + title |
| Layer-Swap | `layer` | 1710286 | `LayerSwap` | folder + title |
| Guild Roster Manager | `guild-roster-manager` | 269644 | `Guild_Roster_Manager` | folder + title |
| Auctionator | `auctionator` | 6124 | `Auctionator` | folder + title |
| DungeonJournal | `dungeonjournal` | 1707971 | `ForeverDungeonJournal` | folder + title |

Spoken: English is a meta package: the CurseForge app installs Spoken plus the English voice
packs, and the audio arrives separately so the download stays small. That is why it is the
recommended voice pack instead of one of the other languages. Because the package splits into
seven folders with no single project ID, detection accepts any of those folders and the catalog
links to the project page. Install it through CurseForge rather than copying folders by hand;
only the app knows to add the audio pack.

## 5. Changing the list later

The registry in `GuildEssentialsERROR/Core/Registry.lua` is the single source of truth for names,
slugs, project IDs, folder aliases, categories, copy and verified versions. `tests/test_registry.lua`
fails if the three required entries or the 24 recommendations drift, and
`tools/check_addon.py` cross-checks the IDs against the same constants used for the relations.
