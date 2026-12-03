# Gallery images

**These are layout renders, not in-game screenshots.** No WoW Forever client exists in the build
environment, so nothing here was captured from the game. They are generated from the same
measurements, colours and strings as the Lua by `tools/render_screens.py`:

| File | Tab | Shows |
| --- | --- | --- |
| `01-overview-3of3.png` | Overview | 3/3 essentials loaded, versions, the "Worth a look" teaser |
| `02-first-launch.png` | Overview | first launch: welcome card, 1/3 with one addon missing and one disabled |
| `03-recommended-addons.png` | Recommended Addons | category chips, search, list with install state, detail pane |
| `04-guild-readiness.png` | Guild Readiness | opted-in roster, ready/incomplete/stale/offline/unverified |
| `05-settings.png` | Settings | display, guild pinning, sharing, diagnostics |
| `06-whole-guild-audit.png` | Guild Readiness | whole guild audit: answered members plus neutral "No data" rows |

Regenerate after a UI change:

```bash
pip install pillow          # once
python3 tools/render_screens.py
```

Geometry comes from `UI/MainWindow.lua` (14px gutters, 42px header, rule at 58, tab bar at 62,
content to bottom 30, 158x28 tabs) and `UI/TabOverview.lua` (card 92 + 3*54 + 10, rows at 76,
segments at 36 stopping 250px short of the right edge, teaser 64 + n*42 + 48). Colours come from
`UI/Theme.lua`. Window sizes used: 760x700 for five screens, 760x578 for the first-launch view
because the sharing note and the teaser sit below the fold at that height and are therefore not
drawn.

If a change to the Lua alters these offsets, update the renderer in the same commit, otherwise the
gallery drifts away from the addon and stops being useful evidence.

## Before publishing

CurseForge shows whatever is uploaded, and a render presented as a game screenshot would be
misleading. Two options, in order of preference:

1. Replace these files with real captures from the client (the seven checks in
   `docs/TESTING.md`, section "1.10.0 regression checks", produce exactly these six views) and
   keep the same file names.
2. If the gallery must go live before that pass, upload these with captions that say
   "layout preview, not a game screenshot", and replace them after the in-game pass.
