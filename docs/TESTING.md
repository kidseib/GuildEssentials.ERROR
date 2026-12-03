# Testing

Two layers exist: an automated mocked-client suite that runs on every commit, and a manual
in-game checklist that still has to be executed by a human on a Forever client.

## Automated results (2026-12-03)

```
$ make test
135/135 tests passed, 1137 assertions, 0 failures

$ make lint
19 files checked, 0 errors, 0 warnings
```

Environment: Lua 5.1.5 built from source, no WoW client involved. The suite loads the real TOC,
loads every listed file in order into one namespace, and drives the code through a mock of the
client (`tests/mock_wow.lua`) that records addon messages, frames and timers.

### Coverage

| Area | Tests |
| --- | --- |
| Util | trim, sanitize, split, character-safe truncation, version compare, human time, hash, throttle interval + budget |
| Registry | exactly 3 required and 24 recommended, project IDs/slugs/folders, copy completeness, category set (including Debug & Performance), overlap notes, dated verification blocks, flagged unverified folders, removed entries staying removed |
| Detection | all 8 presence combinations of the three essentials, disabled, incompatible, enabled-not-loaded, unknown reason, title fallback, folder aliases, Spoken core vs Spoken: English, empty client, cache invalidation, version clamping |
| Store | defaults, corrupted SavedVariables repair (wrong types, numeric keys, negative counters), name validation, prune by age and cap, guild change, ignore/dismiss, reset paths, window position |
| Comms | protocol round-trip, 10 malformed/hostile payloads rejected, roster gate, duplicate suppression, probe reply with peer cooldown, sharing off, combat queue, burst and rolling budget, state mapping (ready/incomplete/offline/stale/unverified), 120-member burst |
| UI | category chips wrapping at the minimum width, long catalog names truncated in the row and complete in the tooltip, first-login window, every tab build + refresh + relayout, real row text, disabled explanation, readiness counts and search, 400-member roster, row pool reuse (no frame growth over 40 refreshes), long names, catalog filter/search/ignore, overlap pane, settings toggles, slash commands, guild change, opt-in notification, tab fit at the minimum width, saved and clamped window size, error surface, checkbox state sync, plain-window switch |
| Compatibility | legacy addon and roster APIs (no C_AddOns / C_GuildInfo), version-shape guard, late-load rescan, roster burst coalescing |

### Reproducing

```bash
# Lua 5.1 is required; any 5.1 binary works
lua5.1 tests/run.lua          # or: make test
luac5.1 -p $(find GuildEssentialsERROR -name '*.lua')   # or: make lint
python3 tools/check_addon.py
python3 tools/package.py
```

## Layout reference

`docs/ui-preview.html` renders the Overview and Recommended Addons tabs from the same
measurements the Lua uses (760x560 default window, 50 px addon rows, 300 px catalog list). Use it
to review spacing and hierarchy without a client. It is a hand-built HTML sketch, not a client
screenshot, and it is labelled as such at the top of the file.

## What the automated suite cannot prove

* The mock is not the client. Frame geometry (`GetStringHeight`, anchors) is approximated, so
  clipping can only be judged visually.
* `C_AddOns.GetAddOnInfo` reason strings, `C_ChatInfo.SendAddonMessage` behaviour and guild
  roster availability on Forever are taken from the published API documentation, not observed.
* CurseForge auto-installation of the three relations has not been tested with the real app.

## Manual in-game checklist (not yet performed)

Mark each item only after doing it on a Forever client. None of these are done.

### Install and first run
- [ ] Fresh `WTF` + `Interface/AddOns` with only GuildEssentials.ERROR present: window opens, 0/3, no Lua error.
- [ ] Install only Profession Master: score 1/3, the other two rows say Missing with a link.
- [ ] Install all three: 3/3, versions shown, "Open" buttons open each addon.
- [ ] Disable GuildTool in the AddOns list and reload: row says Disabled with the reload hint.
- [ ] Simulate an incompatible addon (wrong interface in its TOC): row says Incompatible.
- [ ] Delete `GuildEssentialsERRORDB` between sessions: settings return to defaults, no error.

### 1.9.0 regression checks

Run these in the client before publishing; the automated suite covers them against the mock only.

1. Install the 1.9.0 zip alone, with none of the three essentials: the window opens, the score
   reads 0/3, and each row names the missing addon and links its CurseForge page.
2. Install all three through CurseForge: score reads 3/3, versions match the installed files.
3. Disable GuildTool in the addon list and reload: its row reads "Installed, not loaded" and the
   other two stay loaded. Re-enable it and `/ge scan`.
4. Open Recommended Addons with two guildmates who have different optional addons: each side sees
   only its own installed/missing state, and nothing is shared for optional addons.
5. `/ge recommended`, `/ge readiness`, `/ge settings`: each opens its tab.
6. Resize the window to its minimum, open Settings: no text is clipped and nothing runs under the
   scroll bar.
7. Guild Readiness with one guildmate missing FDB Loot Rolls: their GuildTool version is still
   listed.

### 1.10.0 regression checks - whole guild audit

1. Guild Readiness with the audit off: only participants are listed, exactly as in 1.9.0.
2. Tick **Whole guild**: every roster member appears. Members who answered show their state and
   score; everybody else shows a grey **No data** pill, `-` where the score goes, and the line
   "Online now | no reply yet" or "Offline when last seen | no reply yet".
3. Count the summary against the roster: `Guild:` must equal the guild size, `Answered:` the
   number of rows with a real state, `No data:` the rest, `Online now:` the silent rows that are
   online.
4. Hover a **No data** pill: the tooltip names all three possible reasons and states that nobody
   is marked as missing addons.
5. Untick **Whole guild**, close the window, `/reload`, reopen: the participant list is back and
   nobody is left with an empty readiness tab.
6. Invite/remove a guildmate while the audit is open, then `/ge scan`: the roster and the counts
   follow the change, and a removed member with a cached record is a count (`left`), not a row.
7. Turn sharing off on a second account that has the addon: that member becomes **No data**, not
   a zero score - the exact case the audit must never misreport.
8. In a 500-member guild the window stays responsive and the list stops at 300 rows while the
   summary still reports the real guild size.

### 1.8.2 regression checks (from the in-game bug report)
- [ ] Recommended Addons: `Dungeons` and `Debug & Performance` chips sit side by side without overlap;
      at the minimum window width the last chip wraps to a second row instead of clipping.
- [ ] A long name ("SNRN Rummage - Smart Consumables") is shortened with an ellipsis, the full name
      appears in the hover tooltip, and the status pill next to it stays on one line.
- [ ] Every status pill in a list has the same width and its text never wraps.
- [ ] No gold rule crosses the tab content at rest, and none stays still while a list scrolls. The only
      window-wide rules are the ones under the header and under the tab bar.
- [ ] SNRN Rummage, installed from CurseForge into `Interface/AddOns/Rummage`, shows **Loaded** with
      version 0.5.0 in the catalog and on the Overview dashboard, not "Not installed".
- [ ] `/rum` opens the Rummage window; the catalog lists `/rum` and `/rummage` as its commands.
- [ ] Overview and Guild Readiness show the same three fixes (rules, pills, fitted names).

### Layout and readability
- [ ] Window at minimum size (660x460): no clipped text, scrollbars appear where needed.
- [ ] Window at maximum size (1040x800): detail pane and lists stretch, nothing overlaps.
- [ ] UI scale 0.64 and 1.0: text stays legible, tab labels do not overlap.
- [ ] German client (`deDE`): German TOC notes show in the AddOns list, no missing glyphs.
- [ ] Long character name (25+ chars) in Guild Readiness: truncated, no overlap with the pill.
- [ ] 500-member guild roster: readiness tab opens without a hitch, search stays responsive.

### Behaviour
- [ ] `/ge`, `/guildessentials`, `/ge help`, each subcommand.
- [ ] Minimap button: click opens, right click opens Settings, drag repositions and survives reload.
- [ ] Compartment button (addon list minimap menu) opens the window.
- [ ] Onboarding: dismiss, reload, stays dismissed; `/ge reset` brings it back.
- [ ] Ready/incomplete/stale/offline states with two accounts in one guild.
- [ ] Member without the addon never appears in the list.
- [ ] Change guild: cached participants disappear immediately.
- [ ] Two clients sharing readiness: values arrive within seconds, no chat spam.
- [ ] `/ge share off`: no outgoing messages (check with a second client), list stops updating.
- [ ] Combat: open the window, pull a mob, resize and click tabs; no taint or errors.
- [ ] Logout and reload 5 times: no growing memory, no duplicate frames (`/dump` frame count).

### CurseForge
- [ ] Clean CurseForge app profile: installing GuildEssentials.ERROR pulls the three essentials.
- [ ] The six recommendations are **not** installed automatically.
- [ ] Uploaded ZIP installs without a "missing dependency" warning.
