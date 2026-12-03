# PROGRESS

Recovery notes for an interrupted session. Read this first, then `docs/TESTING.md`.

## State: v1.0.0 feature complete, release artifacts built, not published

Last updated: 2026-12-03

| Milestone | State |
| --- | --- |
| M1 verify dependencies, APIs, distribution | done - `docs/RESEARCH.md`, `docs/DEPENDENCIES.md` |
| M2 detection, dashboard, onboarding | done - Core/Detect, UI/TabOverview, Modules/Onboarding |
| M3 recommended catalog, integrations | done - Core/Registry, UI/TabCatalog, Core/Integrations |
| M4 guild readiness, officer overview | done - Core/Comms, UI/TabReadiness |
| M5 UI polish, performance, bug fixes | done - see test suite and `docs/ARCHITECTURE.md` |
| M6 package, test, publish | packaged and tested; **publishing blocked** (no credentials, no in-game client) |

## Verified now

```bash
make all        # lint + 73 tests + dist zip + sha256
```

* `make lint` -> 16 files checked, 0 errors, 0 warnings
* `make test` -> 73/73 tests passed, 429 assertions, 0 failures
* `dist/GuildEssentialsERROR-1.0.0.zip` + `.sha256` (reproducible timestamps)

## Exact next action

1. **In-game pass.** Copy `dist/GuildEssentialsERROR-1.0.0.zip` into a Forever client and work
   through `docs/TESTING.md` -> "Manual in-game checklist". Fix whatever it finds, bump the patch
   version, rebuild.
2. **Capture screenshots** listed at the bottom of `docs/CURSEFORGE.md`, from the real client.
3. **Publish.** Create the GitHub repository `kidseib/GuildEssentials.ERROR`, push `master`, then:
   ```bash
   git remote add origin https://github.com/kidseib/GuildEssentials.ERROR.git
   git push -u origin master
   git tag -a v1.0.0 -m "GuildEssentials.ERROR 1.0.0"
   git push origin v1.0.0
   ```
   The tag triggers `.github/workflows/release.yml`, which re-runs the tests and attaches the ZIP
   and checksum to a GitHub release.
4. **CurseForge.** Follow `docs/CURSEFORGE.md`: create the project, set the three required
   relations, upload the ZIP, request review.

## Blockers

* No interactive GitHub credentials in this environment (`gh` is unauthenticated; `git push`
  to `kidseib/*` returned `Resource not accessible by integration`). The repository, tag and
  release therefore do not exist yet.
* No CurseForge API key or author account, so the project and its relations cannot be created.
* No Forever game client in this container, so no in-game validation, screenshots or CurseForge
  installation test has been done. Nothing in the repository claims otherwise.

## Decisions worth keeping

* Required relations are declared in `.pkgmeta` **and** documented for the web UI, but the TOC uses
  only `OptionalDeps` so the addon always loads and can explain a missing dependency.
* Recommended addons are never relations, never dependencies, and never affect the score.
* Detection matches folder aliases first and addon titles second, because two recommendations
  install into folders that differ from their slugs.
* Guild messages carry three status digits, three versions, a timestamp and the addon version.
  No character data. Sharing defaults to on with an explicit explanation in the welcome card.
* `ns.Events` is a small internal pub/sub, not a second event loop; it fires only from event
  handlers, never from `OnUpdate`.
