local addonName, ns = ...

--- Release configuration.
---
--- Set homeGuild before building the release ZIP to make every copy of the addon belong to
--- one guild. Anywhere else the addon still opens, still shows the local dashboard, but it
--- never sends, never accepts readiness and never collects a roster.
---
--- Leave the name empty to ship an unlocked build: the guild master or an officer then locks
--- each copy once with /ge claim, and /ge unlock reverses it.
ns.Config = {
    homeGuild = {
        name = "",  -- e.g. "Error Cult"
        realm = "", -- optional; empty accepts that name on any realm
    },
}
