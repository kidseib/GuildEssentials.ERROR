local addonName, ns = ...

--- Guild readiness sharing.
---
--- Only a tiny, fixed record leaves the client: which of the three essential addons is
--- loaded (1), installed but unusable (2) or missing (0), plus the three addon versions.
--- Everything is validated on arrival, rate limited on send, and dropped silently when
--- malformed. No names, levels, gear, locations or notes are transmitted.
local C = {}
ns.Comms = C

C.PREFIX = "GuildEss"
C.PROTOCOL = 1
C.HEADER = "GEX1"
C.MAX_PAYLOAD = 160
C.SEND_INTERVAL = 5
C.SEND_BUDGET = 10
C.REPLY_MIN = 1.5
C.REPLY_MAX = 4.5
C.PEER_COOLDOWN = 45
C.HELLO_INTERVAL = 600
C.STALE_AFTER = 15 * 60
C.MAX_ROSTER = 500

local sendGate = ns.Util.newThrottle(C.SEND_INTERVAL, C.SEND_BUDGET, 60)
local peerReplies = {}
local recent = {}
local pendingHello = false
local roster = {}
local rosterNames = {}
local rosterList = {}
local rosterSize = 0

local function normalizeName(name)
    name = ns.Util.sanitize(name or "", 60)
    if name == "" then return "" end
    local short = name:match("^([^%-]+)")
    return ns.Util.lower(short or name)
end

--- Guild roster names and online state, refreshed only on roster events.
function C.RefreshRoster()
    roster, rosterNames, rosterList, rosterSize = {}, {}, {}, 0
    local request, count, get = ns.Util.rosterApi()
    if not request then return end
    pcall(request)
    local total = 0
    local ok, value = pcall(count)
    if ok and type(value) == "number" then total = value end
    if total > C.MAX_ROSTER then total = C.MAX_ROSTER end
    for position = 1, total do
        local result = { pcall(get, position) }
        if result[1] and type(result[2]) == "string" and result[2] ~= "" then
            local key = normalizeName(result[2])
            if key ~= "" and not roster[key] then
                local record = {
                    name = ns.Util.sanitize(result[2], 60),
                    online = result[10] == true,
                    status = type(result[11]) == "string" and result[11] or nil,
                    rank = tonumber(result[4]),
                    level = tonumber(result[5]),
                }
                roster[key] = record
                rosterNames[#rosterNames + 1] = key
                rosterList[#rosterList + 1] = record
                rosterSize = rosterSize + 1
            end
        end
    end
    table.sort(rosterList, function(left, right) return ns.Util.lower(left.name) < ns.Util.lower(right.name) end)
end

function C.RosterSize()
    return rosterSize
end

--- Every member of the current guild, sorted by name. Read-only: callers must not mutate it.
--- Empty when the client has not handed over a roster yet, which the audit treats as "unknown".
function C.RosterEntries()
    return rosterList
end

function C.RosterState(name)
    local record = roster[normalizeName(name)]
    if not record then return nil end
    return record.online and "online" or "offline"
end

function C.IsGuildMember(name)
    if rosterSize == 0 then return true end
    return roster[normalizeName(name)] ~= nil
end

local function inGuild()
    return type(IsInGuild) == "function" and IsInGuild() == true
end

local function canSend()
    if InCombatLockdown and InCombatLockdown() then return false end
    if not inGuild() then return false end
    if ns.Guild and not ns.Guild.IsHome() then return false end
    if not (C_ChatInfo and type(C_ChatInfo.SendAddonMessage) == "function") then return false end
    return true
end

function C.Register()
    if C_ChatInfo and type(C_ChatInfo.RegisterAddonMessagePrefix) == "function" then
        pcall(C_ChatInfo.RegisterAddonMessagePrefix, C.PREFIX)
    end
end

local function sendRaw(payload)
    if #payload > C.MAX_PAYLOAD then return false end
    if not canSend() then return false end
    if not sendGate() then return false end
    local ok = pcall(C_ChatInfo.SendAddonMessage, C.PREFIX, payload, "GUILD")
    if ok then
        local stats = ns.Store.Stats()
        stats.sends = stats.sends + 1
        return true
    end
    return false
end

local function dash(value)
    if type(value) ~= "string" or value == "" then return "-" end
    local cleaned = value:gsub("[^%w%.%-%+]", "")
    if #cleaned > 24 then cleaned = cleaned:sub(1, 24) end
    if cleaned == "" then return "-" end
    return cleaned
end

--- Builds the state message from a detection snapshot.
function C.BuildState(data)
    local versions = {}
    for index, resolved in ipairs(data.required) do
        versions[index] = dash(resolved.version)
    end
    return table.concat({
        C.HEADER, "S", data.bits, tostring(data.score),
        versions[1] or "-", versions[2] or "-", versions[3] or "-",
        tostring(ns.Util.now()), dash(ns.version or ""),
    }, "|")
end

--- Broadcasts a probe. Returns false when the gate, combat or guild state blocks it.
function C.SendHello()
    if not ns.Store.GetSetting("share") then return false end
    if InCombatLockdown and InCombatLockdown() then
        pendingHello = true
        return false
    end
    local payload = table.concat({ C.HEADER, "H", tostring(ns.Util.now()) }, "|")
    local sent = sendRaw(payload)
    if sent then
        ns.Store.Meta().lastHello = ns.Util.now()
        pendingHello = false
    end
    return sent
end

function C.FlushPending()
    if pendingHello then C.SendHello() end
end

local function scheduleReply(sender)
    local now = ns.Util.clock()
    local until_ = peerReplies[sender]
    if until_ and until_ > now then return false end
    -- Expired cooldowns are dropped as we go: the table is bounded by the number of peers who
    -- spoke recently, not by everyone who ever spoke.
    if ns.Util.count(peerReplies) > 200 then
        local kept = {}
        for name, expiry in pairs(peerReplies) do
            if expiry > now then kept[name] = expiry end
        end
        peerReplies = kept
    end
    peerReplies[sender] = now + C.PEER_COOLDOWN

    local delay = C.REPLY_MIN + math.random() * (C.REPLY_MAX - C.REPLY_MIN)
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(delay, function()
            if not ns.Store.GetSetting("share") then return end
            local data = ns.Detect.Snapshot()
            sendRaw(C.BuildState(data))
        end)
    end
    return true
end

local function validVersion(value)
    return value == "-" or (type(value) == "string" and #value <= 24 and value:match("^[%w%.%-%+]+$") ~= nil)
end

local function parseState(fields)
    local bits, score = fields[3], tonumber(fields[4])
    if type(bits) ~= "string" or not bits:match("^[012]+$") or #bits ~= ns.Registry.REQUIRED_COUNT then
        return nil
    end
    if not score or score < 0 or score > ns.Registry.REQUIRED_COUNT or score ~= math.floor(score) then
        return nil
    end
    local counted = 0
    for position = 1, #bits do
        if bits:sub(position, position) == "1" then counted = counted + 1 end
    end
    if counted ~= score then return nil end

    -- A missing version is stored as false rather than nil: a nil hole would end an ipairs walk
    -- and hide the versions that follow it.
    local versions = {}
    for index = 1, ns.Registry.REQUIRED_COUNT do
        local value = fields[4 + index]
        if not validVersion(value) then return nil end
        versions[index] = (value ~= "-") and value or false
    end
    if #fields > 6 + ns.Registry.REQUIRED_COUNT then return nil end
    if fields[6 + ns.Registry.REQUIRED_COUNT] ~= nil
        and not validVersion(fields[6 + ns.Registry.REQUIRED_COUNT]) then
        return nil
    end

    local stamp = tonumber(fields[5 + ns.Registry.REQUIRED_COUNT])
    local now = ns.Util.now()
    if not stamp or stamp < now - 3600 or stamp > now + 600 then
        stamp = now
    end
    return { bits = bits, score = score, versions = versions, stamp = stamp }
end

local function remember(sender, payload)
    local key = sender .. "#" .. ns.Util.hash(payload)
    local now = ns.Util.clock()
    if recent[key] and now - recent[key] < 60 then return false end
    recent[key] = now

    local kept, count = {}, 0
    for storedKey, stamp in pairs(recent) do
        if now - stamp < 120 then
            kept[storedKey] = stamp
            count = count + 1
        end
    end
    if count > 60 then
        for storedKey in pairs(kept) do
            kept[storedKey] = nil
            count = count - 1
            if count <= 50 then break end
        end
    end
    recent = kept
    return true
end

--- Entry point for CHAT_MSG_ADDON. Returns true when the message was a valid guild
--- readiness message (used by tests).
function C.OnAddonMessage(prefix, payload, channel, sender)
    if prefix ~= C.PREFIX then return false end
    if channel ~= "GUILD" then return false end
    if ns.Guild and not ns.Guild.IsHome() then return false end
    if type(payload) ~= "string" or #payload > C.MAX_PAYLOAD then
        ns.Store.Stats().dropped = ns.Store.Stats().dropped + 1
        return false
    end
    if type(sender) ~= "string" or ns.Util.trim(sender) == "" then
        ns.Store.Stats().dropped = ns.Store.Stats().dropped + 1
        return false
    end
    if not C.IsGuildMember(sender) then
        ns.Store.Stats().dropped = ns.Store.Stats().dropped + 1
        return false
    end

    local fields = ns.Util.split(payload, "|")
    if #fields < 3 or fields[1] ~= C.HEADER then
        ns.Store.Stats().dropped = ns.Store.Stats().dropped + 1
        return false
    end
    if not remember(sender, payload) then return false end

    local kind = fields[2]
    if kind == "H" then
        if not ns.Store.GetSetting("share") then return false end
        scheduleReply(sender)
        return true
    end
    if kind == "S" then
        local state = parseState(fields)
        if not state then
            ns.Store.Stats().dropped = ns.Store.Stats().dropped + 1
            return false
        end
        local name = ns.Util.sanitize(sender, 60)
        local stored = {
            name = name,
            bits = state.bits,
            score = state.score,
            t = ns.Util.now(),
            seen = state.stamp,
            v = {},
        }
        for index = 1, ns.Registry.REQUIRED_COUNT do
            local version = state.versions[index]
            stored.v[index] = (version and version ~= false) and version or nil
        end
        ns.Store.SetMember(name, stored)
        ns.Store.Stats().receives = ns.Store.Stats().receives + 1
        if ns.Events then ns.Events.Trigger("GUILDESSENTIALS_ROSTER_DATA") end
        return true
    end
    ns.Store.Stats().dropped = ns.Store.Stats().dropped + 1
    return false
end

--- State used by the readiness tab. Never reports nonparticipants as missing.
function C.MemberState(record)
    if not record then return nil end
    local age = ns.Util.now() - (record.t or 0)
    if age > C.STALE_AFTER then return "stale" end
    local online = C.RosterState(record.name)
    -- A record from someone who is no longer on the roster cannot be verified.
    if online == nil and C.RosterSize() > 0 then return "unverified" end
    if online == "offline" then return "offline" end
    if record.score == ns.Registry.REQUIRED_COUNT then return "ready" end
    return "incomplete"
end

function C.ClearRoster()
    roster, rosterNames, rosterList, rosterSize = {}, {}, {}, 0
end

function C.ResetPeerState()
    peerReplies = {}
    recent = {}
    pendingHello = false
end
