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

    F.test("detection works on a client that only has the pre-10.0 global addon API", function()
        local mock, ns = F.NewAddon({ addons = {
            { "ProfessionMaster", "Profession Master", { version = "7.3.1" } },
            { "FDBLootRolls", "FDB Loot Rolls", { version = "1.2.0" } },
            { "GuildTool", "GuildTool", { version = "1.15.9" } },
        } })
        -- Same information, older signature: name, title, notes, enabled, loadable, reason.
        _G.C_AddOns = nil
        local addons = mock.addons
        _G.GetNumAddOns = function() return #addons end
        _G.GetAddOnName = function(position) return addons[position] and addons[position].folder end
        _G.GetAddOnInfo = function(folder)
            for _, addon in ipairs(addons) do
                if addon.folder:lower() == tostring(folder):lower() then
                    return addon.folder, addon.title, "", true, addon.loadable, addon.reason
                end
            end
            return nil
        end
        _G.IsAddOnLoaded = function(folder)
            for _, addon in ipairs(addons) do
                if addon.folder:lower() == tostring(folder):lower() then return addon.loaded, addon.loadable end
            end
            return false
        end
        _G.GetAddOnMetadata = function(folder, field)
            for _, addon in ipairs(addons) do
                if addon.folder:lower() == tostring(folder):lower() and field == "Version" then
                    return addon.version
                end
            end
        end

        ns.Detect.Invalidate()
        local data = ns.Detect.Snapshot()
        F.assertEquals(data.score, 3, "all three essentials still resolve")
        F.assertEquals(data.required[1].version, "7.3.1")
    end)

    F.test("a disabled addon on the legacy API reports disabled, not missing", function()
        local mock, ns = F.NewAddon({ addons = {
            { "GuildTool", "GuildTool", { loaded = false, loadable = false, reason = "DISABLED" } },
        } })
        _G.C_AddOns = nil
        local addons = mock.addons
        _G.GetNumAddOns = function() return #addons end
        _G.GetAddOnName = function(position) return addons[position].folder end
        _G.GetAddOnInfo = function(folder)
            for _, addon in ipairs(addons) do
                if addon.folder == folder then
                    return addon.folder, addon.title, "", false, false, "DISABLED"
                end
            end
        end
        _G.IsAddOnLoaded = function() return false, false end

        ns.Detect.Invalidate()
        F.assertEquals(ns.Detect.Get("guildtool").status, "disabled")
    end)

    F.test("the guild roster also works through the legacy global API", function()
        local mock, ns = F.NewAddon({})
        mock.guild.members = { { name = "Alice", online = true }, { name = "Bob", online = false } }
        _G.C_GuildInfo = nil
        _G.GuildRoster = function() end
        ns.Comms.RefreshRoster()
        F.assertEquals(ns.Comms.RosterSize(), 2)
        F.assertEquals(ns.Comms.RosterState("alice"), "online")
    end)

    F.test("a version with a different shape is never called outdated", function()
        local mock, ns = F.NewAddon({ addons = {
            { "Synthetic", "Synthetic Addon", { version = "358" } },
        } })
        local entry = { key = "synthetic", name = "Synthetic", folders = { "Synthetic" },
            verified = { version = "1.7.1" } }
        local resolved = ns.Detect.Resolve(entry)
        F.assertEquals(resolved.version, "358")
        F.assertNil(resolved.outdated, "a build number is not compared against a three part snapshot")
        F.assertNil(ns.Util.compareSameShape("358", "1.7.1"))
        F.assertEquals(ns.Util.compareSameShape("1.6.0", "1.7.1"), -1)
        F.assertEquals(ns.Util.compareSameShape("2.0.0", "1.7.1"), 1)
    end)

    F.test("an addon that loads after login is detected without a manual rescan", function()
        local mock, ns = F.NewAddon({ addons = {
            { "GuildTool", "GuildTool", { loaded = false, loadable = true } },
        } })
        F.assertEquals(ns.Detect.Get("guildtool").status, "enabled")

        for _, addon in ipairs(mock.addons) do addon.loaded = true end
        mock:FireEvent("ADDON_LOADED", "SomeOtherAddon")
        mock:RunTimers()

        F.assertEquals(ns.Detect.Get("guildtool").status, "loaded",
            "the debounced refresh rescans instead of reusing the old load state")
    end)

    F.test("a burst of roster updates refreshes the window once", function()
        local mock, ns = F.NewAddon({})
        mock.guild.members = { { name = "Alice", online = true } }
        local refreshes = 0
        local original = ns.UI.Refresh
        ns.UI.Refresh = function(...)
            refreshes = refreshes + 1
            return original(...)
        end
        for _ = 1, 5 do mock:FireEvent("GUILD_ROSTER_UPDATE") end
        F.assertEquals(refreshes, 0, "nothing is rebuilt before the burst settles")
        mock:RunTimers()
        F.assertEquals(refreshes, 1, "one refresh for the whole burst")
        ns.UI.Refresh = original
    end)

    F.test("resetting the position keeps the size the player chose", function()
        local mock, ns = F.NewAddon({})
        ns.UI.Show("overview")
        ns.UI.frame:SetSize(900, 640)
        ns.UI.ResetPosition()
        local win = ns.Store.GetSetting("win")
        F.assertEquals(win.point, "CENTER")
        F.assertEquals(win.w, 900)
        F.assertEquals(win.h, 640)
    end)

    F.test("a 500-member guild stays inside every bound", function()
        local members = {}
        for index = 1, 500 do members[#members + 1] = { name = "Member" .. index, online = index % 2 == 0 } end
        local mock, ns = F.NewAddon({ addons = {} })
        mock.guild.members = members
        ns.Comms.ClearRoster()
        ns.Comms.RefreshRoster()
        F.assertTrue(ns.Comms.RosterSize() <= 500, "the roster scan is capped")

        local payload = ns.Comms.BuildState(ns.Detect.Snapshot())
        for index = 1, 500 do
            ns.Comms.OnAddonMessage(ns.Comms.PREFIX, payload, "GUILD", "Member" .. index)
        end
        local stored = ns.Util.count(ns.Store.GetMembers())
        F.assertTrue(stored <= 400, "the store is capped at 400 records, got " .. stored)
        F.assertTrue(stored >= 300, "real members are still stored, got " .. stored)
    end)

    F.test("a flood of repeated messages stores nothing new and answers nothing", function()
        local mock, ns = F.NewAddon({ addons = {} })
        mock.guild.members = { { name = "Alice", online = true } }
        ns.Comms.ClearRoster()
        ns.Comms.RefreshRoster()
        local payload = ns.Comms.BuildState(ns.Detect.Snapshot())
        for _ = 1, 200 do
            ns.Comms.OnAddonMessage(ns.Comms.PREFIX, payload, "GUILD", "Alice")
        end
        F.assertEquals(ns.Store.Stats().receives, 1, "one record per peer per window")
        F.assertEquals(#mock.sent, 0, "state messages never trigger replies")
    end)

    F.test("two hundred refreshes do not grow the frame tree", function()
        local mock, ns = F.NewAddon({ addons = {} })
        ns.UI.Show("overview")
        local before = #mock.frames
        for _ = 1, 200 do ns.UI.Refresh() end
        F.assertEquals(#mock.frames, before, "no frame growth across 200 refreshes")
    end)
end)
