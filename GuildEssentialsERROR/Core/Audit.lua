local addonName, ns = ...

--- Guild audit: the whole roster, next to what the addon actually heard from.
---
--- The readiness tab lists only members who answered. This module answers the officer's other
--- question - "who is not in yet?" - without pretending to know more than the client does.
---
--- A member without a reply has one of three states, and the client cannot tell them apart:
--- the addon is not installed, sharing is switched off, or they have not logged in since the
--- last request. Every row for such a member says exactly that. None of them is ever labelled
--- as missing an essential addon, and none of them affects anybody else's score.
local A = {}
ns.Audit = A

A.MAX_ROWS = 300
A.SCAN_MIN = 60

local lastScan = 0

--- Refreshes the roster that Comms keeps, at most once a minute unless forced. The roster API
--- walks every member, so it is never called from a paint path or an OnUpdate.
function A.Refresh(force)
    local now = ns.Util.clock()
    if not force and (now - lastScan) < A.SCAN_MIN then return false end
    lastScan = now
    ns.Comms.RefreshRoster()
    return true
end

function A.Available()
    return ns.Comms.RosterSize() > 0
end

function A.Reset()
    lastScan = 0
end

local ORDER = { ready = 1, incomplete = 2, stale = 3, offline = 4, unverified = 5, nodata = 6 }

local function sortRows(left, right)
    local leftOrder = ORDER[left.state] or 9
    local rightOrder = ORDER[right.state] or 9
    if leftOrder ~= rightOrder then return leftOrder < rightOrder end
    -- Inside "no data", whoever is online right now is the more useful row to see first.
    if left.silent and right.silent and left.online ~= right.online then return left.online end
    return ns.Util.lower(left.name or "") < ns.Util.lower(right.name or "")
end

--- Builds the audit view. Returns rows, summary.
--- summary.members    guild size the client reported
--- summary.answered   members whose copy answered (they have the addon and share)
--- summary.silent     members who did not answer, for any of the three reasons above
--- summary.online     of those, how many are online right now
--- summary.left       cached records whose player is no longer in the guild (excluded from rows)
function A.Rows()
    local members = ns.Comms.RosterEntries()
    local summary = { members = #members, answered = 0, silent = 0, online = 0, left = 0 }
    if #members == 0 then return {}, summary end

    local byKey = {}
    for _, member in ipairs(members) do
        byKey[ns.Util.lower(member.name)] = member
    end

    local rows = {}
    local answered = {}
    for _, record in pairs(ns.Store.GetMembers()) do
        local state = ns.Comms.MemberState(record)
        local key = ns.Util.lower(record.name or "")
        if state then
            local member = byKey[key]
            if member then
                answered[key] = true
                rows[#rows + 1] = {
                    name = record.name,
                    state = state,
                    score = record.score or 0,
                    versions = record.v or {},
                    seen = record.t or 0,
                    online = member.online,
                    silent = false,
                }
                summary.answered = summary.answered + 1
            else
                -- Record from someone who is not on this roster any more: counted, never shown.
                summary.left = summary.left + 1
            end
        end
    end

    for _, member in ipairs(members) do
        local key = ns.Util.lower(member.name)
        if not answered[key] then
            rows[#rows + 1] = {
                name = member.name,
                state = "nodata",
                silent = true,
                online = member.online == true,
                score = nil,
                versions = {},
                seen = 0,
            }
            summary.silent = summary.silent + 1
            if member.online then summary.online = summary.online + 1 end
        end
    end

    table.sort(rows, sortRows)
    local trimmed = {}
    for index = 1, math.min(#rows, A.MAX_ROWS) do
        trimmed[index] = rows[index]
    end
    return trimmed, summary
end

--- The one sentence that keeps the audit honest. Shown under the summary line.
function A.Explain(memberCount)
    if memberCount == 0 then
        return "The guild roster is not loaded yet. Open the guild panel once, then press Refresh."
    end
    return "No data means the addon is not installed, sharing is off, or that member has not logged in "
        .. "since the last request. The client cannot tell those apart, so nobody is marked as missing addons."
end
