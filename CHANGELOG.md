# Changelog

All notable changes to GuildEssentials.ERROR are documented here.
Format follows Keep a Changelog; the project uses semantic versioning.

## [1.0.0] - 2026-12-03

First release for World of Warcraft: Forever (interface 16001).

### Added
- Personal dashboard with a 0/3 to 3/3 readiness score for Profession Master,
  ForeverDB and GuildTool, including loaded, enabled, disabled, missing and
  incompatible states, installed versions and troubleshooting hints.
- Recommended addon catalog with search, six categories, install steps, benefit
  lists, overlap warnings, ignore/restore, CurseForge copy links and cached
  project metadata for Spoken: English, Cheap Upgrades, Layer-Swap,
  Guild Roster Manager, Auctionator and DungeonJournal.
- Guild readiness tab with opt-in sharing, per-addon versions, ready /
  incomplete / stale / offline / unverified states, search, and an officer note.
  Members without the addon are never listed or penalised.
- Dismissible first-launch welcome card, minimap button, addon compartment
  entry, `/ge` and `/guildessentials` commands.
- Diagnose view with a copyable diagnostics block.
- Automated Lua 5.1 test suite with a mocked client, static metadata checks and
  reproducible packaging.

### Security and privacy
- Guild messages are validated, size capped, rate limited, limited to current
  guild members, and contain only three status digits, three version strings, a
  timestamp and the addon version.
- Cached readiness is cleared when the guild changes. No third-party settings or
  files are read or written.
