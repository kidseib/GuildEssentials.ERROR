# PROGRESS

Recovery notes for an interrupted session. Read this first, then `docs/TESTING.md`.

## State: v1.9.0 packaged, tested, ready to tag

Last updated: 2026-12-03

| Milestone | State |
| --- | --- |
| M1 verify dependencies, APIs, distribution | done - `docs/RESEARCH.md`, `docs/DEPENDENCIES.md` |
| M2 detection, dashboard, onboarding | done - Core/Detect, UI/TabOverview, Modules/Onboarding |
| M3 recommended catalog, integrations | done - Core/Registry, UI/TabCatalog, Core/Integrations |
| M4 guild readiness, officer overview | done - Core/Comms, UI/TabReadiness |
| M5 UI polish, performance, bug fixes | done for 1.9.0 - four QA passes, see below |
| M6 package, test, publish | packaged and tested; tag `v1.9.0` publishes the release |

## Verified now

```bash
make all        # lint + 152 tests + dist zip + sha256
```

* `make lint` -> 19 files checked, 0 errors, 0 warnings
* `make test` -> 152/152 tests passed, 1422 assertions, 0 failures
* `dist/GuildEssentialsERROR-1.9.0.zip` - 21 files, 69497 bytes, sha256
  `d7ae7c737ef56859a05c0173623f0d60656f92705ea37be4df9222c2ae059e28`
* `dist/index.html` - release page for 1.9.0 with the checksum

## What 1.9.0 changed

Four QA passes over the 1.8.2 baseline (`7b3f968`).

1. **Detection and registry** (`ef7d8ca`). Every recommended addon's published package was
   downloaded and its TOC read. Real install folders are recorded (Posty -> `Posty_Forever`,
   BugGrabber -> `!BugGrabber`, Social Diary -> `social_diary`, DungeonJournal ->
   `ForeverDungeonJournal`, Spoken -> seven `Spoken_*` folders, Questie -> `Questie` +
   `QuestieTrace`). Folder patterns are anchored (`^Auctionator$`), title patterns are specific
   (`^BugSack$`), and phrase matching compares whole words in order, so "trade board" no longer
   resolves as TradeSkillMaster.
2. **Guild communication** (`9e55869`). A missing version is stored as `false` instead of a nil
   hole, so one absent essential no longer truncates the versions after it. Per-guild counters
   reset on guild change. The readiness tab counts replies in place ("Asking the guild...") instead
   of narrating in chat.
3. **Interface** (`1571c0f`). The overview's recommended rows anchored detail text to a fixed
   offset and ran it under the status pill. Settings text was fixed at 620px in a 632px tab. A
   resize now relayouts every tab. The catalog detail pane separates verified facts from the
   evidence note. `/ge recommended`, `/ge readiness` and `/ge settings` open that tab.
4. **Documentation and release**. `docs/DEPENDENCIES.md` records the dependency lines read from
   each published TOC: the three essentials have no hard dependencies, DungeonManager
   hard-requires QuestieDB, DBM-Core requires DBM-StatusBarTimers.

## Next action

1. Push `main`, tag `v1.9.0`, confirm the Release workflow publishes the zip and checksum.
2. CurseForge: upload `dist/GuildEssentialsERROR-1.9.0.zip`, keep the three required project
   relations (Profession Master, FDB Loot Rolls, GuildTool), leave optional relations empty,
   request review. See `docs/CURSEFORGE.md`.
3. In-game manual pass: `docs/TESTING.md`, section "1.9.0 regression checks". Nothing in this
   repository has been executed in the live client; that pass is the only outstanding evidence.

## Repository presentation (2026-12-03, after 1.9.0)

* README rebuilt as a front page: centred header (icon, h3 wordmark, pitch, six badges), a facts
  table, a contents line, install that leads with the GitHub release and marks the CurseForge
  listing as awaiting review, an HTML gallery of the five renders, a documentation table and a
  release-status table that states plainly that in-game verification has not happened.
* `docs/screenshots/` (five PNGs) + `docs/screenshots/README.md`; regenerate with
  `python3 tools/render_screens.py` (Pillow required, chromium headless available at
  `/usr/bin/chromium`). Layout offsets come from `UI/MainWindow.lua` and `UI/TabOverview.lua`.
* `.github/ISSUE_TEMPLATE/` (bug form, addon suggestion form, contact links),
  `.github/pull_request_template.md`, `CONTRIBUTING.md`, `SECURITY.md`, label `catalog`.
* GitHub limitations hit here:
  - Inline `style` attributes are stripped by the sanitiser, so the wordmark uses `<h3>` (h1 and
    h2 get a GitHub border that cuts through a centred header).
  - Repo description and topics cannot be set: the automation token has no administration
    permission (`PATCH /repos` -> 403). Set them by hand in the About panel; suggested text is in
    the session notes.
