# Publishing to GitHub

The repository is ready to push. Two steps, once.

## 1. Create the empty repository

<https://github.com/new>

- Owner: `kidseib`, name: `GuildEssentials.ERROR`
- Public
- Do **not** add a README, `.gitignore` or licence: this repository already has them.

## 2. Push and release

```bash
GITHUB_TOKEN=... tools/publish.sh
```

The script runs the tests, builds the archive, pushes the branch and every tag, sets topics, and
attaches the zip plus its `.sha256` to a GitHub release named after the version in the TOC. It is
safe to re-run: existing branches, tags and releases are detected and skipped.

## Why the script stops with a message instead of creating the repository

Creating a repository needs `Administration: write`. The token used during development was
limited to contents, so it returned `403 Resource not accessible by integration`. Pushing,
tagging and releasing all work with contents access, so the only manual step is the empty
repository.

## What CI does on the first push

| Workflow | Trigger | Result |
| --- | --- | --- |
| `ci.yml` | every branch and pull request | static checks, 102 tests on the client mock, package |
| `release.yml` | tag `v*` | build, verify the checksum, publish the release with the zip and `.sha256` |

## Optional: enable GitHub Pages

Settings -> Pages -> Source: *Deploy from a branch* -> Branch `main` (or `master`), folder
`/docs`. `docs/index.html` is the landing page and points at the latest release.
