local addonName, ns = ...

--- Guild scoping.
---
--- Every copy of the addon serves the guild its player is in. That is already safe by
--- construction: readiness travels only on the GUILD addon channel, which never leaves the
--- guild, every incoming message is rejected unless the sender resolves as a guild member,
--- and the cached roster is wiped whenever the guild key changes. Two guilds that install
--- the addon never see each other's data.
---
--- On top of that a player can pin their own copy to one guild (Settings or /ge pin), and a
--- release can be pinned for everyone through Config.homeGuild. Pinning is optional: an
--- unpinned copy simply follows whatever guild the player is in.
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

--- The guild baked into the build, if this release was pinned for one guild only.
local function configPin()
    local config = ns.Config and ns.Config.homeGuild
    if type(config) == "table" and type(config.name) == "string" and config.name ~= "" then
        return config
    end
    return nil
end

function G.IsFixed()
    return configPin() ~= nil
end

--- The pin in force: the build's own pin, or the one this player chose. nil means the copy
--- follows the current guild.
function G.Lock()
    local fixed = configPin()
    if fixed then return fixed end
    local pin = ns.Store.GetSetting("guildLock")
    if type(pin) == "table" and type(pin.name) == "string" and pin.name ~= "" then
        return pin
    end
    return nil
end

--- True when there is no pin, or when the player is in the pinned guild.
function G.IsHome()
    local pin = G.Lock()
    if not pin then return true end
    local name, realm = G.Current()
    if not name then return false end
    if name ~= pin.name then return false end
    if pin.realm and pin.realm ~= "" and realm and realm ~= "" and realm ~= pin.realm then
        return false
    end
    return true
end

function G.Describe()
    local pin = G.Lock()
    if not pin then return "any guild" end
    if pin.realm and pin.realm ~= "" then return pin.name .. " - " .. pin.realm end
    return pin.name
end

--- Pins this copy to the guild the player is in now.
function G.Pin()
    if G.IsFixed() then
        return false, "This build is pinned to " .. G.Describe() .. " and cannot be changed."
    end
    local name, realm = G.Current()
    if not name then return false, "Join a guild first." end
    ns.Store.SetSetting("guildLock", { name = name, realm = realm or "" })
    return true, "Pinned to " .. tostring(G.Describe()) .. ". This copy now only serves that guild."
end

--- Removes the pin so the copy follows whatever guild the player is in.
function G.Unpin()
    if G.IsFixed() then
        return false, "This build is pinned to " .. G.Describe() .. " and cannot be changed."
    end
    ns.Store.SetSetting("guildLock", nil)
    return true, "Pin removed. This copy now follows whichever guild you are in."
end
