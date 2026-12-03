# PROGRESS

Recovery notes for an interrupted session. Read this first, then `docs/TESTING.md`.

## State: v1.8.1 release-ready, packaged, tests green

Last updated: 2026-12-03

| Milestone | State |
| --- | --- |
| M1 verify dependencies, APIs, distribution | done - `docs/RESEARCH.md`, `docs/DEPENDENCIES.md` |
| M2 detection, dashboard, onboarding | done - Core/Detect, UI/TabOverview, Modules/Onboarding |
| M3 recommended catalog, integrations | done - Core/Registry, UI/TabCatalog, Core/Integrations |
| M4 guild readiness, officer overview | done - Core/Comms, UI/TabReadiness |
| M5 UI polish, performance, bug fixes | done for 1.8.1 - see CHANGELOG and the test suite |
| M6 package, test, publish | packaged and tested; GitHub release published by CI on tag |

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
