local F = require("framework")

local function allLoaded()
    return {
        { "ProfessionMaster", "Profession Master", { version = "7.3.1" } },
        { "FDBLootRolls", "FDB Loot Rolls", { version = "1.2.0" } },
        { "GuildTool", "GuildTool", { version = "1.15.9" } },
    }
end

local function withComms(options)
    local mock, ns = F.NewAddon(options)
    mock.guild.members = options and options.members or {}
    ns.Detect.Invalidate()
    ns.Detect.Scan()
    ns.Comms.ClearRoster()
    if options and options.roster ~= false then ns.Comms.RefreshRoster() end
    return mock, ns
end

F.describe("Comms", function()
    F.test("state message round-trips through the validator", function()
        local mock, ns = withComms({ addons = allLoaded() })
        local data = ns.Detect.Snapshot()
        local payload = ns.Comms.BuildState(data)
        F.assertContains(payload, "GEX1|S|111|3|7.3.1|1.2.0|1.15.9|")

        local accepted = ns.Comms.OnAddonMessage(ns.Comms.PREFIX, payload, "GUILD", "Alice")
        F.assertTrue(accepted, "valid state from a guild member is accepted")

        local record = ns.Store.GetMember("Alice")
        F.assertNotNil(record)
        F.assertEquals(record.score, 3)
        F.assertEquals(record.bits, "111")
        F.assertEquals(record.v[1], "7.3.1")
        F.assertEquals(record.v[2], "1.2.0")
        F.assertEquals(record.v[3], "1.15.9")
        F.assertEquals(ns.Store.Stats().receives, 1)
    end)

    F.test("missing versions are encoded as a dash", function()
        local _, ns = withComms({ addons = {} })
        local payload = ns.Comms.BuildState(ns.Detect.Snapshot())
        F.assertContains(payload, "GEX1|S|000|0|-|-|-|")
    end)

    F.test("malformed and hostile input is rejected without storing anything", function()
        local _, ns = withComms({ addons = allLoaded() })
        local cases = {
            { prefix = "Other", payload = "GEX1|S|111|3|-|-|-|1|x", reason = "wrong prefix" },
            { prefix = "GuildEss", payload = "GEX1|S|111|3|-|-|-|1|x", channel = "PARTY", reason = "wrong channel" },
            { prefix = "GuildEss", payload = "NOPE|S|111|3|-|-|-|1|x", reason = "wrong header" },
            { prefix = "GuildEss", payload = "GEX1|S|1111|3|-|-|-|1|x", reason = "bits too long" },
            { prefix = "GuildEss", payload = "GEX1|S|111|2|-|-|-|1|x", reason = "score does not match bits" },
            { prefix = "GuildEss", payload = "GEX1|S|111|3|-|-|-|1|<script>", reason = "invalid characters" },
            { prefix = "GuildEss", payload = "GEX1|S|333|3|-|-|-|1|x", reason = "invalid bit values" },
            { prefix = "GuildEss", payload = "GEX1|X|111|3|-|-|-|1|x", reason = "unknown kind" },
            { prefix = "GuildEss", payload = "GEX1|S|111|99|-|-|-|1|x", reason = "score out of range" },
            { prefix = "GuildEss", payload = string.rep("A", 400), reason = "oversized" },
        }
        for _, case in ipairs(cases) do
            local accepted = ns.Comms.OnAddonMessage(case.prefix, case.payload, case.channel or "GUILD", "Mallory")
            F.assertFalse(accepted, case.reason)
        end
        F.assertEquals(ns.Util.count(ns.Store.GetMembers()), 0)
        F.assertTrue(ns.Store.Stats().dropped >= 6, "drops are counted")
    end)

    F.test("messages from players outside the roster are dropped", function()
        local _, ns = withComms({ addons = allLoaded(), members = { { name = "Alice", online = true } } })
        F.assertEquals(ns.Comms.RosterSize(), 1)
        local payload = ns.Comms.BuildState(ns.Detect.Snapshot())
        F.assertFalse(ns.Comms.OnAddonMessage(ns.Comms.PREFIX, payload, "GUILD", "Stranger"))
        F.assertTrue(ns.Comms.OnAddonMessage(ns.Comms.PREFIX, payload, "GUILD", "Alice-Forever"))
    end)

    F.test("duplicate messages inside the window are ignored", function()
        local _, ns = withComms({ addons = allLoaded() })
        local payload = ns.Comms.BuildState(ns.Detect.Snapshot())
        F.assertTrue(ns.Comms.OnAddonMessage(ns.Comms.PREFIX, payload, "GUILD", "Alice"))
        F.assertFalse(ns.Comms.OnAddonMessage(ns.Comms.PREFIX, payload, "GUILD", "Alice"))
    end)

    F.test("a probe is answered once per peer, after a random delay", function()
        local mock, ns = withComms({ addons = allLoaded() })
        local probe = "GEX1|H|" .. tostring(ns.Util.now())
        F.assertTrue(ns.Comms.OnAddonMessage(ns.Comms.PREFIX, probe, "GUILD", "Alice"))
        F.assertEquals(#mock.sent, 0, "reply is scheduled, not immediate")

        mock:RunTimers()
        F.assertEquals(#mock.sent, 1, "one reply after the delay")
        F.assertEquals(mock.sent[1].channel, "GUILD")
        F.assertContains(mock.sent[1].message, "GEX1|S|111|3")

        mock.clock = mock.clock + 1
        F.assertTrue(ns.Comms.OnAddonMessage(ns.Comms.PREFIX, "GEX1|H|" .. tostring(ns.Util.now() + 1), "GUILD", "Alice"))
        mock:RunTimers()
        F.assertEquals(#mock.sent, 1, "peer cooldown prevents a reply storm")
    end)

    F.test("sharing off means no probe is sent and no reply is scheduled", function()
        local mock, ns = withComms({ addons = allLoaded() })
        ns.Store.SetSetting("share", false)
        F.assertFalse(ns.Comms.SendHello())
        local probe = "GEX1|H|" .. tostring(ns.Util.now())
        F.assertFalse(ns.Comms.OnAddonMessage(ns.Comms.PREFIX, probe, "GUILD", "Alice"))
        mock:RunTimers()
        F.assertEquals(#mock.sent, 0)
    end)

    F.test("sending is blocked in combat and flushed afterwards", function()
        local mock, ns = withComms({ addons = allLoaded() })
        mock.combat = true
        F.assertFalse(ns.Comms.SendHello())
        F.assertEquals(#mock.sent, 0)

        mock.combat = false
        ns.Comms.FlushPending()
        F.assertEquals(#mock.sent, 1)
        F.assertContains(mock.sent[1].message, "GEX1|H|")
    end)

    F.test("a rapid burst is stopped by the send interval", function()
        local mock, ns = withComms({ addons = allLoaded() })
        local sent = 0
        for _ = 1, 25 do
            mock.clock = mock.clock + 0.1
            if ns.Comms.SendHello() then sent = sent + 1 end
        end
        F.assertTrue(sent <= 2, "the interval stops a burst, got " .. sent)
    end)

    F.test("the rolling budget stops sustained sending", function()
        local mock, ns = withComms({ addons = allLoaded() })
        local sent = 0
        local start = mock.clock
        for _ = 1, 15 do
            mock.clock = mock.clock + 5.1
            if ns.Comms.SendHello() then sent = sent + 1 end
        end
        local elapsed = mock.clock - start
        F.assertTrue(sent <= 14, "the rolling budget slows sustained sending, got " .. sent .. " in " .. elapsed .. "s")
        F.assertTrue(sent >= 8 and sent < 15, "normal spacing still sends, got " .. sent)
    end)

    F.test("state mapping covers ready, incomplete, stale, offline and unverified", function()
        local mock, ns = withComms({ addons = allLoaded(), members = {
            { name = "Ready", online = true },
            { name = "Partial", online = true },
            { name = "Away", online = false },
            { name = "Ghost", online = true },
        } })
        local now = ns.Util.now()
        ns.Store.SetMember("Ready", { score = 3, bits = "111", t = now })
        ns.Store.SetMember("Partial", { score = 2, bits = "110", t = now })
        ns.Store.SetMember("Away", { score = 3, bits = "111", t = now })
        ns.Store.SetMember("Old", { score = 3, bits = "111", t = now - 3600 })

        F.assertEquals(ns.Comms.MemberState(ns.Store.GetMember("Ready")), "ready")
        F.assertEquals(ns.Comms.MemberState(ns.Store.GetMember("Partial")), "incomplete")
        F.assertEquals(ns.Comms.MemberState(ns.Store.GetMember("Away")), "offline")
        F.assertEquals(ns.Comms.MemberState(ns.Store.GetMember("Old")), "stale")

        -- Not on the roster any more, but the client does know the roster.
        local leave = ns.Store.GetMember("Away")
        leave.name = "SomeoneElse"
        F.assertEquals(ns.Comms.MemberState(leave), "unverified")
    end)

    F.test("cluster of replies stays bounded for a big guild", function()
        local members = {}
        for index = 1, 120 do
            members[#members + 1] = { name = "Member" .. index, online = true }
        end
        local mock, ns = withComms({ addons = allLoaded(), members = members })
        local payload = ns.Comms.BuildState(ns.Detect.Snapshot())
        for index = 1, 120 do
            ns.Comms.OnAddonMessage(ns.Comms.PREFIX, payload, "GUILD", "Member" .. index)
        end
        F.assertEquals(ns.Util.count(ns.Store.GetMembers()), 120)
        F.assertEquals(#mock.sent, 0, "state messages never trigger replies")
    end)

    F.test("two clients see each other's readiness over the same guild channel", function()
        local members = { { name = "Tester", online = true }, { name = "Alice", online = true } }
        -- The mock client installs globals, so the two clients take turns rather than overlap.
        local mockA, a = withComms({ addons = allLoaded(), members = members })
        F.assertTrue(a.Comms.SendHello())
        local probe = mockA:LastSent()
        F.assertNotNil(probe, "the probe left A's client")
        F.assertContains(probe.message, "GEX1|H|")

        local mockB, b = withComms({ addons = {
            { "ProfessionMaster", "Profession Master", { version = "7.3.1" } },
            { "GuildTool", "GuildTool", { version = "1.15.9" } },
        }, members = members })
        F.assertTrue(b.Comms.OnAddonMessage(probe.prefix, probe.message, probe.channel, "Tester"))
        mockB:RunTimers()
        local reply = mockB:LastSent()
        -- B has Profession Master and GuildTool, so bit 2 (FDB Loot Rolls) is the missing one.
        F.assertContains(reply.message, "GEX1|S|101|2")

        F.assertTrue(a.Comms.OnAddonMessage(reply.prefix, reply.message, reply.channel, "Alice"))
        local record = a.Store.GetMember("Alice")
        F.assertNotNil(record)
        F.assertEquals(record.bits, "101")
        F.assertEquals(record.v[1], "7.3.1")
        F.assertEquals(record.v[2], nil, "B has no FDB Loot Rolls")
        F.assertEquals(record.v[3], "1.15.9")
        F.assertEquals(a.Comms.MemberState(record), "incomplete")
        F.assertEquals(a.Store.GetMember("Tester"), nil, "A never stores itself")
    end)

    F.test("a guildmate on an older addon build is understood, a newer protocol is not guessed", function()
        local _, ns = withComms({ addons = allLoaded() })
        local now = ns.Util.now()
        local older = table.concat({ "GEX1", "S", "101", "2", "7.3.1", "-", "1.15.9", tostring(now), "1.8.0" }, "|")
        F.assertTrue(ns.Comms.OnAddonMessage(ns.Comms.PREFIX, older, "GUILD", "Alice"))
        local record = ns.Store.GetMember("Alice")
        F.assertEquals(record.score, 2)
        F.assertEquals(record.bits, "101")

        F.assertFalse(ns.Comms.OnAddonMessage(ns.Comms.PREFIX, "GEX2|S|111|3|-|-|-|1|1.9.0", "GUILD", "Alice"))
        F.assertFalse(ns.Comms.OnAddonMessage(ns.Comms.PREFIX,
            "GEX1|S|111|3|-|-|-|1|1.9.0|extra", "GUILD", "Alice"))
    end)

    F.test("changing guild drops every record from the old guild", function()
        local mock, ns = withComms({ addons = allLoaded(), members = { { name = "Alice", online = true } } })
        local payload = ns.Comms.BuildState(ns.Detect.Snapshot())
        F.assertTrue(ns.Comms.OnAddonMessage(ns.Comms.PREFIX, payload, "GUILD", "Alice"))
        F.assertEquals(ns.Util.count(ns.Store.GetMembers()), 1)

        mock.guild.name = "Another Guild"
        mock:FireEvent("PLAYER_GUILD_UPDATE")
        F.assertEquals(ns.Util.count(ns.Store.GetMembers()), 0, "old guild data is gone")
        F.assertEquals(ns.Store.Stats().receives, 0, "counters are per guild as well")
    end)

    F.test("a member who left the roster is unverified, never reported as missing addons", function()
        local _, ns = withComms({ addons = allLoaded(), members = { { name = "Alice", online = true } } })
        local payload = ns.Comms.BuildState(ns.Detect.Snapshot())
        F.assertTrue(ns.Comms.OnAddonMessage(ns.Comms.PREFIX, payload, "GUILD", "Alice"))
        ns.Store.GetMember("Alice").name = "Alice"

        -- Alice leaves the guild: the roster no longer contains her, but her record is still fresh.
        _, ns = withComms({ addons = allLoaded(), members = { { name = "Tester", online = true } } })
        F.assertEquals(ns.Comms.RosterSize(), 1)
        ns.Store.SetMember("Alice", { score = 3, bits = "111", t = ns.Util.now() })
        F.assertEquals(ns.Comms.MemberState(ns.Store.GetMember("Alice")), "unverified")
    end)

    F.test("replies are counted for the waiting label and it clears itself", function()
        local mock, ns = withComms({ addons = allLoaded(), members = { { name = "Alice", online = true } } })
        ns.UI.Show("readiness")
        local tab = ns.Tabs.readiness
        F.assertNotNil(tab, "readiness tab exists")
        tab:BeginWaiting()
        F.assertTrue(tab.waiting:IsShown(), "the tab says it is waiting")
        F.assertContains(tab.waiting:GetText(), "Asking the guild")

        local payload = ns.Comms.BuildState(ns.Detect.Snapshot())
        ns.Comms.OnAddonMessage(ns.Comms.PREFIX, payload, "GUILD", "Alice")
        tab:Refresh()
        F.assertContains(tab.waiting:GetText(), "1 answered so far")

        mock.clock = mock.clock + 13
        mock:RunTimers()
        F.assertFalse(tab.waiting:IsShown(), "the label clears when the wait is over")
    end)
end)
