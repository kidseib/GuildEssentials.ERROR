# Dependencies and CurseForge relations

This document is the exact configuration record for the three required addons and the
optional recommendations.

FDB Loot Rolls is confirmed at https://www.curseforge.com/wow/addons/fdb-loot-rolls (project 1818063). The installed folder aliases and in-game behavior still need client verification. This document separates three things:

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
3. Leave **Optional Dependency** empty. The 25 recommendations must not be relations, or the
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

## 3. Transitive dependencies (verified, nothing to add)

| Addon | Brings with it | Extra CurseForge relation needed |
| --- | --- | --- |
| Profession Master | its own embedded libraries | none |
| FDB Loot Rolls | none independently verified | none |
| GuildTool | Ace3 (AceConsole, AceComm, AceSerializer, AceEvent, AceTimer) inside its ZIP | none |

No transitive CurseForge project relation exists for the three essentials at the verified file
versions. If a future file adds one, add it to the table above and re-check that the installed
folder names did not change.

## 4. Recommended addons (never relations)

| Project | Slug | Project ID | Installed folder | Detection |
| --- | --- | --- | --- | --- |
| Spoken: English | `spoken-english` | not exposed by the metadata API (`unverified`) | `SpokenAll` (`unverified`) | title `^Spoken: English` |
| Cheap Upgrades | `cheap-upgrades` | 1796167 | `CheapUpgrades` | folder + title |
| Layer-Swap | `layer` | 1710286 | `LayerSwap` | folder + title |
| Guild Roster Manager | `guild-roster-manager` | 269644 | `Guild_Roster_Manager` | folder + title |
| Auctionator | `auctionator` | 6124 | `Auctionator` | folder + title |
| DungeonJournal | `dungeonjournal` | 1707971 | `ForeverDungeonJournal` | folder + title |

Spoken: English is a meta package: the CurseForge page says it holds no audio and no code and that
the CurseForge app adds Spoken plus the English voice packs. Its page was behind a bot challenge
during verification, so its project ID and installed folder remain marked unverified; detection
falls back to the addon title and the catalog entry only uses the public slug URL.

## 5. Changing the list later

The registry in `GuildEssentialsERROR/Core/Registry.lua` is the single source of truth for names,
slugs, project IDs, folder aliases, categories, copy and verified versions. `tests/test_registry.lua`
fails if the three required entries or the 25 recommendations drift, and
`tools/check_addon.py` cross-checks the IDs against the same constants used for the relations.
