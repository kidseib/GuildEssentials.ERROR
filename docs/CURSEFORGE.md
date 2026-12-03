# CurseForge submission pack

Everything a maintainer needs to publish GuildEssentials.ERROR, written so it can be pasted
into the CurseForge project form. No step here was executed: the repository has no CurseForge
credentials, so this is a prepared submission, not a published project.

## Project settings

| Field | Value |
| --- | --- |
| Game | World of Warcraft |
| Project name | GuildEssentials.ERROR |
| Slug (requested) | `guildessentials-error` |
| Summary | Guild companion for WoW Forever: installs the three essential guild addons and explains the optional extras. |
| Category (primary) | Guild |
| Category (secondary) | UI |
| License | MIT |
| Avatar | `docs/icon-512.png` |
| Source | https://github.com/kidseib/GuildEssentials.ERROR |
| Game version | WoW Forever, interface `16001` |

## Required dependencies (Relations tab)

| Project | Slug | Type |
| --- | --- | --- |
| Profession Master | `profession-master` | Required Dependency |
| FDB Loot Rolls | `fdb-loot-rolls` (1818063) | Required Dependency |
| GuildTool | `guildtool` | Required Dependency |

Nothing else. Do **not** add the 24 recommendations as relations. See `docs/DEPENDENCIES.md`
for the verified IDs, the `.pkgmeta` block and the exact click path.

## Project description (short, for the summary field)

> Guild companion for WoW Forever. One install brings the three addons our guild uses -
> Profession Master, FDB Loot Rolls and GuildTool - plus a private dashboard that shows what is
> installed, what is missing, and which optional extras are worth a look.

## Project description (long, for the Description tab)

```markdown
# GuildEssentials.ERROR

**One link. One installation. Three essentials. A curated set of optional extras.**

GuildEssentials.ERROR is a guild companion for World of Warcraft: Forever. It is built for
guilds that mix veterans, returning players and people who installed their first addon last
week, and for players who want to keep their own UI and their own addons.

## What you get

* **The three essentials, installed with this addon.** Profession Master, FDB Loot Rolls and
  GuildTool are required project dependencies, so the CurseForge app downloads them for you.
  This addon never enables, disables or reconfigures them.
* **A dashboard that tells the truth.** Loaded, enabled but not loaded, disabled, missing or
  incompatible - with the installed version when the client exposes it, and one concrete fix
  per problem.
* **A catalog of optional extras.** Twenty-four recommendations, searchable and categorized
  (Guild Leadership, Immersion, Gear, Economy, Exploration, Dungeons, Debug & Performance), each
  with exactly one job, what it does, why it might help and how to install it. Ignore
  the ones you do not want; nothing is ever installed for you and nothing affects your score.
* **Guild readiness, only for people who opt in.** Guildmates who share see who has the three
  essentials and which versions. Members without this addon are never listed and never marked
  as missing anything. There is no enforcement, no ranking and no shaming.

## Privacy

The only data that ever leaves your client is one short guild message: three status digits,
three version numbers, a timestamp and this addon's version. No name, level, class, gear,
location, note or play time. It is sent client to client inside the game; there is no server.
Turning it off takes one click in Settings or `/ge share off`.

## Requirements

* World of Warcraft: Forever (interface 16001)
* The three essential addons, installed automatically through CurseForge

This is not a Retail, Classic Era or 1.12 addon. It is free and open source under MIT.
```

## Upload checklist

1. `make package` and confirm `dist/GuildEssentialsERROR-<version>.zip` plus its `.sha256`.
2. Upload the ZIP to the project's **Files** tab, game version *WoW Forever* (interface 16001).
3. Release type: **Release**. Changelog: copy from `CHANGELOG.md` (current version section).
4. Confirm the Relations tab still shows exactly the three required dependencies.
5. Confirm the file page shows no "missing dependency" warning for the recommendations.
6. After approval, verify from a clean CurseForge app profile that installing
   GuildEssentials.ERROR also installs the three essentials (this is the acceptance test for
   M1/M6 and has not been performed yet).

## Moderation notes

* The addon is a genuine standalone tool: dashboard, catalog, readiness, settings, minimap,
  diagnostics. It is not an empty dependency wrapper.
* No third-party code is bundled or redistributed. Every dependency is declared as a relation
  and stays independently maintained.
* No executable payload, no obfuscation, no remote code loading, no file IO, no combat log
  parsing and no secure-code attributes. `tools/check_addon.py` enforces this list.
* Guild messages are opt-out, minimal, validated and rate limited. There is no telemetry and
  no external endpoint.

## Screenshots to capture in game (not yet captured)

1. Overview with 3/3 and with 0/3 (two screenshots).
2. Guild Readiness with at least three participants in different states.
3. Recommended Addons with the detail pane open on Auctionator (shows overlap note).
4. Settings diagnostics block.
5. Minimap button and onboarding card.

Each screenshot must come from the real client. Nothing in this repository fakes them.

## Gallery images

`docs/screenshots/` holds five images for the Gallery tab, one per tab of the window. They are
**layout renders, not in-game screenshots** (`docs/screenshots/README.md` explains how they are
generated and why that matters for the listing).

| Order | File | Caption to use |
| --- | --- | --- |
| 1 | `01-overview-3of3.png` | Your three essentials, with versions and one-click fixes |
| 2 | `02-first-launch.png` | First launch: what is required, what is optional, what is shared |
| 3 | `03-recommended-addons.png` | The optional catalog: searchable, categorised, never forced |
| 4 | `04-guild-readiness.png` | Guild readiness from members who opted in |
| 4b | `06-whole-guild-audit.png` | Whole guild audit: who is in, and who has not answered yet |
| 5 | `05-settings.png` | Sharing, pinning and diagnostics |

Caption rule: unless the image is a real capture, the caption must not imply it was taken in game.
Add "layout preview" when uploading the renders, and replace them with real captures after the
in-game pass in `docs/TESTING.md`.
