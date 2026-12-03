local addonName, ns = ...

--- Addon detection. One scan of the client's addon list, matched against the registry
--- by folder alias first and by addon title second, because two recommended addons
--- install into folders that differ from their project slug.
local D = {}
ns.Detect = D

D.STATUS = {
    LOADED = "loaded",
    ENABLED = "enabled",
    DISABLED = "disabled",
    MISSING = "missing",
    INCOMPATIBLE = "incompatible",
    UNKNOWN = "unknown",
}

D.LABEL = {
    loaded = "Loaded",
    enabled = "Enabled, not loaded",
    disabled = "Disabled",
    missing = "Not installed",
    incompatible = "Incompatible",
    unknown = "Unknown",
}

D.HINT = {
    loaded = "The addon is installed, enabled and running.",
    enabled = "Installed and enabled, but it has not loaded yet. It may load on demand the first time you open its window.",
    disabled = "Installed but switched off in the AddOns list. Tick its checkbox and reload the UI.",
    missing = "Not installed. Install it from CurseForge; the app adds it automatically with GuildEssentials.ERROR.",
    incompatible = "Installed, but the client refused to load it. The version is probably not built for this client version yet - update it through CurseForge.",
    unknown = "Installed, but the client did not report a usable state. Reload the UI and check the AddOns list for an error message.",
}

local index = {}
local byTitle = {}
local records = {}
local snapshot = nil

--- Addon titles carry client markup: |cAARRGGBB colour, |r reset, |T...|t texture, |H...|h
--- link, |A...|a atlas, |n newline, || literal pipe. "|cff33ccffSNRN|r Rummage" is a real TOC
--- title and must compare equal to "SNRN Rummage", so the markup is removed before matching.
local function stripEscapes(value)
    local text = tostring(value or "")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
    text = text:gsub("|T.-|t", ""):gsub("|A.-|a", "")
    -- A link is |H...|h[text]|h: drop the opening half and the closing marker.
    text = text:gsub("|H.-|h", ""):gsub("|h", "")
    text = text:gsub("|n", " "):gsub("|r", ""):gsub("||", "|")
    return text
end
D.StripEscapes = stripEscapes

--- Letters and digits only, lower case. "SNRN_Rummage", "SNRN Rummage" and "snrn-rummage"
--- all collapse to the same string, so a folder that differs only in punctuation still matches.
local function normalize(value)
    return (stripEscapes(value):lower():gsub("[^%a%d]", ""))
end

local function words(value)
    local out = {}
    for word in stripEscapes(value):lower():gmatch("[%a%d]+") do out[#out + 1] = word end
    return out
end

--- True when every word of `phrase` appears in `value`, in order and next to each other.
--- "trade board" matches "Trade Board MoP" but not "TradeSkillMaster", and "auctionator"
--- does not match "AuctionatorLite" the way a plain substring test would.
local function hasPhrase(value, phrase)
    local wanted = words(phrase)
    if #wanted == 0 then return false end
    local haystack = words(value)
    for start = 1, #haystack - #wanted + 1 do
        local hit = true
        for offset = 1, #wanted do
            if haystack[start + offset - 1] ~= wanted[offset] then
                hit = false
                break
            end
        end
        if hit then return true end
    end
    return false
end

local function safe(fn, ...)
    local ok, result = pcall(fn, ...)
    if ok then return result end
    return nil
end

--- pcall keeps every return value, unlike safe() which only forwards the first.
local function safeMany(fn, ...)
    local results = { pcall(fn, ...) }
    if results[1] then
        table.remove(results, 1)
        return unpack(results)
    end
    return nil
end

--- Reads the whole addon list once. Cheap enough to run on demand, never on a timer.
function D.Scan()
    index, byTitle, records = {}, {}, {}
    -- C_AddOns on current clients, the global functions on older ones. Both arrive in one shape.
    local addons = ns.Util.addonApi()
    if not addons then
        snapshot = nil
        return false
    end

    local count = safe(addons.count) or 0
    for position = 1, count do
        local folder = safe(addons.name, position)
        if folder and folder ~= "" then
            local name, title, _, loadable, reason, security = safeMany(addons.info, folder)
            local record = {
                folder = folder,
                title = title or name or folder,
                loadable = loadable and true or false,
                reason = reason or "",
                security = security or "",
                loaded = (safe(addons.loaded, folder) == true),
            }
            index[folder:lower()] = record
            records[#records + 1] = record
            if type(record.title) == "string" and record.title ~= "" then
                local key = stripEscapes(record.title):lower()
                -- Prefer the first match; duplicate titles are rare and harmless here.
                if not byTitle[key] then byTitle[key] = record end
            end
        end
    end
    snapshot = nil
    return true
end

local function statusFromRecord(record)
    if not record then return D.STATUS.MISSING end
    if record.loaded then return D.STATUS.LOADED end
    if record.loadable then return D.STATUS.ENABLED end
    local reason = (record.reason or ""):upper()
    if reason == "DISABLED" then return D.STATUS.DISABLED end
    if reason == "MISSING" then return D.STATUS.MISSING end
    if reason == "INTERFACE_VERSION" or reason == "DEP_MISSING" or reason == "CORRUPT" then
        return D.STATUS.INCOMPATIBLE
    end
    if reason == "" then return D.STATUS.DISABLED end
    return D.STATUS.UNKNOWN
end

local function findRecord(entry)
    for _, alias in ipairs(entry.folders or {}) do
        local record = index[alias:lower()]
        if record then return record, "folder" end
    end

    -- Same alias, ignoring punctuation and spacing: SNRN_Rummage, snrn-rummage, Snrn Rummage.
    for _, alias in ipairs(entry.folders or {}) do
        local wanted = normalize(alias)
        if wanted ~= "" then
            for _, record in ipairs(records) do
                if normalize(record.folder) == wanted then return record, "folder" end
            end
        end
    end

    if entry.titlePattern then
        local pattern = stripEscapes(entry.titlePattern):lower()
        for title, record in pairs(byTitle) do
            if title:find(pattern) then return record, "title" end
        end
    end

    -- Match phrases written for addons whose folder name is not known in advance. Every phrase
    -- is compared word by word: a substring test would let "trade board" match "TradeSkillMaster"
    -- and "auctionator" match "AuctionatorLite", which are different addons.
    for _, phrase in ipairs(entry.match or {}) do
        local wanted = normalize(phrase)
        if wanted ~= "" then
            for _, record in ipairs(records) do
                if normalize(record.folder) == wanted or hasPhrase(record.folder, phrase) then
                    return record, "folder"
                end
                if normalize(record.title) == wanted or hasPhrase(record.title, phrase) then
                    return record, "title"
                end
            end
        end
    end
    return nil
end

function D.Resolve(entry)
    if not next(index) then D.Scan() end
    local record, matchedBy = findRecord(entry)
    local status = statusFromRecord(record)
    local version = nil
    local addons = ns.Util.addonApi()
    if record and addons then
        version = safe(addons.meta, record.folder, "Version")
        if type(version) ~= "string" or version == "" then version = nil end
    end

    local resolved = {
        key = entry.key,
        entryName = entry.name,
        status = status,
        label = D.LABEL[status] or status,
        hint = D.HINT[status] or "",
        version = version and ns.Util.sanitize(version, 24) or nil,
        folder = record and record.folder or nil,
        title = record and record.title or nil,
        reason = record and record.reason or nil,
        matchedBy = matchedBy,
        detectedFolder = record and record.folder or nil,
        detectedTitle = record and record.title or nil,
        installed = record ~= nil,
        ready = (status == D.STATUS.LOADED),
        required = entry.required and true or false,
    }

    -- "Outdated" means older than the version this build of the addon was tested against.
    -- CurseForge cannot be queried from inside the client, so we compare with the snapshot
    -- in the registry and say so instead of pretending it is the newest release.
    local known = entry.verified and entry.verified.version
    if resolved.installed and resolved.version and known then
        -- Only compare versions shaped alike: an addon that versions itself "358" is not older
        -- than a snapshot "1.7.1", and saying so would be a false update warning.
        local comparison = ns.Util.compareSameShape(resolved.version, known)
        if comparison and comparison < 0 then
            resolved.outdated = true
            resolved.knownVersion = known
        end
    end
    return resolved
end

--- 1 when loaded, 2 when installed but not usable, 0 when not installed.
function D.Bits(status)
    if status == D.STATUS.LOADED then return "1" end
    if status == D.STATUS.MISSING then return "0" end
    return "2"
end

function D.Snapshot()
    if snapshot then return snapshot end
    local result = {
        required = {},
        recommended = {},
        score = 0,
        total = 0,
        bits = "",
        installedRequired = 0,
        broken = 0,
    }
    for _, entry in ipairs(ns.Registry.required) do
        local resolved = D.Resolve(entry)
        result.required[#result.required + 1] = resolved
        result.bits = result.bits .. D.Bits(resolved.status)
        if resolved.ready then result.score = result.score + 1 end
        if resolved.installed then result.installedRequired = result.installedRequired + 1 end
        if resolved.status == D.STATUS.DISABLED or resolved.status == D.STATUS.INCOMPATIBLE then
            result.broken = result.broken + 1
        end
    end
    result.total = ns.Registry.REQUIRED_COUNT
    for _, entry in ipairs(ns.Registry.recommended) do
        result.recommended[#result.recommended + 1] = D.Resolve(entry)
    end
    snapshot = result
    return result
end

function D.Get(key)
    local data = D.Snapshot()
    for _, resolved in ipairs(data.required) do
        if resolved.key == key then return resolved end
    end
    for _, resolved in ipairs(data.recommended) do
        if resolved.key == key then return resolved end
    end
    return nil
end

function D.Invalidate()
    snapshot = nil
end

--- Human readable one line used in the dashboard and in tooltips.
function D.Describe(resolved)
    if not resolved then return "Unknown addon" end
    local parts = { resolved.entryName or resolved.key, resolved.label }
    if resolved.version then parts[#parts + 1] = "v" .. resolved.version end
    return table.concat(parts, " - ")
end
