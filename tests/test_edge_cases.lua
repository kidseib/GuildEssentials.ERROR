local F = require("framework")

F.describe("Edge cases", function()
    F.test("no guild: readiness explains it instead of showing a fake list", function()
        local Mock = require("mock_wow")
        local mock = Mock.New()
        mock:Install()
        mock.guild = nil
        local ns = F.LoadAddon(mock, "GuildEssentialsERROR")
        GuildEssentialsERRORDB = nil
        mock:FireEvent("ADDON_LOADED", "GuildEssentialsERROR")
        mock:FireEvent("PLAYER_LOGIN")
        ns.UI.Show("readiness")
        F.assertEquals(ns.Tabs.readiness.list.count, 0)
        F.assertContains(ns.Tabs.readiness.list.empty:GetText(), "not in a guild")
    end)

    F.test("own messages are accepted even when the roster is not loaded yet", function()
        local mock, ns = F.NewAddon({ addons = {} })
        mock.guild.members = {}
        ns.Comms.ClearRoster()
        local payload = ns.Comms.BuildState(ns.Detect.Snapshot())
        F.assertTrue(ns.Comms.OnAddonMessage(ns.Comms.PREFIX, payload, "GUILD", "Tester"),
            "self is always trusted")
    end)

    F.test("a client API that cannot report loadable/reason is not a crash", function()
        local mock, ns = F.NewAddon({ addons = {} })
        local original = C_AddOns.GetAddOnInfo
        C_AddOns.GetAddOnInfo = function() return "SparseFolder" end
        mock:AddAddon("SparseFolder", "Sparse Addon")
        ns.Detect.Invalidate()
        ns.Detect.Scan()
        local ok = pcall(function() ns.Detect.Snapshot() end)
        C_AddOns.GetAddOnInfo = original
        F.assertTrue(ok, "detection survives a minimal GetAddOnInfo")
    end)

    F.test("member keys are case insensitive and guild realm suffixes are ignored", function()
        local _, ns = F.NewAddon({ addons = {} })
        ns.Store.SetMember("Alice", { score = 2 })
        F.assertNotNil(ns.Store.GetMember("alice"))
        F.assertNotNil(ns.Store.GetMember("Alice-Forever"))
        F.assertEquals(ns.Store.GetMember("ALICE").score, 2)
    end)

    F.test("window hide and show keeps state and costs no new frames", function()
        local mock, ns = F.NewAddon({ addons = {} })
        mock:FireEvent("PLAYER_LOGIN")
        ns.UI.Show("settings")
        local frames = #mock.frames
        for _ = 1, 10 do
            ns.UI.Toggle()
            ns.UI.Toggle()
        end
        F.assertEquals(#mock.frames, frames)
        F.assertTrue(ns.UI.IsShown())
        F.assertEquals(ns.UI.activeKey, "settings")
    end)

    F.test("an unknown tab key falls back to the overview", function()
        local mock, ns = F.NewAddon({ addons = {} })
        mock:FireEvent("PLAYER_LOGIN")
        ns.UI.Show("nonsense")
        F.assertEquals(ns.UI.activeKey, "overview")
    end)

    F.test("refresh while the window is closed does nothing and cannot error", function()
        local mock, ns = F.NewAddon({ addons = {} })
        mock:FireEvent("PLAYER_LOGIN")
        ns.UI.Hide()
        local ok = pcall(function() ns.UI.Refresh() end)
        F.assertTrue(ok)
        F.assertFalse(ns.UI.IsShown())
    end)

    F.test("replaying onboarding reopens the window and the card", function()
        local mock, ns = F.NewAddon({ addons = {} })
        mock:FireEvent("PLAYER_LOGIN")
        ns.Onboarding.Dismiss()
        ns.UI.Hide()
        ns.Onboarding.Replay()
        F.assertTrue(ns.UI.IsShown())
        F.assertTrue(ns.Tabs.overview.onboarding:IsShown())
    end)

    F.test("diagnostics never expose another player's data", function()
        local mock, ns = F.NewAddon({ addons = {} })
        mock:FireEvent("PLAYER_LOGIN")
        ns.Store.SetMember("Alice", { score = 3, bits = "111", t = ns.Util.now() })
        local text = ns.Tabs.settings:DiagnosticsText()
        F.assertTrue(text:find("Alice", 1, true) == nil, "diagnostics must not list guildmates")
        F.assertContains(text, "Participants cached: 1")
    end)

    F.test("saved variables stay small after heavy use", function()
        local mock, ns = F.NewAddon({ addons = {} })
        mock:FireEvent("PLAYER_LOGIN")
        local payload = ns.Comms.BuildState(ns.Detect.Snapshot())
        for index = 1, 450 do
            ns.Store.SetMember("Member" .. index, { score = 1, bits = "100", t = ns.Util.now() })
        end
        ns.Store.Prune()
        F.assertTrue(ns.Util.count(ns.Store.GetMembers()) <= 400, "member cache is capped")
        F.assertTrue(#payload < 80, "wire payload stays small")
    end)
end)
