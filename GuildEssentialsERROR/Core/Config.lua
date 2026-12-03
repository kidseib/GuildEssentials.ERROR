local addonName, ns = ...

--- Release configuration.
---
--- Leave both empty for the normal release: every copy then serves whichever guild its player
--- is in, and guilds never see each other's data because readiness only travels on the guild
--- channel and the roster cache is cleared when the guild changes.
---
--- Set a name only if you want this particular build pinned to one guild. Anywhere else the
--- addon still opens and still shows the local dashboard, but it never sends, never accepts
--- readiness and never collects a roster.
ns.Config = {
    homeGuild = {
        name = "",  -- e.g. "Error Cult"
        realm = "", -- optional; empty accepts that name on any realm
    },
}
