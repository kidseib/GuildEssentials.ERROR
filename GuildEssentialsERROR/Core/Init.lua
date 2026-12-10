local addonName, ns = ...

--- Event wiring. One frame, one handler table, no polling. Everything the addon does is
--- triggered by a client event or by the player opening the window.
local frame = CreateFrame("Frame")
ns.eventFrame = frame

local REFRESH_DELAY = 0.5
local refreshTimer
local helloDelay

--- "" means "not known yet". Both halves are required: a missing realm would turn the key
--- into "Name-" for one login and "Name-Realm" for the next, which reads as a guild change
--- and clears every cached readiness record.
local function guildKey()
    local name = GetGuildInfo and GetGuildInfo("player")
    if not name or name == "" then return "" end
    local realm = GetRealmName and GetRealmName() or ""
    if realm == "" then return "" end
    return name .. "-" .. realm
end

local rosterTimer
local rosterWorkTimer

local function scheduleRosterRefresh()
    if rosterTimer then rosterTimer:Cancel() end
    rosterTimer = C_Timer.NewTimer(0.4, function()
        rosterTimer = nil
        if ns.UI then ns.UI.Refresh() end
    end)
end

local function scheduleRefresh()
    if refreshTimer then refreshTimer:Cancel() end
    refreshTimer = C_Timer.NewTimer(REFRESH_DELAY, function()
        refreshTimer = nil
        -- Scan, not just invalidate: IsAddOnLoaded is captured at scan time, so an addon that
        -- finished loading after the last scan would otherwise stay "enabled, not loaded".
        ns.Detect.Scan()
        if ns.UI then ns.UI.Refresh() end
    end)
end

--- Roster events arrive in bursts while the client walks the guild list. Coalesce them into one
--- refresh so a 400 member guild does not rebuild the tab per member.
local function scheduleRosterWork()
    if rosterWorkTimer then rosterWorkTimer:Cancel() end
    rosterWorkTimer = C_Timer.NewTimer(0.5, function()
        rosterWorkTimer = nil
        local changed = ns.Store.SyncGuild(guildKey())
        if changed then
            ns.Comms.ResetPeerState()
            ns.Util.print("Guild changed - cached readiness was cleared.")
        end
        if ns.UI then ns.UI.Refresh() end
    end)
end

local function announceOnce()
    if not ns.Store.GetSetting("notify") then return end
    local data = ns.Detect.Snapshot()
    if data.score == data.total then return end
    local missing = {}
    for _, resolved in ipairs(data.required) do
        if not resolved.ready then
            missing[#missing + 1] = resolved.entryName or resolved.key
        end
    end
    ns.Util.print(string.format("Essentials %d/%d. Needs attention: %s. Type /ge for details.",
        data.score, data.total, ns.Util.join(missing, ", ")))
end

local function scheduleHello()
    if helloDelay then helloDelay:Cancel() end
    local delay = 6 + math.random() * 8
    helloDelay = C_Timer.NewTimer(delay, function()
        helloDelay = nil
        if not ns.Store.GetSetting("share") then return end
        if not (IsInGuild and IsInGuild()) then return end
        ns.Comms.SendHello()
    end)
end

local handlers = {}

function handlers:ADDON_LOADED(name)
    if name == addonName then
        GuildEssentialsERRORDB = ns.Store.Init(GuildEssentialsERRORDB or nil)
        ns.Comms.Register()
        -- A minimap button failure must never block the window or the store.
        local ok, err = pcall(ns.Minimap.Create)
        if not ok then
            ns.Util.print("|cffff6060UI error|r minimap button: " .. tostring(err))
        else
            pcall(ns.Minimap.Apply)
        end
        return
    end
    -- Another addon finished loading: its version or load state may have changed.
    scheduleRefresh()
end

function handlers:PLAYER_LOGIN()
    -- The minimap can be missing or resized at ADDON_LOADED, so make sure the button exists.
    if ns.Minimap and not ns.Minimap.IsCreated() then
        pcall(ns.Minimap.Create)
    end
    if ns.Minimap then pcall(ns.Minimap.Apply) end

    ns.Detect.Scan()
    ns.Comms.RefreshRoster()
    local changed = ns.Store.SyncGuild(guildKey())
    if changed then ns.Comms.ResetPeerState() end
    ns.Store.Prune()

    if not ns.Store.GetSetting("onboarded") then
        ns.UI.Show("overview")
    end

    -- A tab file that failed to load would otherwise only show up as a page that will not open.
    local missing = ns.UI and ns.UI.MissingTabs and ns.UI.MissingTabs() or {}
    if #missing > 0 then
        ns.Util.print("These tabs did not load: " .. table.concat(missing, ", ") .. ". Type /ge debug.")
    end

    announceOnce()
    scheduleHello()
    if ns.UI then ns.UI.Refresh() end
end

function handlers:PLAYER_ENTERING_WORLD()
    ns.Detect.Invalidate()
    local changed = ns.Store.SyncGuild(guildKey())
    if changed then
        ns.Comms.ResetPeerState()
        ns.Comms.RefreshRoster()
    end
    if ns.UI then ns.UI.Refresh() end
end

function handlers:GUILD_ROSTER_UPDATE()
    ns.Comms.RefreshRoster()
    scheduleRosterWork()
end

function handlers:PLAYER_GUILD_UPDATE()
    local changed = ns.Store.SyncGuild(guildKey())
    if changed then
        ns.Comms.ResetPeerState()
        ns.Comms.ClearRoster()
        ns.Comms.RefreshRoster()
        -- A player who joins a guild after login should see readiness without reloading.
        if ns.Store.GetSetting("share") and (IsInGuild and IsInGuild()) then scheduleHello() end
    end
    if ns.UI then ns.UI.Refresh() end
end

function handlers:CHAT_MSG_ADDON(prefix, payload, channel, sender)
    if prefix ~= ns.Comms.PREFIX then return end
    ns.Comms.OnAddonMessage(prefix, payload, channel, sender)
end

function handlers:PLAYER_REGEN_ENABLED()
    ns.Comms.FlushPending()
end

function handlers:PLAYER_LOGOUT()
    ns.Store.Prune()
end

frame:SetScript("OnEvent", function(self, event, ...)
    local handler = handlers[event]
    if handler then handler(self, ...) end
end)

for event in pairs(handlers) do
    frame:RegisterEvent(event)
end

ns.Events.Subscribe("GUILDESSENTIALS_ROSTER_DATA", scheduleRosterRefresh)


--- Slash commands -------------------------------------------------------------

-- Words a player is likely to type for a tab. The tab labels are longer than the keys, so both
-- forms are accepted instead of answering "unknown command" and printing the whole help.
local TAB_ALIASES = {
    overview = "overview", home = "overview", dashboard = "overview",
    readiness = "readiness", guild = "readiness", roster = "readiness",
    catalog = "catalog", recommended = "catalog", addons = "catalog",
    settings = "settings", options = "settings", config = "settings",
}

local function printHelp()
    ns.Util.print("/ge - open the window")
    ns.Util.print("/ge share on|off - share readiness with the guild")
    ns.Util.print("/ge refresh - ask the guild for readiness")
    ns.Util.print("/ge diagnostics - print what the addon sees")
    ns.Util.print("/ge minimap - toggle the minimap button")
    ns.Util.print("/ge reset - reset window position and the welcome card")
    ns.Util.print("/ge scan - rescan installed addons")
    ns.Util.print("/ge debug - print what the addon and the client support")
    ns.Util.print("/ge welcome - show the welcome card again")
    ns.Util.print("/ge recommended|readiness|settings - open that tab")
    ns.Util.print("/ge pin - only serve the guild you are in now")
    ns.Util.print("/ge unpin - follow whichever guild you are in")
end

local function handleSlash(message)
    local command, rest = tostring(message or ""):match("^(%S*)%s*(.-)$")
    command = (command or ""):lower()
    rest = ns.Util.trim(rest or "")

    if command == "" then
        ns.UI.Toggle()
    elseif command == "help" then
        printHelp()
    elseif command == "share" then
        if rest == "on" or rest == "off" then
            ns.Store.SetSetting("share", rest == "on")
            ns.Util.print("Guild sharing " .. (rest == "on" and "enabled" or "disabled") .. ".")
            if ns.UI then ns.UI.Refresh() end
        else
            ns.Util.print("Current sharing: " .. (ns.Store.GetSetting("share") and "on" or "off") .. ". Use /ge share on or /ge share off.")
        end
    elseif command == "refresh" then
        ns.UI.Show("readiness")
        local sent = ns.Comms.SendHello()
        ns.Util.print(sent and "Request sent." or "Could not send right now (combat, no guild, sharing off or rate limited).")
    elseif command == "diagnostics" then
        ns.Util.print(ns.Tabs.settings:DiagnosticsText():gsub("\n", " | "))
    elseif command == "minimap" then
        local shown = ns.Minimap.Toggle()
        ns.Util.print("Minimap button " .. (shown and "shown" or "hidden") .. ".")
    elseif command == "reset" then
        ns.UI.ResetPosition()
        ns.Store.SetSetting("onboarded", false)
        ns.Util.print("Window position and welcome card reset.")
        if ns.UI then ns.UI.Refresh() end
    elseif command == "welcome" then
        ns.Store.SetSetting("onboarded", false)
        ns.UI.Show("overview")
        if ns.Onboarding then ns.Onboarding.Refresh() end
        if ns.UI then ns.UI.Refresh() end
    elseif command == "simple" then
        ns.Simple.Toggle()
    elseif command == "window" then
        ns.Simple.Toggle(false)
    elseif command == "tabs" then
        for line in tostring(ns.UI.TabReport()):gmatch("[^\n]+") do
            ns.Util.print(line)
        end
    elseif command == "debug" then
        for line in tostring(ns.UI.DebugText()):gmatch("[^\n]+") do
            ns.Util.print(line)
        end
        ns.Util.print("Client probe: " .. table.concat(ns.UI.Probe(), "  "))
    elseif command == "pin" or command == "claim" then
        local ok, message = ns.Guild.Pin()
        ns.Util.print(message)
        if ok and ns.UI then ns.UI.Refresh() end
    elseif command == "unpin" or command == "unlock" then
        local ok, message = ns.Guild.Unpin()
        ns.Util.print(message)
        if ok and ns.UI then ns.UI.Refresh() end
    elseif command == "scan" then
        ns.Detect.Scan()
        ns.Detect.Invalidate()
        ns.Util.print("Addon list rescanned.")
        if ns.UI then ns.UI.Refresh() end
    elseif TAB_ALIASES[command] then
        ns.UI.Show(TAB_ALIASES[command])
    else
        ns.Util.print("Unknown command '" .. command .. "'.")
        printHelp()
    end
end

SLASH_GUILDESSENTIALSERROR1 = "/ge"
SLASH_GUILDESSENTIALSERROR2 = "/guildessentials"
SlashCmdList["GUILDESSENTIALSERROR"] = handleSlash

--- Addon compartment (the modern client's addon minimap menu) -----------------

function GuildEssentialsERROR_OnCompartmentClick()
    ns.UI.Toggle()
end

function GuildEssentialsERROR_OnCompartmentEnter(button)
    if GameTooltip and GameTooltip.SetText then
        if GameTooltip.SetOwner then
            GameTooltip:SetOwner(button or UIParent, "ANCHOR_RIGHT")
        end
        GameTooltip:SetText("GuildEssentials.ERROR", 0.95, 0.82, 0.48, 1, true)
        GameTooltip:AddLine("Guild companion for WoW Forever", 0.85, 0.84, 0.81, 1)
        GameTooltip:Show()
    end
end

function GuildEssentialsERROR_OnCompartmentLeave()
    if GameTooltip then GameTooltip:Hide() end
end
