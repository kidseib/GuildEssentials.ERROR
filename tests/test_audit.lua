local F = require("framework")

--- Guild audit: the whole roster next to what the addon heard.
---
--- The point of these tests is the line the feature must never cross: a guildmate who did not
--- answer is "no data", never "missing addons", never 0/3, and never counted in anyone's score.

local function allLoaded()
    return {
        { "ProfessionMaster", "Profession Master", { version = "7.3.1" } },
        { "FDBLootRolls", "FDB Loot Rolls", { version = "1.2.0" } },
        { "GuildTool", "GuildTool", { version = "1.15.9" } },
    }
end

local function boot(members)
    local mock, ns = F.NewAddon({ addons = allLoaded() })
    mock.guild.members = members or {}
    ns.Detect.Invalidate()
    ns.Detect.Scan()
    ns.Comms.ClearRoster()
    ns.Audit.Reset()
    ns.Comms.RefreshRoster()
    return mock, ns
end

--- A state message from a member, exactly as the client would deliver it.
local function answer(mock, ns, name)
    local payload = ns.Comms.BuildState(ns.Detect.Snapshot())
    mock.clock = mock.clock + 0.1
    ns.Comms.OnAddonMessage(ns.Comms.PREFIX, payload, "GUILD", name)
end

F.describe("Guild audit", function()
    F.test("every member appears, answered or not", function()
        local mock, ns = boot({
            { name = "Alice", online = true },
            { name = "Bromm", online = false },
            { name = "Cleo", online = true },
        })
        answer(mock, ns, "Alice")

        local rows, summary = ns.Audit.Rows()
        F.assertEquals(summary.members, 3)
        F.assertEquals(summary.answered, 1)
        F.assertEquals(summary.silent, 2)
        F.assertEquals(#rows, 3)
    end)

    F.test("a member who did not answer is no data, not a zero score", function()
        local _, ns = boot({ { name = "Bromm", online = false } })
        local rows = ns.Audit.Rows()
        F.assertEquals(#rows, 1)
        F.assertEquals(rows[1].state, "nodata")
        F.assertTrue(rows[1].silent)
        F.assertNil(rows[1].score, "a silent member has no score to show")
    end)

    F.test("silence never becomes a missing-essentials verdict", function()
        local _, ns = boot({ { name = "Bromm", online = true } })
        local rows = ns.Audit.Rows()
        F.assertEquals(rows[1].state, "nodata")
        for _, forbidden in ipairs({ "missing", "incomplete", "unverified" }) do
            F.assertTrue(rows[1].state ~= forbidden, "silence is not reported as " .. forbidden)
        end
    end)

    F.test("answered members keep their real state and score", function()
        local mock, ns = boot({
            { name = "Alice", online = true },
            { name = "Bromm", online = true },
        })
        answer(mock, ns, "Alice")
        local rows, summary = ns.Audit.Rows()
        F.assertEquals(summary.answered, 1)
        F.assertEquals(summary.silent, 1)
        F.assertEquals(rows[1].name, "Alice", "answered members sort first")
        F.assertEquals(rows[1].state, "ready")
        F.assertEquals(rows[1].score, 3)
    end)

    F.test("online silence sorts above offline silence", function()
        local _, ns = boot({
            { name = "Zoe", online = false },
            { name = "Adam", online = false },
            { name = "Mira", online = true },
        })
        local rows = ns.Audit.Rows()
        F.assertEquals(rows[1].name, "Mira")
        F.assertEquals(rows[2].name, "Adam")
        F.assertEquals(rows[3].name, "Zoe")
    end)

    F.test("the summary counts who is online without a reply", function()
        local _, ns = boot({
            { name = "Abe", online = true },
            { name = "Bea", online = true },
            { name = "Cal", online = false },
        })
        local _, summary = ns.Audit.Rows()
        F.assertEquals(summary.members, 3)
        F.assertEquals(summary.silent, 3)
        F.assertEquals(summary.online, 2)
    end)

    F.test("a cached record from someone who left the guild is counted, never shown", function()
        local mock, ns = boot({ { name = "Alice", online = true }, { name = "Bromm", online = true } })
        answer(mock, ns, "Alice")
        -- Alice leaves; her cached record stays in the database until the guild key changes.
        mock.guild.members = { { name = "Bromm", online = true } }
        ns.Comms.ClearRoster()
        ns.Comms.RefreshRoster()

        local rows, summary = ns.Audit.Rows()
        F.assertEquals(summary.members, 1)
        F.assertEquals(summary.left, 1)
        F.assertEquals(summary.answered, 0)
        F.assertEquals(#rows, 1)
        F.assertEquals(rows[1].name, "Bromm")
        F.assertEquals(rows[1].state, "nodata")
    end)

    F.test("without a roster the audit reports nothing instead of inventing members", function()
        local _, ns = boot({})
        local rows, summary = ns.Audit.Rows()
        F.assertEquals(#rows, 0)
        F.assertEquals(summary.members, 0)
        F.assertFalse(ns.Audit.Available())
        F.assertContains(ns.Audit.Explain(0), "roster is not loaded")
    end)

    F.test("the row list is capped for very large guilds", function()
        local members = {}
        local mock, nsobj = boot({})
        for index = 1, 500 do
            members[#members + 1] = { name = "Member" .. index, online = false }
        end
        mock.guild.members = members
        nsobj.Comms.ClearRoster()
        nsobj.Comms.RefreshRoster()
        local rows, summary = nsobj.Audit.Rows()
        F.assertEquals(summary.members, 500)
        F.assertEquals(summary.silent, 500)
        F.assertEquals(#rows, nsobj.Audit.MAX_ROWS)
    end)

    F.test("a roster scan is throttled between refreshes", function()
        local _, ns = boot({ { name = "Alice", online = true } })
        ns.Audit.Reset()
        local first = ns.Audit.Refresh()
        F.assertTrue(first, "the first call scans")
        F.assertFalse(ns.Audit.Refresh(), "a second call inside the window is skipped")
        F.assertTrue(ns.Audit.Refresh(true), "a forced call always scans")
    end)

    F.test("changing guild clears the roster the audit reads", function()
        local mock, ns = boot({ { name = "Alice", online = true }, { name = "Bromm", online = false } })
        local before = select(2, ns.Audit.Rows())
        F.assertEquals(before.members, 2)

        mock.guild = { name = "Another Guild", realm = "Forever", members = {} }
        mock:FireEvent("PLAYER_GUILD_UPDATE", "player")
        local rows, summary = ns.Audit.Rows()
        F.assertEquals(summary.members, 0)
        F.assertEquals(#rows, 0)
    end)
end)
