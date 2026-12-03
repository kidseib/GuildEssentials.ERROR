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

--- Shortens text for a fixed width row. Counts characters, not bytes, so a name with a
--- multibyte letter is never cut in half.
function U.Truncate(value, maxChars)
    if type(value) ~= "string" then return "" end
    if not maxChars or maxChars < 4 or #value <= maxChars then return value end
    local pieces, used = {}, 0
    for character in value:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        if used + #character > maxChars - 3 then break end
        pieces[#pieces + 1] = character
        used = used + #character
    end
    return table.concat(pieces) .. "..."
end

--- Shortens text to a pixel budget using the font object's own measurements, so a long name
--- stops before the widget beside it instead of running underneath. Returns the input unchanged
--- when it already fits or when the font has not been measured yet.
function U.FitText(fontString, value, maxWidth)
    if type(value) ~= "string" or value == "" then return value or "" end
    if not fontString or type(maxWidth) ~= "number" or maxWidth <= 0 then return value end
    fontString:SetText(value)
    local measured = fontString:GetStringWidth()
    if type(measured) ~= "number" or measured <= maxWidth then return value end
    local chars = {}
    for character in value:gmatch("[%z\1-\127\194-\244][\128-\191]*") do chars[#chars + 1] = character end
    local low, high = 0, #chars
    while low < high do
        local mid = math.floor((low + high + 1) / 2)
        fontString:SetText(table.concat(chars, "", 1, mid) .. "...")
        local width = fontString:GetStringWidth()
        if type(width) ~= "number" or width <= maxWidth then low = mid else high = mid - 1 end
    end
    return table.concat(chars, "", 1, low) .. "..."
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

--- Resolves the addon-list API at call time. 10.0 moved everything under C_AddOns; before that
--- the same information came from global functions. Both are normalised to one shape, and the
--- legacy signature (name, title, notes, enabled, loadable, reason) is folded so callers only
--- see one "loadable" flag.
function U.addonApi()
    local api = _G.C_AddOns
    if api and type(api.GetNumAddOns) == "function" and type(api.GetAddOnName) == "function"
        and type(api.GetAddOnInfo) == "function" then
        return {
            count = function() return api.GetNumAddOns() end,
            name = function(position) return api.GetAddOnName(position) end,
            info = function(folder) return api.GetAddOnInfo(folder) end,
            loaded = function(folder) return api.IsAddOnLoaded(folder) end,
            meta = function(folder, field)
                if type(api.GetAddOnMetadata) ~= "function" then return nil end
                return api.GetAddOnMetadata(folder, field)
            end,
        }
    end
    if type(_G.GetNumAddOns) ~= "function" or type(_G.GetAddOnInfo) ~= "function" then
        return nil
    end
    return {
        count = function() return _G.GetNumAddOns() end,
        name = function(position) return _G.GetAddOnName and _G.GetAddOnName(position) or nil end,
        info = function(folder)
            local name, title, notes, enabled, loadable, reason, security = _G.GetAddOnInfo(folder)
            if name == nil then return nil end
            return name, title, notes, (enabled ~= false) and (loadable ~= false), reason, security
        end,
        loaded = function(folder)
            if type(_G.IsAddOnLoaded) ~= "function" then return nil end
            return _G.IsAddOnLoaded(folder)
        end,
        meta = function(folder, field)
            if type(_G.GetAddOnMetadata) ~= "function" then return nil end
            return _G.GetAddOnMetadata(folder, field)
        end,
    }
end

--- Resolves the guild roster API the same way: C_GuildInfo on current clients, globals before.
function U.rosterApi()
    local info = _G.C_GuildInfo
    local request = info and info.GuildRoster or _G.GuildRoster
    local count = info and info.GetNumGuildMembers or _G.GetNumGuildMembers
    local get = info and info.GetGuildRosterInfo or _G.GetGuildRosterInfo
    if type(request) ~= "function" or type(count) ~= "function" or type(get) ~= "function" then
        return nil
    end
    return request, count, get
end

--- Officer status is only used to show an extra summary line, never to gate data.
function U.isOfficer()
    local info = _G.C_GuildInfo
    if info and type(info.IsGuildOfficer) == "function" then
        local ok, value = pcall(info.IsGuildOfficer)
        if ok then return value == true end
    end
    if type(_G.IsGuildOfficer) == "function" then
        local ok, value = pcall(_G.IsGuildOfficer)
        if ok then return value == true end
    end
    return false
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

--- Compares two versions only when they are shaped alike, i.e. they carry the same number of
--- numeric components. Addons renumber themselves ("358", "1.99531", "0.81.1"), and comparing a
--- single-number build against a three-part snapshot produces update warnings that are wrong.
function U.compareSameShape(left, right)
    local a, b = U.versionParts(left), U.versionParts(right)
    if #a == 0 or #b == 0 then return nil end
    if #a ~= #b then return nil end
    return U.compareVersions(left, right)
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

ns.version = tostring(tocField("Version") or "1.10.0")
ns.interfaceVersion = tonumber(tocField("Interface")) or 16001
