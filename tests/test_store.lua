local F = require("framework")

F.describe("Store", function()
    F.test("empty saved variables produce valid defaults", function()
        local _, ns = F.NewAddon()
        local db = ns.Store.Get()
        F.assertEquals(db.schema, 1)
        F.assertEquals(db.settings.share, true)
        F.assertEquals(db.settings.minimap, true)
        F.assertEquals(db.settings.notify, false)
        F.assertEquals(db.settings.onboarded, false)
        F.assertEquals(ns.Util.count(db.members), 0)
    end)

    F.test("flags for a removed catalog entry are dropped on load", function()
        local _, ns = F.NewAddon()
        ns.Store.Init({
            settings = { ignored = { foreverdb = true, auctionator = true },
                         dismissed = { foreverdb = true, questie = true } },
        })
        F.assertFalse(ns.Store.IsIgnored("foreverdb"), "the removed entry is not ignored")
        F.assertEquals(ns.Store.Settings().ignored.foreverdb, nil, "and the key is gone, not false")
        F.assertTrue(ns.Store.IsIgnored("auctionator"), "a live entry keeps its flag")
        F.assertEquals(ns.Store.Settings().dismissed.foreverdb, nil)
        F.assertTrue(ns.Store.IsDismissed("questie"), "a live dismissal survives")
    end)

    F.test("a corrupted file is repaired field by field, keeping valid data", function()
        local _, ns = F.NewAddon()
        local raw = {
            schema = "old",
            settings = {
                share = false,
                minimap = "yes",
                minimapAngle = 9999,
                ignored = "nope",
                win = 5,
            },
            members = {
                good = { name = "Good", score = 2, bits = "110", t = 1767225600 },
                bad = "not a table",
                [5] = { name = "Numeric key" },
            },
            meta = "broken",
            stats = { sends = -5 },
        }
        local db = ns.Store.Init(raw)
        F.assertEquals(db.schema, 1)
        F.assertEquals(db.settings.share, false, "valid boolean kept")
        F.assertEquals(db.settings.minimap, true, "invalid boolean replaced")
        F.assertEquals(db.settings.minimapAngle, 360, "angle clamped")
        F.assertEquals(type(db.settings.ignored), "table")
        F.assertEquals(db.settings.win.point, "CENTER")
        F.assertEquals(ns.Util.count(db.members), 1, "only the shaped record survives")
        F.assertTrue(db.members.good ~= nil)
        F.assertEquals(db.meta.guildKey, "")
        F.assertEquals(db.stats.sends, 0, "negative counter reset")
    end)

    F.test("member records are refused without a name and clamped in length", function()
        local _, ns = F.NewAddon()
        F.assertFalse(ns.Store.SetMember("", { score = 1 }))
        F.assertFalse(ns.Store.SetMember(nil, { score = 1 }))
        local longName = string.rep("A", 120)
        F.assertTrue(ns.Store.SetMember(longName, { score = 3 }))
        local stored = ns.Store.GetMember(longName)
        F.assertEquals(#stored.name, 60)
    end)

    F.test("prune removes old records and enforces the cap", function()
        local _, ns = F.NewAddon()
        local now = 1767225600
        _G.time = function() return now end
        for index = 1, 20 do
            ns.Store.SetMember("Member" .. index, { score = 3, t = now - index * 10 })
        end
        ns.Store.SetMember("Ancient", { score = 3, t = now - 40 * 24 * 3600 })
        F.assertEquals(ns.Util.count(ns.Store.GetMembers()), 21)

        ns.Store.Prune(now, 21 * 24 * 3600)
        F.assertEquals(ns.Util.count(ns.Store.GetMembers()), 20, "ancient record pruned")

        ns.Store.Prune(now, 21 * 24 * 3600, 5)
        F.assertEquals(ns.Util.count(ns.Store.GetMembers()), 5, "cap enforced")
        F.assertTrue(ns.Store.GetMember("Member1") ~= nil, "newest records survive")
        F.assertNil(ns.Store.GetMember("Member20"), "oldest records dropped first")
    end)

    F.test("changing guild clears shared data once", function()
        local _, ns = F.NewAddon()
        ns.Store.SetMember("Alice", { score = 3 })
        F.assertEquals(ns.Store.SyncGuild("GuildA-Forever"), true)
        F.assertEquals(ns.Util.count(ns.Store.GetMembers()), 0)
        F.assertEquals(ns.Store.SyncGuild("GuildA-Forever"), false)
        ns.Store.SetMember("Bob", { score = 2 })
        F.assertEquals(ns.Store.SyncGuild("GuildB-Forever"), true)
        F.assertEquals(ns.Util.count(ns.Store.GetMembers()), 0)
    end)

    F.test("ignored and dismissed flags are independent", function()
        local _, ns = F.NewAddon()
        F.assertFalse(ns.Store.IsIgnored("auctionator"))
        ns.Store.SetIgnored("auctionator", true)
        F.assertTrue(ns.Store.IsIgnored("auctionator"))
        F.assertFalse(ns.Store.IsDismissed("auctionator"))
        ns.Store.SetDismissed("auctionator", true)
        F.assertTrue(ns.Store.IsDismissed("auctionator"))
        ns.Store.SetIgnored("auctionator", false)
        F.assertFalse(ns.Store.IsIgnored("auctionator"))
    end)

    F.test("reset settings keeps guild data, reset all does not", function()
        local _, ns = F.NewAddon()
        ns.Store.SetSetting("share", false)
        ns.Store.SetMember("Alice", { score = 3 })
        ns.Store.ResetSettings()
        F.assertEquals(ns.Store.GetSetting("share"), true)
        F.assertEquals(ns.Util.count(ns.Store.GetMembers()), 1)

        ns.Store.ResetAll()
        F.assertEquals(ns.Util.count(ns.Store.GetMembers()), 0)
        F.assertEquals(ns.Store.GetSetting("onboarded"), false)
    end)

    F.test("window position round-trips through the store", function()
        local _, ns = F.NewAddon()
        ns.Store.SetSetting("win", { point = "TOPLEFT", x = 120, y = -40 })
        local win = ns.Store.GetSetting("win")
        F.assertEquals(win.point, "TOPLEFT")
        F.assertEquals(win.x, 120)
        F.assertEquals(win.y, -40)
    end)
end)
