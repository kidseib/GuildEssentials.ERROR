local addonName, ns = ...

local U = {}
ns.Util = U

local PREFIX = "|cffd8b45aGuildEssentials.ERROR|r"

function U.now()
    return time and time() or 0
end

function U.clock()
    return GetTime and GetTime() or 0
end

function U.print(msg)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. " " .. tostring(msg))
    end
end

--- Vanilla-safe visibility. Frame:SetShown arrived after the 1.12 API, so every call site
--- goes through here instead of assuming it exists.
function U.show(frame, shown)
    if not frame then return end
    shown = shown and true or false
    if frame.SetShown then
        frame:SetShown(shown)
    elseif shown then
        frame:Show()
    else
        frame:Hide()
    end
end

function U.debug(enabled, msg)
    if enabled then U.print("|cff7f7f7f" .. tostring(msg) .. "|r") end
end

function U.trim(value)
    if type(value) ~= "string" then return "" end
    return (value:gsub("^%s+", ""):gsub("%s+$", ""))
end

function U.lower(value)
    if type(value) ~= "string" then return "" end
    return value:lower()
end

function U.starts(value, prefix)
    return type(value) == "string" and type(prefix) == "string"
        and value:sub(1, #prefix) == prefix
end

function U.clamp(value, low, high)
    if value < low then return low end
    if value > high then return high end
    return value
end

function U.count(tbl)
    local total = 0
    for _ in pairs(tbl or {}) do total = total + 1 end
    return total
end

function U.copy(source)
    local target = {}
    for key, value in pairs(source or {}) do target[key] = value end
    return target
end

--- Removes control characters and clamps length, so untrusted strings can be shown safely.
function U.sanitize(value, maxLength)
    if type(value) ~= "string" then return "" end
    local cleaned = value:gsub("[%c]", " ")
    if maxLength and #cleaned > maxLength then
        cleaned = cleaned:sub(1, maxLength)
    end
    return cleaned
end

function U.split(value, separator)
    local parts = {}
    if type(value) ~= "string" then return parts end
    local pattern = "([^" .. separator .. "]+)"
    for piece in value:gmatch(pattern) do parts[#parts + 1] = piece end
    return parts
end

function U.join(list, separator)
    return table.concat(list or {}, separator or ", ")
end

function U.safeCall(fn, ...)
    if type(fn) ~= "function" then return false, "not a function" end
    local ok, result = pcall(fn, ...)
    return ok, result
end

--- djb2 hash, used to de-duplicate incoming guild messages.
function U.hash(value)
    local hash = 5381
    for index = 1, #value do
        hash = (hash * 33 + value:byte(index)) % 4294967296
    end
    return hash
end

function U.humanTime(seconds)
    seconds = tonumber(seconds) or 0
    if seconds < 60 then return "just now" end
    if seconds < 3600 then return string.format("%d min ago", seconds / 60) end
    if seconds < 86400 then return string.format("%d h ago", seconds / 3600) end
    return string.format("%d d ago", seconds / 86400)
end

--- Splits "7.3.1" into numeric parts. Non numeric suffixes become 0 so "1.2.3-beta" still parses.
function U.versionParts(value)
    local parts = {}
    for piece in tostring(value or ""):gmatch("%d+") do
        parts[#parts + 1] = tonumber(piece) or 0
        if #parts >= 4 then break end
    end
    return parts
end

--- Compares two version strings. Returns -1, 0 or 1, and nil when neither has numbers.
function U.compareVersions(left, right)
    local a, b = U.versionParts(left), U.versionParts(right)
    if #a == 0 and #b == 0 then return nil end
    for index = 1, math.max(#a, #b) do
        local av, bv = a[index] or 0, b[index] or 0
        if av ~= bv then return av < bv and -1 or 1 end
    end
    return 0
end

--- Throttle that also enforces a rolling budget, so a burst cannot exceed the budget.
function U.newThrottle(minInterval, budget, window)
    local last = -math.huge
    local stamps = {}
    return function()
        local now = U.clock()
        if now - last < minInterval then return false end
        local cutoff = now - (window or 60)
        local kept = {}
        for _, stamp in ipairs(stamps) do
            if stamp > cutoff then kept[#kept + 1] = stamp end
        end
        stamps = kept
        if budget and #stamps >= budget then return false end
        stamps[#stamps + 1] = now
        last = now
        return true
    end
end

function U.formatScore(score, total)
    return string.format("%d/%d", score or 0, total or 0)
end

--- Tiny pub/sub used to tell the UI that cached data changed. Not a second event system:
--- it only ever fires from WoW event handlers, never from a timer.
local listeners = {}
ns.Events = {
    Subscribe = function(event, callback)
        if type(callback) ~= "function" then return end
        listeners[event] = listeners[event] or {}
        table.insert(listeners[event], callback)
    end,
    Trigger = function(event, ...)
        for _, callback in ipairs(listeners[event] or {}) do
            local ok, err = pcall(callback, ...)
            if not ok then U.debug(false, "listener error: " .. tostring(err)) end
        end
    end,
}

--- Version comes from the TOC so a release cannot drift from its metadata.
local function tocField(field)
    local function read(getter, ...)
        local ok, value = pcall(getter, ...)
        if ok then return value end
        return nil
    end
    if C_AddOns and C_AddOns.GetAddOnMetadata then
        local value = read(C_AddOns.GetAddOnMetadata, addonName, field)
        if value then return value end
    end
    if GetAddOnMetadata then
        local value = read(GetAddOnMetadata, addonName, field)
        if value then return value end
    end
    return nil
end

ns.version = tostring(tocField("Version") or "1.5.0")
ns.interfaceVersion = tonumber(tocField("Interface")) or 16001
