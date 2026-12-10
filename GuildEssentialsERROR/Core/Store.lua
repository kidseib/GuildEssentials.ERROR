local addonName, ns = ...

--- Persistence. One SavedVariables table, validated on load and repaired field by field
--- so a partially written or older file never breaks the addon.
local S = {}
ns.Store = S

S.SCHEMA = 1
S.MAX_MEMBERS = 400
S.MAX_AGE = 21 * 24 * 60 * 60

local function isTable(value)
    return type(value) == "table"
end

local function isBoolean(value, fallback)
    if type(value) == "boolean" then return value end
    return fallback
end

local function isNumber(value, fallback, low, high)
    if type(value) ~= "number" or value ~= value then return fallback end
    if low and value < low then return low end
    if high and value > high then return high end
    return value
end

local function isString(value, fallback)
    if type(value) == "string" then return value end
    return fallback
end

function S.Defaults()
    return {
        schema = S.SCHEMA,
        settings = {
            minimap = true,
            minimapAngle = 210,
            share = true,
            notify = false,
            onboarded = false,
            audit = false,
            debug = false,
            lastTab = "overview",
            catalogCategory = "all",
            ignored = {},
            dismissed = {},
            win = { point = "CENTER", x = 0, y = 0 },
        },
        members = {},
        meta = { guildKey = "", lastHello = 0, lastScan = 0 },
        stats = { sends = 0, receives = 0, dropped = 0 },
    }
end

--- Normalizes an existing table into a valid database without discarding what is valid.
function S.Normalize(raw)
    local defaults = S.Defaults()
    if not isTable(raw) then return defaults end

    local db = raw
    db.schema = S.SCHEMA

    if not isTable(db.settings) then db.settings = {} end
    local settings = db.settings
    settings.minimap = isBoolean(settings.minimap, defaults.settings.minimap)
    settings.share = isBoolean(settings.share, defaults.settings.share)
    settings.notify = isBoolean(settings.notify, defaults.settings.notify)
    settings.audit = isBoolean(settings.audit, defaults.settings.audit)
    settings.onboarded = isBoolean(settings.onboarded, defaults.settings.onboarded)
    settings.debug = isBoolean(settings.debug, defaults.settings.debug)
    settings.minimapAngle = isNumber(settings.minimapAngle, defaults.settings.minimapAngle, 0, 360)
    local lock = settings.guildLock
    if type(lock) ~= "table" or type(lock.name) ~= "string" or lock.name == "" then
        settings.guildLock = nil
    else
        settings.guildLock = {
            name = lock.name:sub(1, 64),
            realm = isString(lock.realm, ""):sub(1, 64),
        }
    end
    settings.lastTab = isString(settings.lastTab, defaults.settings.lastTab)
    settings.catalogCategory = isString(settings.catalogCategory, defaults.settings.catalogCategory)
    if not isTable(settings.ignored) then settings.ignored = {} end
    if not isTable(settings.dismissed) then settings.dismissed = {} end
    -- Remove obsolete catalog preferences without resetting unrelated settings.
    settings.ignored.foreverdb = nil
    settings.dismissed.foreverdb = nil
    if not isTable(settings.win) then settings.win = {} end
    settings.win.point = isString(settings.win.point, "CENTER")
    settings.win.x = isNumber(settings.win.x, 0, -4000, 4000)
    settings.win.y = isNumber(settings.win.y, 0, -4000, 4000)

    if not isTable(db.members) then db.members = {} end
    if not isTable(db.meta) then db.meta = {} end
    db.meta.guildKey = isString(db.meta.guildKey, "")
    db.meta.lastHello = isNumber(db.meta.lastHello, 0, 0)
    db.meta.lastScan = isNumber(db.meta.lastScan, 0, 0)

    if not isTable(db.stats) then db.stats = {} end
    db.stats.sends = isNumber(db.stats.sends, 0, 0)
    db.stats.receives = isNumber(db.stats.receives, 0, 0)
    db.stats.dropped = isNumber(db.stats.dropped, 0, 0)

    -- Drop member records that lost their shape in a bad write.
    local repaired = {}
    for key, record in pairs(db.members) do
        if type(key) == "string" and isTable(record) and type(record.name) == "string" then
            repaired[key] = record
        end
    end
    db.members = repaired

    return db
end

--- Drops saved flags for catalog entries that no longer exist, so a removed recommendation
--- cannot leave an "ignored" record behind in a player's saved variables forever.
function S.PruneUnknownKeys()
    local db = S.Get()
    local known = {}
    for key in pairs(ns.Registry.byKey) do known[key] = true end
    for _, field in ipairs({ "ignored", "dismissed" }) do
        local bucket = db.settings[field]
        for key in pairs(bucket) do
            if not known[key] then bucket[key] = nil end
        end
    end
end

function S.Init(raw)
    S.db = S.Normalize(raw)
    S.PruneUnknownKeys()
    return S.db
end

function S.Get()
    if not S.db then S.db = S.Normalize(nil) end
    return S.db
end

function S.Settings()
    return S.Get().settings
end

function S.Meta()
    return S.Get().meta
end

function S.Stats()
    return S.Get().stats
end

function S.GetSetting(key)
    return S.Settings()[key]
end

function S.SetSetting(key, value)
    S.Settings()[key] = value
end

function S.ToggleSetting(key)
    local value = not S.GetSetting(key)
    S.SetSetting(key, value)
    return value
end

function S.IsIgnored(entryKey)
    return S.Settings().ignored[entryKey] == true
end

function S.SetIgnored(entryKey, ignored)
    if ignored then
        S.Settings().ignored[entryKey] = true
    else
        S.Settings().ignored[entryKey] = nil
    end
end

function S.IsDismissed(entryKey)
    return S.Settings().dismissed[entryKey] == true
end

function S.SetDismissed(entryKey, dismissed)
    if dismissed then
        S.Settings().dismissed[entryKey] = true
    else
        S.Settings().dismissed[entryKey] = nil
    end
end

--- Character names cannot contain a dash, so "Name-Realm" and "Name" are the same player.
local function memberKey(name)
    local clean = ns.Util.sanitize(name, 60)
    return ns.Util.lower(clean:match("^([^%-]+)") or clean)
end

--- Stores one participant's minimal readiness record. Rejects anything without a name.
function S.SetMember(name, record)
    local key = memberKey(name)
    if key == "" then return false end
    local db = S.Get()
    if not db.members[key] and ns.Util.count(db.members) >= S.MAX_MEMBERS then
        S.Prune(ns.Util.now(), S.MAX_AGE, S.MAX_MEMBERS - 1)
    end
    record.name = ns.Util.sanitize(name, 60)
    record.t = record.t or ns.Util.now()
    db.members[key] = record
    return true
end

function S.GetMember(name)
    return S.Get().members[memberKey(name)]
end

function S.RemoveMember(name)
    S.Get().members[memberKey(name)] = nil
end

function S.GetMembers()
    return S.Get().members
end

--- Removes records older than maxAge and, if still above maxCount, the oldest ones.
function S.Prune(now, maxAge, maxCount)
    local db = S.Get()
    local cutoff = (now or ns.Util.now()) - (maxAge or S.MAX_AGE)
    local kept = {}
    for key, record in pairs(db.members) do
        if type(record.t) == "number" and record.t >= cutoff then
            kept[key] = record
        end
    end
    db.members = kept

    local limit = maxCount or S.MAX_MEMBERS
    if ns.Util.count(kept) > limit then
        local ordered = {}
        for key, record in pairs(kept) do ordered[#ordered + 1] = { key = key, t = record.t or 0 } end
        table.sort(ordered, function(left, right) return left.t < right.t end)
        for index = 1, #ordered - limit do db.members[ordered[index].key] = nil end
    end
end

function S.ClearMembers()
    S.Get().members = {}
end

--- Called whenever the guild identity is known. Clears shared data when the guild changed.
--- An empty key means "this client has not told us yet", not "the player left the guild".
--- Treating the two the same wiped every cached record on a login where the guild loads a
--- moment after PLAYER_LOGIN, so the player came back to an empty Guild Readiness tab.
function S.SyncGuild(guildKey)
    local db = S.Get()
    guildKey = guildKey or ""
    if guildKey == "" then return false end
    if db.meta.guildKey ~= guildKey then
        db.meta.guildKey = guildKey
        db.members = {}
        db.meta.lastHello = 0
        -- The counters describe traffic in one guild; carrying them over would read as if the
        -- new guild had already been answering.
        db.stats.sends, db.stats.receives, db.stats.dropped = 0, 0, 0
        return true
    end
    return false
end

function S.ResetSettings()
    local db = S.Get()
    db.settings = S.Defaults().settings
end

function S.ResetAll()
    local fresh = S.Defaults()
    for key in pairs(S.db) do S.db[key] = nil end
    for key, value in pairs(fresh) do S.db[key] = value end
end
