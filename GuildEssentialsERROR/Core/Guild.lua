local addonName, ns = ...

--- Guild lock. Without it, anyone who installs the addon would start collecting readiness
--- for their own guild, which is not what this tool is for. A lock records the home guild:
--- while the player is in it everything works; outside it the addon still shows the local
--- dashboard but never sends, never accepts readiness and never builds a roster.
---
--- The lock is stored in SavedVariables and set by the guild master or an officer with
--- /ge claim, so no data has to be baked into the download.
local G = {}
ns.Guild = G

local function guildInfo(unit)
    if type(GetGuildInfo) ~= "function" then return nil end
    local ok, name, rankName, rankIndex, realm = pcall(GetGuildInfo, unit or "player")
    if not ok or type(name) ~= "string" or name == "" then return nil end
    return name, rankName, rankIndex, realm
end

function G.Current()
    local name, _, _, realm = guildInfo("player")
    if not name then return nil, nil end
    if not realm or realm == "" then
        realm = type(GetRealmName) == "function" and GetRealmName() or nil
    end
    return name, realm
end

--- The guild baked into the build, if the release was configured for one guild only.
local function configLock()
    local config = ns.Config and ns.Config.homeGuild
    if type(config) == "table" and type(config.name) == "string" and config.name ~= "" then
        return config
    end
    return nil
end

function G.IsFixed()
    return configLock() ~= nil
end

function G.Lock()
    local fixed = configLock()
    if fixed then return fixed end
    local lock = ns.Store.GetSetting("guildLock")
    if type(lock) == "table" and type(lock.name) == "string" and lock.name ~= "" then
        return lock
    end
    return nil
end

--- True when the addon is unlocked, or when the player is in the guild the addon belongs to.
function G.IsHome()
    local lock = G.Lock()
    if not lock then return true end
    local name, realm = G.Current()
    if not name then return false end
    if name ~= lock.name then return false end
    if lock.realm and lock.realm ~= "" and realm and realm ~= "" and realm ~= lock.realm then
        return false
    end
    return true
end

function G.Describe()
    local lock = G.Lock()
    if not lock then return "not locked" end
    if lock.realm and lock.realm ~= "" then return lock.name .. " - " .. lock.realm end
    return lock.name
end

--- Only the guild master (rank 0) or an officer (rank 1) may change the lock. If the client
--- does not expose ranks we allow it and say so, rather than locking officers out entirely.
function G.CanManage()
    local name, rankName, rankIndex = guildInfo("player")
    if not name then return false, "Join a guild first." end
    if type(rankIndex) == "number" and rankIndex > 1 then
        return false, "Only the guild master or an officer can do that (your rank: " .. tostring(rankName) .. ")."
    end
    return true
end

function G.Claim()
    if G.IsFixed() then
        return false, "This build belongs to " .. G.Describe() .. " and cannot be re-locked."
    end
    local allowed, why = G.CanManage()
    if not allowed then return false, why end
    local name, realm = G.Current()
    if not name then return false, "Join a guild first." end
    ns.Store.SetSetting("guildLock", { name = name, realm = realm or "" })
    return true, "Guild locked to " .. tostring(G.Describe()) .. ". Readiness is now shared with this guild only."
end

function G.Clear()
    if G.IsFixed() then
        return false, "This build belongs to " .. G.Describe() .. " and cannot be unlocked."
    end
    local allowed, why = G.CanManage()
    if not allowed then return false, why end
    ns.Store.SetSetting("guildLock", nil)
    return true, "Guild lock removed. The addon now works in any guild."
end
