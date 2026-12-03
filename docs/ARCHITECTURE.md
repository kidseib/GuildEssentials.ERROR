# Architecture

The addon is small on purpose: four tabs, one registry, one message type, no libraries.

## Module map

| File | Responsibility |
| --- | --- |
| `Core/Util.lua` | string/number helpers, time, chat output, throttle, event bus (`ns.Events`) |
| `Core/Registry.lua` | every verified fact about the nine addons: IDs, slugs, folders, titles, categories, copy, versions |
| `Core/Store.lua` | SavedVariables schema, field-by-field repair, member records, pruning, guild switch |
| `Core/Detect.lua` | addon detection (folder alias, then title), status classification, cached snapshot |
| `Core/Comms.lua` | guild readiness protocol: build, validate, rate limit, peer cooldowns, roster gate |
| `Core/Integrations.lua` | opening a supported addon through its own slash handler; no settings access |
| `Core/Init.lua` | event wiring, slash commands, compartment callbacks |
| `UI/Theme.lua` | colors, backdrop helper, fonts, icon path |
| `UI/Widgets.lua` | button, label, status pill, card, scroll area, pooled row list, search box, checkbox, copy dialog |
| `UI/MainWindow.lua` | window shell, tab bar, lazy tab construction, footer status, position persistence |
| `UI/TabOverview.lua` | score, per-addon rows, sharing note, recommended teaser |
| `UI/TabReadiness.lua` | participant list, summary counts, search, privacy text |
| `UI/TabCatalog.lua` | filter + search list, detail pane, ignore/restore, copy link |
| `UI/TabSettings.lua` | preferences, diagnostics, reset actions |
| `Modules/Onboarding.lua` | welcome card, sharing decision, dismiss/replay |
| `Modules/Minimap.lua` | custom minimap button with drag positioning |

## Data flow

```
WoW event -> Core/Init handlers -> Detect.Scan (cached) -> Store (SavedVariables)
                                 -> Comms (send/validate) -> ns.Events
                                 -> UI.Refresh (visible tab only)
```

* Detection runs on `ADDON_LOADED` (debounced), `PLAYER_LOGIN`, `PLAYER_ENTERING_WORLD` and when
  the player presses Rescan. The snapshot is cached and invalidated, never recomputed per frame.
* `UI.Refresh` returns immediately when the window is hidden.
* The roster is read only on `GUILD_ROSTER_UPDATE` / `PLAYER_GUILD_UPDATE`, and only the name and
  online flag are kept in a temporary table; nothing from the roster is persisted.
* Incoming readiness is stored per normalized character name, capped at 400 records and pruned
  to 21 days on login/logout.

## Communication protocol (v1)

```
GEX1|S|111|3|7.3.1|0.81.1|1.15.9|1767225600|1.0.0   state
GEX1|H|1767225600                                    probe ("who is out there")
```

Validation rules, all covered by tests:

* prefix `GuildEss` and channel `GUILD` only;
* payload at most 160 characters and at most 9 fields; the field count is fixed per kind;
* bits must be exactly three characters from `012`, score must equal the count of `1`;
* versions only `[0-9A-Za-z._+-]`, at most 24 characters, `-` for unknown;
* timestamp must parse; out-of-window values are replaced with the local clock, never trusted;
* sender must be in the current roster when the roster is known (self is always accepted);
* one stored state per peer per 45 s; one reply per peer per 45 s; send gate 5 s / 10 per minute;
* sending is blocked in combat and flushed on `PLAYER_REGEN_ENABLED`.

## Why the UI cannot taint combat

Only frames we own are created, no secure templates, no `SetAttribute`, no protected functions
and no combat log access. The only `OnUpdate` handler in the codebase lives inside the minimap
button drag and is removed on drag stop; `tools/check_addon.py` fails the build if it appears
anywhere else.

## Failure behaviour

* Missing addons: the addon still loads, shows `Missing` and a link, no errors.
* Disabled/incompatible addons: `Disabled` / `Incompatible` with the reason translated into a fix.
* Corrupt SavedVariables: each field is validated and replaced individually, valid data survives.
* Guild change: cached participants are cleared so old guildmates never appear in the new guild.
* No guild: the readiness tab explains that instead of showing an empty list.
