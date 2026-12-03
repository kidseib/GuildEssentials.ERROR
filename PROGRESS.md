# PROGRESS

Recovery notes for an interrupted session. Read this first, then `docs/TESTING.md`.

## State: v1.8.2 release-ready, packaged, tests green

Last updated: 2026-12-03

| Milestone | State |
| --- | --- |
| M1 verify dependencies, APIs, distribution | done - `docs/RESEARCH.md`, `docs/DEPENDENCIES.md` |
| M2 detection, dashboard, onboarding | done - Core/Detect, UI/TabOverview, Modules/Onboarding |
| M3 recommended catalog, integrations | done - Core/Registry, UI/TabCatalog, Core/Integrations |
| M4 guild readiness, officer overview | done - Core/Comms, UI/TabReadiness |
| M5 UI polish, performance, bug fixes | done for 1.8.2 - five reported defects fixed, regression tests added |
| M6 package, test, publish | packaged and tested; GitHub release published by CI on tag |

## Verified now

```bash
make all        # lint + 135 tests + dist zip + sha256
```

* `make lint` -> 19 files checked, 0 errors, 0 warnings
* `make test` -> 135/135 tests passed, 1137 assertions, 0 failures
* `dist/GuildEssentialsERROR-1.8.2.zip` - 21 files, 67770 bytes, sha256
  `a6470713e477c6b9d04d590244d6e399e9cb70426234327aeed699dffd5bf25f`
* `dist/index.html` - release page for 1.8.2 with the checksum

## What 1.8.2 changed

Five defects from an in-game QA report, each with a regression test:

1. SNRN Rummage showed "Not installed". The published package installs into `Rummage`; the folder
   alias, project id 1718516, version 0.5.0 and the `/rum` + `/rummage` commands are now recorded.
2. TOC colour markup (`|cff33ccffSNRN|r Rummage`) defeated title matching; escapes are stripped first.
3. Window-wide gold rules used the parent's mid-height `LEFT`/`RIGHT` anchors, so they floated over the
   tab content and stayed put while it scrolled. They now hang from the top edge (-58, -94).
4. Status pills wrapped onto two lines and names ran under them. Pills measure their label, share one
   width per list (`Widgets.AlignPills`), and names are fitted with `Util.FitText`.
5. Category chips were sized by a character estimate and overlapped. Chips now measure their label.

## Next action

1. Push `main`, tag `v1.8.2`, confirm the Release workflow publishes the zip and checksum.
2. CurseForge: upload `dist/GuildEssentialsERROR-1.8.2.zip`, keep the three required project relations,
   request review.
3. In-game manual pass: `docs/TESTING.md`, section "1.8.2 regression checks".

## Verified now

```bash
make all        # lint + 126 tests + dist zip + sha256
```

* `make lint` -> 19 files checked, 0 errors, 0 warnings
* `make test` -> 126/126 tests passed, 1039 assertions, 0 failures
* `dist/GuildEssentialsERROR-1.8.1.zip` - 21 files, one top-level folder, TOC at its root
  (fixed timestamps, reproducible; CI rebuilds the same bytes)
* `dist/index.html` - release page for 1.8.1 with the checksum
* `docs/ui-preview.html` - labelled layout reference

## What 1.8.1 changed

The catalog now tells the truth. A Debug & Performance category holds Bug Grabber, Bug Sack and
Habibi Perf; Posty Forever moved to Economy; Profession Master and FDB Loot Rolls moved to
Economy and Gear. Eight descriptions that described a different addon were rewritten against the
published CurseForge text, fifteen project ids were added, unverified install folders are flagged
instead of presented as fact, and GuildByMorricette was removed because no such project exists.
Category chips wrap so an eighth chip cannot be clipped, and long catalog names are truncated in
the row with the full name in a hover tooltip.

## Exact next action

1. **CurseForge upload.** Follow `docs/CURSEFORGE.md`: create the project, set the three
   required relations from `.pkgmeta`, upload `dist/GuildEssentialsERROR-1.8.1.zip`, request review.
2. **In-game pass.** Work through `docs/TESTING.md` -> "Manual in-game checklist" on a real
   Forever client. The automated suite is a mock, not the game.
3. **Screenshots** listed at the bottom of `docs/CURSEFORGE.md`, captured from the real client.

## Blockers

* **Repository administration is denied for this token.** Pushing, tagging and publishing
  releases work. Creating a repository, setting topics or the description, and enabling GitHub
  Pages return `403 Resource not accessible by integration`. Those clicks belong to the user.
* **No CurseForge credentials and no game client here.** The ZIP is built and verified; the
  upload and the in-game pass are the two things this environment cannot do.
