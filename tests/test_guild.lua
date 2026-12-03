local F = require("framework")

--- The addon works in any guild. Each copy serves the guild its player is in, and an optional
--- pin can tie one copy to one guild. These tests cover the scoping rules and the comms gate.
local function copy(source)
    local out = {}
    for key, value in pairs(source) do out[key] = value end
    return out
end

local function boot(guild)
    local mock, ns = F.NewAddon({ addons = {} })
    if guild then mock.guild = copy(guild) end
    return mock, ns
end

local HOME = { name = "Error Cult", realm = "Forever", rank = "Member", rankIndex = 4, members = {} }

F.describe("Guild scoping", function()
    F.test("an unpinned addon works in any guild", function()
        local mock, ns = boot(HOME)
        F.assertNil(ns.Guild.Lock())
        F.assertTrue(ns.Guild.IsHome())
        F.assertEquals(ns.Guild.Describe(), "any guild")
        mock.guild.name = "Another Guild"
        F.assertTrue(ns.Guild.IsHome())
    end)

    F.test("two guilds never share data because the channel and cache are guild scoped", function()
        local mock, ns = boot(HOME)
        ns.Comms.RefreshRoster()
        local payload = "GEX1|S|Alice|3|7.3.1|1.2.0|1.15.9|"
        F.assertTrue(ns.Comms.OnAddonMessage("GEX1", payload, "GUILD", "Alice") ~= nil)
        mock.guild.name = "Another Guild"
        mock:FireEvent("PLAYER_GUILD_UPDATE", "player")
        F.assertNil(ns.Store.GetMembers()["alice"])
    end)

    F.test("any member may pin their own copy to the current guild", function()
        local _, ns = boot(HOME)
        local ok, message = ns.Guild.Pin()
        F.assertTrue(ok, message)
        F.assertEquals(ns.Guild.Lock().name, "Error Cult")
        F.assertTrue(ns.Guild.IsHome())
        F.assertEquals(ns.Guild.Describe(), "Error Cult - Forever")
    end)

    F.test("a pinned copy does not serve another guild", function()
        local mock, ns = boot(HOME)
        F.assertTrue(ns.Guild.Pin())
        mock.guild.name = "Some Other Guild"
        F.assertFalse(ns.Guild.IsHome())
    end)

    F.test("the same guild on another realm does not match a pinned copy", function()
        local mock, ns = boot(HOME)
        F.assertTrue(ns.Guild.Pin())
        mock.guild.realm = "Elsewhere"
        F.assertFalse(ns.Guild.IsHome())
    end)

    F.test("no guild means no home when pinned", function()
        local mock, ns = boot(HOME)
        F.assertTrue(ns.Guild.Pin())
        mock.guild = nil
        F.assertFalse(ns.Guild.IsHome())
    end)

    F.test("no readiness is sent outside a pinned guild", function()
        local mock, ns = boot(HOME)
        F.assertTrue(ns.Guild.Pin())
        mock.guild.name = "Some Other Guild"
        F.assertFalse(ns.Comms.SendHello())
        F.assertEquals(#mock.sent, 0)
    end)

    F.test("readiness from the guild channel is ignored outside a pinned guild", function()
        local mock, ns = boot(HOME)
        F.assertTrue(ns.Guild.Pin())
        mock.guild.name = "Some Other Guild"
        local payload = "GEX1|S|Alice|3|7.3.1|1.2.0|1.15.9|"
        F.assertFalse(ns.Comms.OnAddonMessage("GEX1", payload, "GUILD", "Alice"))
        F.assertNil(ns.Store.GetMembers()["alice"])
    end)

    F.test("unpinning lets the copy follow the current guild again", function()
        local mock, ns = boot(HOME)
        F.assertTrue(ns.Guild.Pin())
        mock.guild.name = "Some Other Guild"
        F.assertFalse(ns.Guild.IsHome())
        F.assertTrue(ns.Guild.Unpin())
        F.assertNil(ns.Guild.Lock())
        F.assertTrue(ns.Guild.IsHome())
    end)

    F.test("a build pinned for one guild is fixed to it", function()
        local mock, ns = boot(HOME)
        ns.Config.homeGuild = { name = "Error Cult", realm = "Forever" }
        F.assertTrue(ns.Guild.IsFixed())
        F.assertTrue(ns.Guild.IsHome())
        mock.guild.name = "Some Other Guild"
        F.assertFalse(ns.Guild.IsHome())

        local pinned, pinMessage = ns.Guild.Pin()
        F.assertFalse(pinned)
        F.assertContains(pinMessage, "cannot be changed")
        local unpinned, unpinMessage = ns.Guild.Unpin()
        F.assertFalse(unpinned)
        F.assertContains(unpinMessage, "cannot be changed")
    end)

    F.test("a corrupt stored pin is discarded", function()
        local _, ns = boot(HOME)
        ns.Store.Settings().guildLock = { name = 42 }
        F.assertNil(ns.Guild.Lock())
        F.assertTrue(ns.Guild.IsHome())
    end)
end)
