# GuildEssentials.ERROR

**One link. One installation. Three essentials. A curated set of optional extras.**

A guild companion for **World of Warcraft: Forever**. Free, open source, no account, no
subscription, no server, no telemetry.

---

## The three essentials arrive with this addon

Installing GuildEssentials.ERROR installs the three addons our guild actually runs. They are
declared as required project dependencies, so the CurseForge app fetches them for you.

- **Profession Master** - every recipe the guild knows, who can craft it, what it costs, and
  which materials are missing.
- **FDB Loot Rolls** - loot roll advice, so nobody has to ask "should I roll?" mid-pull.
- **GuildTool** - members, alts, a trade board and a group finder in one window.

These are installation dependencies, not load-time requirements. GuildEssentials.ERROR starts
normally when all three are missing, disabled or out of date, and tells you which one is which
and how to fix it. It also never enables, disables or reconfigures another addon - each of those
three stays independent, with its own settings and its own updates.

## What you see in game

**Overview** - your readiness as a score from 0/3 to 3/3, with the real state of each essential:
loaded, enabled but not loaded, disabled, missing or incompatible. Installed versions are shown
when the client exposes them, next to one concrete fix per problem and a copyable CurseForge
link for anything you do not have.

**Guild Readiness** - the guildmates who chose to share, their score and per-addon versions,
sorted by state: ready, incomplete, stale, offline, unverified.

**Whole guild audit** - one checkbox turns the readiness list into the whole roster:
`Guild: 47 | Answered: 26 | No data: 21 | Online now: 4`. Members who answered keep their real
state and score. Everyone else is one neutral row, **No data**, with no score and no verdict -
because a silent member may not have the addon, may have sharing switched off, or may simply not
have logged in since the last request. The audit reads local data only. It sends nothing.

**Recommended Addons** - twenty-four optional extras, searchable and sorted by what they do, each
with one job, what it does for you, why it might help and how to install it. Entries can be
ignored or dismissed, and the detail pane warns you when two recommendations overlap so you do
not end up running the same tool twice.

**Settings** - the minimap button, the login notification (off by default), sharing, guild
pinning, diagnostics and a data reset.

## Readiness without a roll call

Sharing is about one question: does this guildmate have the tools the guild runs? It is not a
leaderboard, and there is nothing to enforce.

- Members who never opt in are **not listed** and never marked as missing anything.
- Nobody's score goes down because of an optional addon. Optional addons are not scored at all.
- Nothing is automated: no invites, no reminders, no whispers, no kick tools.
- The whole-guild audit counts people, it does not grade them - silence is "no data", not a zero.

## Exactly what leaves your client

One short message, sent over the in-game guild addon channel and nowhere else:

```
GEX1|S|111|3|7.3.1|1.4.0|1.15.9|1767225600|1.10.0
```

Read it left to right:

- `GEX1` - protocol header, so other addons ignore the message
- `S` - a state report (`H` is a probe, asking the guild to answer)
- `111` - the three essentials: 1 loaded, 2 installed but not usable, 0 missing
- `3` - how many of them are loaded
- `7.3.1` `1.4.0` `1.15.9` - their installed versions, `-` when unknown
- `1767225600` - when the state was measured
- `1.10.0` - the version of this addon that sent it

No name, level, class, gear, location, note, play time, chat or target is ever transmitted. There
is no server component and no external endpoint - the message goes client to client, inside the
game, and only to members of your guild. Incoming messages are validated, rate limited to one per
guildmate per 45 seconds, and ignored unless the sender is a current guild member.

Turning it off takes one click in Settings, or the command `/ge share off`.

## Twenty-four optional extras, never installed for you

Recommendations are kept in this addon's catalog, not in its dependencies. Nothing here is ever
installed on your behalf, and missing one costs you nothing.

- **Guild Leadership** - Guild Roster Manager · Ready Forever
- **Immersion** - Spoken: English · OneForAll · Social Diary
- **Gear** - Cheap Upgrades · MaxDps Rotation Helper · Baganator · Syndicator
- **Economy** - Auctionator · Trade Board · Posty Forever · Goblin Pawn Stars · SNRN Rummage
- **Exploration** - Layer-Swap · OpenMap · Polestar · Questie
- **Dungeons** - DungeonJournal · DungeonManager · Deadly Boss Mods
- **Debug & Performance** - Bug Grabber · Bug Sack · Habibi Perf

Spoken: English is recommended as a separate CurseForge install on purpose: it pulls its English
voice packs through the app, and bundling that as a hard dependency would drag gigabytes of audio
into a 71 KB addon.

## Commands

- `/ge` or `/guildessentials` - open the window
- `/ge recommended` · `/ge readiness` · `/ge settings` - jump straight to that tab
- `/ge refresh` - ask the guild for readiness
- `/ge share on` · `/ge share off` - start or stop sharing
- `/ge diagnostics` - print what the addon sees (paste this into a bug report)
- `/ge minimap` · `/ge pin` · `/ge unpin` · `/ge scan` · `/ge welcome` · `/ge reset`

`/ge help` lists the rest.

## Install

1. In the CurseForge app, search for **GuildEssentials.ERROR** and press **Install**. The three
   essentials come with it.
2. Prefer a manual install? Unzip `GuildEssentialsERROR` into
   `World of Warcraft\_forever_\Interface\AddOns\` so the TOC sits at
   `AddOns\GuildEssentialsERROR\GuildEssentialsERROR.toc`.
3. `/reload`, then type `/ge`.

Installing it next to your existing addons is safe: it reads the addon list to report versions,
and writes nothing outside its own SavedVariables (`GuildEssentialsERRORDB`).

## Questions people actually ask

**Will it change my addons or my UI?** No. It never modifies another addon's settings or files,
never moves your frames, and does not replace Blizzard frames. It adds one window and an optional
minimap button.

**Do I have to share?** No. Sharing is on by default because an overview nobody joins is useless,
is explained before anything is sent, and can be switched off in one click.

**Why does it say 0/3?** The three essentials are not loaded. The dashboard names the one that is
missing or disabled and gives you the fix, usually a checkbox in the addon list and a `/reload`.

**Why is a guildmate "No data" in the audit?** One of three reasons: no GuildEssentials.ERROR,
sharing off, or no login since the last request. The client cannot tell which, so the addon does
not pretend to.

**Does it work outside my guild?** Yes. Your own dashboard works anywhere. Guild data is scoped to
the guild you are in, is wiped when you change guilds, and never travels outside it.

**Retail or Classic Era?** Neither. This is built for WoW Forever (interface 16001) and is not
tested against any other client.

## Scope, and what this page does not claim

- 22 files, 71 KB, MIT licensed, Lua 5.1, no libraries bundled.
- The dependency handling, the folder names used for detection and the addon API surface were
  checked against each project's published files for interface 16001.
- 165 automated tests run against a simulated client. The gallery images are layout previews of
  the addon's own measurements, not captures taken inside the game.
- No telemetry, no remote code loading, no file IO, no combat-log parsing, no secure-code
  attributes, no protected calls.

## Links

- Source, issues and release notes: **https://github.com/kidseib/GuildEssentials.ERROR**
- Changelog: https://github.com/kidseib/GuildEssentials.ERROR/blob/main/CHANGELOG.md
- Licence: MIT
