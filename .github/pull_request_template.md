## What changed

<!-- One paragraph. What a player or maintainer will notice. -->

## Why

<!-- The bug, the report, or the limitation this addresses. -->

## Checks

- [ ] `make all` passes locally (lint, 152 tests, package)
- [ ] If the Lua layout changed, `python3 tools/render_screens.py` was run and the images committed
- [ ] No third-party addon code is bundled, copied or redistributed
- [ ] The addon still loads with all three essentials missing, disabled or incompatible
- [ ] Nothing installs, enables or reconfigures another addon
- [ ] `CHANGELOG.md` has an entry if this is user-visible
