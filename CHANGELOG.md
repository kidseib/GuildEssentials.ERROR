# Changelog

All notable changes to GuildEssentials.ERROR are documented here.
Format follows Keep a Changelog; the project uses semantic versioning.

## [1.10.0] - 2026-12-03

Adds the question the readiness tab could not answer: who in the guild is not in yet.

### Added
- **Whole guild audit.** A "Whole guild" checkbox on Guild Readiness lists every member of the
  roster, not only the ones who answered. Answered members keep their real state and score;
  everyone else is one neutral row: *No data*.
- The audit counts, not guesses: `Guild: 47 | Answered: 12 | No data: 35 | Online now: 3`.
- Cached records whose player has left the guild are counted as `left` and never listed as rows.
- `/ge diagnostics` reports whether the audit is on.

### Deliberately not added
- A "missing addons" verdict for silence. A member with no answer is either not installed, sharing
  off, or has not logged in since the last request, and the client cannot tell which. The row, the
  tooltip and the line under the summary all say so. Silence never lowers anybody's score, and it
  is never transmitted: the audit reads local data only.
- Any automatic nagging, invitation or message to the members who have not answered.

### Changed
- The audit is off by default, persists in Settings, and is throttled to one roster scan a minute.
  Turning it off restores the participant list exactly as before.

## [1.9.0] - 2026-12-03

Public release candidate. The essentials, the CurseForge relations and the promise that optional
addons stay optional are unchanged; this release is about telling the truth about what is
installed and keeping the window readable at every size.

### Fixed
- **Detection could report the wrong addon.** Title matching was loose: `^Bug` matched BugSack and
  BugGrabber, `^Trade` matched TradeSkillMaster, `^Dungeon` matched DungeonJournal for
  DungeonManager, and a substring test let "Auctionator Lite" resolve as Auctionator. Every title
  pattern is now anchored and specific, and match phrases compare whole words in order.
- **Install folders that the project page does not mention.** Each recommended addon's published
  package was downloaded and its TOC read. Posty installs `Posty_Forever`, BugGrabber installs
  `!BugGrabber`, Social Diary installs `social_diary`, DungeonJournal installs
  `ForeverDungeonJournal`, Questie ships `Questie` and `QuestieTrace`, and Spoken is seven folders
  (`Spoken_Quests`, `Spoken_Places`, `Spoken_Readables`, `Spoken_Bosses` and three audio packs).
  The earlier guesses `Spoken_English` and `Spoken_Books` do not exist and are gone.
- **A guildmate's versions went missing after one absent addon.** A missing version was stored as a
  nil hole in the version list, so the walk stopped there: a member without FDB Loot Rolls reported
  no GuildTool version either.
- **The overview's recommended rows ran text underneath the status pill.** The detail line used a
  fixed offset; it now anchors to the pill's left edge.
- **Settings text was fixed at 620px inside a 632px tab.** Wide labels follow the tab width and
  re-wrap when the window is resized, and a resize relayouts every tab, not only the visible one.

### Changed
- Guild readiness shows "Asking the guild..." in the tab and counts answers as they arrive, instead
  of explaining itself in chat. Chat is kept for cases that need words: sharing off, no guild,
  combat, rate limited.
- Changing guild resets the send/receive counters together with the member list.
- `/ge recommended`, `/ge readiness` and `/ge settings` open that tab. Typing a tab's name used to
  answer "unknown command" and print the whole help.
- The catalog detail pane separates the verified facts (project, file, check date) from the
  evidence note.
- Every catalog entry carries the date and the note that says how its folder was checked. The
  "folder unverified" badge is gone because no entry is left with a guessed folder.

### Documentation
- `docs/DEPENDENCIES.md` records the dependency lines read from each published TOC: the three
  essentials have no hard dependencies, DungeonManager hard-requires QuestieDB, DBM-Core requires
  DBM-StatusBarTimers, and the optional links for Baganator, Cheap Upgrades, BugSack and others.

### Tests
- 152 tests, 1422 assertions. New coverage: the published title of 22 addons resolves to its own
  entry, 7 similarly named addons do not, the essential state matrix (missing, loaded, disabled,
  incompatible, one of each) renders all four tabs, a 500-member guild stays inside the roster and
  store bounds, a 200-message flood stores one record, and 200 refreshes add no frames.

## [1.8.2] - 2026-12-03

In-game QA release. Fixes the defects reported against 1.8.1 with a bundled test client. The three
essentials, the required project relations and every optional recommendation are unchanged.

### Fixed
- **SNRN Rummage showed "Not installed" on an installation CurseForge reported as up to date.** The
  published package installs into a folder called `Rummage`, not `SNRNRummage`, and its TOC title is
  `|cff33ccffSNRN|r Rummage`. The folder alias was added, the project id (1718516) and the 0.5.0
  version snapshot are recorded, and `/rum` and `/rummage` are listed as its verified commands.
- **Colour markup in a TOC title defeated title matching.** Client escapes (`|c`, `|r`, `|T`, `|H`,
  `|A`, `|n`, `||`) are stripped before any title is compared, so a decorated title matches the same
  addon as a plain one. The bare word "snrn" is deliberately not a match phrase: the author publishes
  an SNRN family, and a partial match would light up the wrong addon.
- **A gold rule floated in the middle of the tab content and stayed still while the content scrolled.**
  The window-wide separators under the header and the tab bar were anchored to the parent's `LEFT`
  and `RIGHT` points, which are mid-height anchors, so they landed at the vertical centre of the
  window instead of under the header. They now hang from the top edge, 58 and 94 pixels down.
- **Status pills wrapped onto two lines and long addon names ran underneath them.** Pills now measure
  their own label ("Enabled, not loaded" is three times the width of "Loaded"), every pill in a list
  shares the widest width so the status column lines up, and names are fitted to the remaining pixels
  instead of a fixed character count. The full name stays in the hover tooltip.
- **Category chips overlapped.** Chip widths came from a six-pixels-per-character estimate, so
  "Dungeons" and "Debug & Performance" drew on top of each other. Chips measure their rendered label
  and still wrap onto another row when the tab is narrow.

### Added
- `Util.FitText`: shortens text to a pixel budget with the font's own measurements.
- `Widgets.AlignPills`: one status-column width per list.
- Regression tests for the reported defects: colour-markup matching, Rummage's real folder and title,
  divider anchoring, a guard that no thin separator uses a mid-height anchor, pill fitting and
  alignment, and measured chip widths.

## [1.8.1] - 2026-12-03

Catalog correctness release. The three essentials and the required project relations are
unchanged. No addon is installed, enabled or reconfigured by this update.

### Added
- A **Debug & Performance** category. Bug Grabber, Bug Sack and Habibi Perf live there now;
  Habibi Perf had been filed under Gear, which described neither its job nor its name.
- Project ids for seventeen recommendations that previously had none, checked against the
  published CurseForge projects (Auctionator 6124, Baganator 914482, Bug Grabber 13344, Bug Sack 6273,
  DBM 3358, DungeonManager 1783896, Goblin Pawn Stars 1831770, Habibi Perf 1809850, MaxDps 91970,
  OneForAll 1714201, OpenMap 1735937, Posty 1715921, Questie 334372, Ready Forever 1815374,
  Social Diary 1733454, Syndicator 988370, Trade Board 1602556).
- `folderUnverified` on entries whose install folder is a guess, shown in the detail pane, so a
  detection miss is explained instead of looking like a bug.

### Fixed
- Descriptions that did not match the addon. Several entries described a different addon than the
  one linked: Trade Board was called a crafting-order board (it reads trade chat into offers and
  requests), Ready Forever was called a ready check (it tracks attunements and dungeon keys),
  OpenMap was called a fog remover (it is a zoomable seamless world map), Polestar was called a
  coordinate tool (it is a 1-60 leveling guide), Habibi Perf was called a damage meter (it is an
  FPS, ping, stutter and per-addon CPU monitor), SNRN Rummage was called a bag search (it keeps
  one macro per consumable type), Social Diary was called manual notes (it records interactions
  automatically), and Spoken: English was described as containing the audio (it is a meta package
  with no code or audio that pulls Spoken and the English packs).
- Posty Forever is filed under Economy instead of Guild Leadership: it is a mailbox addon.
- Profession Master and FDB Loot Rolls moved out of Guild Leadership into Economy and Gear, which
  is what they actually do. GuildTool keeps Guild Leadership.
- **GuildByMorricette (GBM) is gone from the catalog.** No CurseForge project of that name could
  be found, so the entry and its guessed folders were removed rather than shipped unverified.
- Baganator, DungeonManager and Questie now state their real dependencies (Syndicator, Questie,
  QuestieDB), which the CurseForge app resolves for you.
- Spoken: English is detected from its module folders (Spoken_Quests, Spoken_Places, Spoken_Books,
  Spoken_Readables), so the bare Spoken core addon no longer counts as the English set installed.

### Changed
- Long catalog names are shortened in the list row and shown in full in a hover tooltip, so
  "SNRN Rummage - Smart Consumables" no longer runs under the status pill.
- Catalog category chips wrap onto a second row when the tab is narrow. Seven fixed chips already
  filled the bar at the minimum window width; an eighth would have been clipped.
- The catalog detail pane states the project id, or "unconfirmed", plus a folder warning when the
  install folder is a guess. The old "search link" fallback is gone: every listed project page is
  confirmed, so the catalog always links the real project.

## [1.8.0] - 2026-12-03

QA and polish release. No new features, no new recommendations, and the required addons are
unchanged: Profession Master, FDB Loot Rolls and GuildTool.

### Removed
- ForeverDB is gone from the catalog entirely. It overlapped FDB Loot Rolls and was never one of
  the essentials. Ignore and dismiss flags saved for it are pruned on first load, so no
  SavedVariables entry is left pointing at an addon the addon no longer knows.

### Fixed
- Tabs had fixed 158px widths, so at the 660px minimum window width the fourth tab was clipped.
  Widths now divide the bar evenly and follow every resize.
- The window size was never saved - only the position was - so a resize was lost on every reload.
  Size and position now share one record, clamped on restore.
- Overview rows were 54px tall on a 50px pitch, and teaser rows stacked a 22px button under an
  18px pill inside a 38px row. Both overlapped their neighbours.
- The catalog's addon count was drawn on top of the last list row.
- UI errors drew a banner across the top of the active tab. They now report in the footer.
- Detection and the roster assumed C_AddOns and C_GuildInfo. On a client with only the older
  global functions, every addon was reported as missing. Both APIs are now resolved at call time.
- "Outdated" compared any two version strings, so an addon that versions itself "358" was
  reported as older than a "1.7.1" snapshot. Comparison now requires the same version shape.
- ADDON_LOADED invalidated the detection cache without rescanning, so an addon that finished
  loading after login stayed "enabled, not loaded" until /ge scan.
- /ge reset and the settings button discarded the saved window size.
- A checked checkbox lost its gold border when the mouse left it.

### Changed
- A burst of guild roster updates now refreshes the window once, 0.5s after the burst ends.
- Peer reply cooldowns are pruned, so a long session cannot grow that table.
- Joining a guild after login schedules one readiness hello instead of waiting for a reload.
- Settings gained a plain-window switch, so the /ge simple fallback is discoverable.
- Tabs gained hover colour and tooltips.
- Version wording now says the number is the snapshot the build was tested against, not live
  update information.

## [1.7.2] - 2026-12-03

- Remove the mistakenly recommended database addon from the catalog and saved preferences.
- Confirm FDB Loot Rolls project metadata and correct catalog project links.
- Update documentation and catalog regression expectations; live client testing remains outstanding.

## [1.7.1] - 2026-12-03

### Fixed
- The welcome text, README and CurseForge description still named ForeverDB as one of the three
  essentials. The three are Profession Master, FDB Loot Rolls and GuildTool; ForeverDB is an
  optional exploration entry.
- Goblin Pawn Stars was described as a price tool. It is a pawn shop mini game, so its copy now
  says so and it no longer implies an overlap with Auctionator or Cheap Upgrades.

## [1.7.0] - 2026-12-03

### Changed
- Every catalog entry now declares exactly one job, and a test fails if two entries claim the
  same job. The catalog cannot quietly grow a second addon for a job that is already covered.
- Removed Leatrix Plus (OneForAll is the guild's utility panel) and Guild Calendar (Social Diary
  already covers guild social planning).
- The catalog detail line shows the entry's job, so a player can see why each addon is there.

## [1.6.0] - 2026-12-03

### Changed
- Catalog follows the guild's own tool choices: AtlasLoot, Postal and Bagnon are gone, replaced
  by Baganator and Syndicator from the same family.
- Polestar now states plainly that it handles getting somewhere, so no separate dungeon
  navigation addon is recommended next to it.
- Posty Forever explains that it already covers mail, which is why no mailbox addon is listed.

## [1.5.0] - 2026-12-03

### Added
- Seven optional catalog entries that fill gaps the first set left open: Questie, AtlasLoot,
  Bagnon, Postal, Deadly Boss Mods, Leatrix Plus and Guild Calendar. Each one explains what it
  does, why a guild member would want it, and which existing entry it overlaps with.
- All seven are unconfirmed projects, so they copy a CurseForge search link rather than a guessed
  project page, and none of them is ever installed automatically.

## [1.4.0] - 2026-12-03

### Fixed
- Installed addons showed "Unknown" or "Not installed" when their folder name did not match the
  guessed alias. Detection now ignores case, spacing and punctuation (`SNRN_Rummage`,
  `snrn-rummage` and `SNRN Rummage` are the same), and falls back to the addon's title.
- Optional entries can now carry match phrases for addons whose folder name is not known in
  advance. Short phrases must match a whole word, so `GBM` cannot match inside `GBMadness`.

### Changed
- "Rec Posty Forever" is now "Posty Forever" and matches the Posty folder or title.
- "SNRN Ruumage" is now "SNRN Rummage - Smart Consumables", matching the real addon name.

### Added
- The catalog detail line names the folder an addon was detected as, so a mismatch is visible.

## [1.3.0] - 2026-12-03

### Fixed
- Checkboxes showed no state: the tick was the Blizzard checkmark texture, which this client
  does not have. The box now draws a solid gold fill and the label reads `[x]` or `[ ]`, so the
  state is visible even if no texture loads at all.
- Clicking a tab whose module failed to load did nothing at all, leaving the previous page on
  screen. The clicked tab is now always shown, and if its module is missing the page says so.
- Every Settings action now confirms itself in a line at the top of the page instead of only
  in chat, which is invisible while the window is open.

### Added
- `/ge debug` lists which tabs actually registered, and login prints a line if any did not.

## [1.2.0] - 2026-12-03

### Fixed
- Tabs were built while the window was still hidden, so a tab could anchor to a parent that
  reported zero size and a zero-sized scroll frame clipped its whole content away. The window
  is now shown first, then built, then laid out again once on the next frame.
- Visibility is applied before any build or refresh, so a failure in one tab can no longer
  leave another tab's empty host stacked on top of the page you asked for.

### Added
- A one-time draw check: if the visible tab contains no text at all, the addon switches to the
  plain view by itself and says so. `/ge window` goes back to the tabs.

## [1.1.1] - 2026-12-03

### Fixed
- The catalog's category filter was restored from SavedVariables, so a category clicked once
  hid every addon in the other categories on later logins - which looks exactly like the new
  entries never being added. The filter now always starts on "All", and the list shows
  "Showing N of 22" whenever a filter or search is active.

## [1.1.0] - 2026-12-03

### Added
- `/ge simple`: a plain text view with every fact the addon knows, drawn without scroll
  frames, cards or templates. The addon switches to it automatically when the window has no
  drawing area.

### Changed
- All four tabs are built when the window opens instead of on first click, so a tab can never
  be shown before it exists.
- Visibility goes through `ns.Util.show`, which falls back to `Show`/`Hide` on clients
  without `Frame:SetShown`.

## [1.0.9] - 2026-12-03

### Added
- `/ge tabs` prints every tab's visibility and size, so a blank tab can be reported in one line.

## [1.0.8] - 2026-12-03

### Fixed
- Tabs other than the one the window opened on stayed empty: switching now builds the tab on
  first open. This is why Settings and Guild Readiness looked blank while Recommended Addons
  worked - that tab was the one the window opened on.

### Added
- Fifteen requested recommendations: Trade Board, Rec Posty Forever, Bug Grabber, Bug Sack,
  Ready Forever, Dungeon Manager, GuildByMorricette, Open Map, Polestar, Goblin Pawn Stars,
  Max DPS, Habibi Perf, OneForAll, Social Diary, SNRN Ruumage. All optional, none installed
  automatically, and all flagged as unconfirmed links so the catalog copies a CurseForge
  search link instead of a guessed project page.
- Outdated detection: an installed addon older than the version this build was tested with is
  flagged in the dashboard and in the catalog detail, with both version numbers.

## [1.0.7] - 2026-12-03

### Changed
- Works in any guild with no setup. Readiness follows whichever guild the player is in; the
  guild lock is now an optional pin (`/ge pin`, `/ge unpin`) instead of a required claim.
  Data separation stays structural: guild-only channel, guild-member sender check, roster
  cache cleared on guild change.

## [1.0.6] - 2026-12-03

### Added
- Guild lock. The addon belongs to one guild: either baked into the build through
  `Core/Config.lua`, or claimed in game with `/ge claim` (guild master or officer only).
  Outside the home guild nothing is sent, accepted or collected, and the Readiness tab
  explains why instead of showing an empty roster.
- `/ge claim` and `/ge unlock`, plus a Guild section in Settings with the same two actions.

### Changed
- The footer reports `readiness off - not your guild` instead of claiming sharing is on.

## [1.0.5] - 2026-12-03

### Fixed
- Tabs rendered empty on the test client while the header, tab bar and footer worked. The tab
  content lives in a scroll frame, and a scroll frame that resolves to zero size clips its
  whole scroll child away. The window's content area, each tab host and each scroll frame are
  now anchored explicitly and sized from their parent instead of waiting for an event.
- A failing widget update no longer stops the tab layout: refresh and layout run as separate
  stages.

### Added
- Build and refresh errors now appear as a red banner inside the window, so a screenshot shows
  the exact failure.
- `/ge debug` reports the geometry of the active tab: host size, scroll size, scroll child size,
  scroll offset and the first children with their sizes.

## [1.0.4] - 2026-12-03

### Fixed
- Copy link did nothing when the copy window could not be created. The window now sits above
  the main frame, survives a missing `ChatFontNormal`, and if anything still fails the link is
  printed to chat so the button never looks dead.

### Changed
- The third essential is **FDB Loot Rolls**, not ForeverDB. ForeverDB moved to the optional
  catalog. The FDB Loot Rolls project link is not confirmed yet, so the entry claims no
  project id and is marked pending until the exact CurseForge URL is known.

## [1.0.3] - 2026-12-03

### Added
- Welcome card now greets the player by name, names their guild and carries the
  "Glory to the guild." tagline, with a clear `Start here` button to close it.
- A `Close` button in the footer next to the header `X`, and a tooltip on the header button.
- `/ge welcome` brings the welcome card back without resetting anything else.

### Fixed
- The minimap button is created again at login if it is missing, sits above the minimap's
  own buttons, and no longer depends on the minimap existing at load time.

## [1.0.2] - 2026-12-03

### Fixed
- Blank window. Button labels were given their text before a font was applied, and this
  client rejects that with `FontString:SetText(): Font not set`. The error aborted the window
  build, so only the header ever appeared. Labels are now styled first, and the test mock
  raises the same error so the mistake cannot come back.
- The minimap button was created as a plain `Frame` but called `RegisterForClicks`, which only
  exists on buttons. That threw `attempt to call a nil value` on load and prevented the button
  from appearing. It is a real `Button` now, and a minimap failure can no longer block startup.
- `T.StyleText` no longer treats a `nil` return from `SetFont` as failure, which used to reset
  every label to the default font object.
- The `/ge debug` probe marks its frame resizable before testing `StartSizing`, so a healthy
  client no longer reports a false failure.

## [1.0.1] - 2026-12-03

### Fixed
- A malformed `CreateFrame` call in the Overview teaser rows passed a frame table as the
  frame name, which can abort the tab build on a strict client.
- The window no longer depends on one widget succeeding: header, tab bar, content, footer and
  ESC handling each build in isolation, and a failing stage is reported instead of leaving a
  blank panel.
- Tab bar, content host and resize grip now get explicit frame levels above the window art.
- `T.StyleText` falls back to `SetFontObject` when the client reports no usable font path.

### Added
- `/ge debug` prints window state, per-stage build errors and a client capability probe
  (BackdropTemplate, ScrollFrame, Slider, fonts, timers, addon-message API).
- Visible error banner and a chat line whenever a UI stage or tab build fails.

## [1.0.0] - 2026-12-03

First release for World of Warcraft: Forever (interface 16001).

### Added
- Personal dashboard with a 0/3 to 3/3 readiness score for Profession Master,
  ForeverDB and GuildTool, including loaded, enabled, disabled, missing and
  incompatible states, installed versions and troubleshooting hints.
- Recommended addon catalog with search, six categories, install steps, benefit
  lists, overlap warnings, ignore/restore, CurseForge copy links and cached
  project metadata for Spoken: English, Cheap Upgrades, Layer-Swap,
  Guild Roster Manager, Auctionator and DungeonJournal.
- Guild readiness tab with opt-in sharing, per-addon versions, ready /
  incomplete / stale / offline / unverified states, search, and an officer note.
  Members without the addon are never listed or penalised.
- Dismissible first-launch welcome card, minimap button, addon compartment
  entry, `/ge` and `/guildessentials` commands.
- Diagnose view with a copyable diagnostics block.
- Automated Lua 5.1 test suite with a mocked client, static metadata checks and
  reproducible packaging.

### Security and privacy
- Guild messages are validated, size capped, rate limited, limited to current
  guild members, and contain only three status digits, three version strings, a
  timestamp and the addon version.
- Cached readiness is cleared when the guild changes. No third-party settings or
  files are read or written.
