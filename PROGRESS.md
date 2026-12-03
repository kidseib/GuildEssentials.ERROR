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
* `dist/GuildEssentialsERROR-1.0.1.zip` - 18 files, 45545 bytes,
  sha256 `3149e57e25dc43867bab2d831899172c530a8fa40320d465bd414ff14bed0da3`
  (fixed timestamps, reproducible)
* `dist/GuildEssentialsERROR-1.0.1.bundle` - full git history including tag `v1.0.1`
* `docs/ui-preview.html` - labelled layout reference for the two main tabs

## Exact next action

1. **In-game pass.** Copy `dist/GuildEssentialsERROR-1.0.0.zip` into a Forever client and work
   through `docs/TESTING.md` -> "Manual in-game checklist". Fix whatever it finds, bump the patch
   version, rebuild.
2. **Capture screenshots** listed at the bottom of `docs/CURSEFORGE.md`, from the real client.
3. **Publish.** Create the GitHub repository `kidseib/GuildEssentials.ERROR`, push `master`, then:
   ```bash
   # On a machine with repository-create permission, either create the repo in the UI, or
   # import the prepared history straight from the bundle:
   git clone dist/GuildEssentialsERROR-1.0.0.bundle GuildEssentials.ERROR
   cd GuildEssentials.ERROR
   git remote set-url origin https://github.com/kidseib/GuildEssentials.ERROR.git
   git push -u origin master
   git push origin v1.0.0      # the tag already exists; this triggers the release workflow
   ```
   The tag triggers `.github/workflows/release.yml`, which re-runs the tests and attaches the ZIP
   and checksum to a GitHub release.
4. **CurseForge.** Follow `docs/CURSEFORGE.md`: create the project, set the three required
   relations, upload the ZIP, request review.

## Blockers

* **GitHub repository creation is denied for this token.** `gh auth status` shows a logged in
  account (`kidseib`), but `gh repo create` returns
  `GraphQL: Resource not accessible by integration (createRepository)` and the token reports no
  OAuth scopes (fine-grained, permissionless). The repository therefore does not exist and
  nothing is pushed. All commits, the annotated tag `v1.0.0` and the release ZIP are ready
  locally, and `dist/GuildEssentialsERROR-1.0.0.bundle` is a complete git bundle of the
  history for a one-command transfer once a repository exists.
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
