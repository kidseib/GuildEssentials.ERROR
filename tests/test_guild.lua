local F = require("framework")

--- The addon belongs to one guild. These tests cover the lock itself, the comms gate and
--- the rank rule, so a stray install in another guild can never collect or share readiness.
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

local HOME = { name = "Error Cult", realm = "Forever", rank = "Guild Master", rankIndex = 0, members = {} }

F.describe("Guild lock", function()
    F.test("an unlocked addon works in any guild", function()
        local _, ns = boot(HOME)
        F.assertNil(ns.Guild.Lock())
        F.assertTrue(ns.Guild.IsHome())
        F.assertEquals(ns.Guild.Describe(), "not locked")
    end)

    F.test("the guild master can claim the addon for the current guild", function()
        local mock, ns = boot(HOME)
        local ok, message = ns.Guild.Claim()
        F.assertTrue(ok, message)
        local lock = ns.Guild.Lock()
        F.assertNotNil(lock)
        F.assertEquals(lock.name, "Error Cult")
        F.assertEquals(lock.realm, "Forever")
        F.assertTrue(ns.Guild.IsHome())
        F.assertEquals(ns.Guild.Describe(), "Error Cult - Forever")
    end)

    F.test("an officer can claim it, a regular member cannot", function()
        local mock, ns = boot(HOME)
        mock.guild.rank, mock.guild.rankIndex = "Officer", 1
        F.assertTrue(ns.Guild.Claim())
        ns.Guild.Clear()

        mock.guild.rank, mock.guild.rankIndex = "Member", 4
        local ok, message = ns.Guild.Claim()
        F.assertFalse(ok)
        F.assertContains(message, "guild master or an officer")
        F.assertNil(ns.Guild.Lock())
    end)

    F.test("a player in another guild is not home", function()
        local mock, ns = boot(HOME)
        F.assertTrue(ns.Guild.Claim())
        mock.guild.name = "Some Other Guild"
        F.assertFalse(ns.Guild.IsHome())
    end)

    F.test("the same guild on another realm is not home", function()
        local mock, ns = boot(HOME)
        F.assertTrue(ns.Guild.Claim())
        mock.guild.realm = "Elsewhere"
        F.assertFalse(ns.Guild.IsHome())
    end)

    F.test("a player without a guild is not home when the addon is locked", function()
        local mock, ns = boot(HOME)
        F.assertTrue(ns.Guild.Claim())
        mock.guild = nil
        F.assertFalse(ns.Guild.IsHome())
    end)

    F.test("no readiness is sent outside the home guild", function()
        local mock, ns = boot(HOME)
        F.assertTrue(ns.Guild.Claim())
        mock.guild.name = "Some Other Guild"
        F.assertFalse(ns.Comms.SendHello())
        F.assertEquals(#mock.sent, 0)
    end)

    F.test("readiness from the guild channel is ignored outside the home guild", function()
        local mock, ns = boot(HOME)
        F.assertTrue(ns.Guild.Claim())
        mock.guild.name = "Some Other Guild"
        local payload = "GEX1|S|Alice|3|7.3.1|1.2.0|1.15.9|"
        F.assertFalse(ns.Comms.OnAddonMessage("GEX1", payload, "GUILD", "Alice"))
        F.assertNil(ns.Store.GetMembers()["alice"])
    end)

    F.test("unlocking restores normal operation", function()
        local mock, ns = boot(HOME)
        F.assertTrue(ns.Guild.Claim())
        mock.guild.name = "Some Other Guild"
        F.assertFalse(ns.Guild.IsHome())
        mock.guild.rank, mock.guild.rankIndex = "Guild Master", 0
        F.assertTrue(ns.Guild.Clear())
        F.assertNil(ns.Guild.Lock())
        F.assertTrue(ns.Guild.IsHome())
    end)

    F.test("a build configured for one guild is fixed to it", function()
        local mock, ns = boot(HOME)
        ns.Config.homeGuild = { name = "Error Cult", realm = "Forever" }
        F.assertTrue(ns.Guild.IsFixed())
        F.assertTrue(ns.Guild.IsHome())
        mock.guild.name = "Some Other Guild"
        F.assertFalse(ns.Guild.IsHome())

        mock.guild.rank, mock.guild.rankIndex = "Guild Master", 0
        local claimed, claimMessage = ns.Guild.Claim()
        F.assertFalse(claimed)
        F.assertContains(claimMessage, "cannot be re-locked")
        local cleared, clearMessage = ns.Guild.Clear()
        F.assertFalse(cleared)
        F.assertContains(clearMessage, "cannot be unlocked")
    end)

    F.test("a corrupt stored lock is discarded", function()
        local _, ns = boot(HOME)
        ns.Store.Settings().guildLock = { name = 42 }
        F.assertNil(ns.Guild.Lock())
        F.assertTrue(ns.Guild.IsHome())
    end)
end)
