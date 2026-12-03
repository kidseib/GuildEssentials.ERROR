local F = require("framework")

F.describe("Util", function()
    F.test("trim removes surrounding whitespace", function()
        local _, ns = F.NewAddon()
        F.assertEquals(ns.Util.trim("  hello  "), "hello")
        F.assertEquals(ns.Util.trim(nil), "")
        F.assertEquals(ns.Util.trim(5), "")
    end)

    F.test("sanitize strips control characters and clamps length", function()
        local _, ns = F.NewAddon()
        F.assertEquals(ns.Util.sanitize("a\nb\tc", 10), "a b c")
        F.assertEquals(#ns.Util.sanitize(string.rep("x", 100), 20), 20)
        F.assertEquals(ns.Util.sanitize(nil, 10), "")
    end)

    F.test("Truncate shortens text without splitting a multibyte character", function()
        local _, ns = F.NewAddon()
        F.assertEquals(ns.Util.Truncate("Short", 26), "Short")
        F.assertEquals(ns.Util.Truncate(nil, 26), "")
        local long = "SNRN Rummage - Smart Consumables"
        local cut = ns.Util.Truncate(long, 26)
        F.assertEquals(#cut, 26)
        F.assertEquals(cut:sub(-3), "...")
        F.assertTrue(long:find(cut:sub(1, -4), 1, true) == 1, "prefix is preserved")
        -- 25 bytes of Cyrillic plus a tail: the cut must land on a character boundary.
        local cyrillic = string.rep("\208\176", 20)
        local trimmed = ns.Util.Truncate(cyrillic, 12)
        F.assertEquals(#trimmed, 11, "9 whole characters plus the ellipsis")
        F.assertEquals(trimmed:sub(-3), "...")
    end)

    F.test("split handles empty and repeated separators", function()
        local _, ns = F.NewAddon()
        local parts = ns.Util.split("a||b|", "|")
        F.assertEquals(#parts, 2)
        F.assertEquals(parts[1], "a")
        F.assertEquals(parts[2], "b")
        F.assertEquals(#ns.Util.split(nil, "|"), 0)
    end)

    F.test("compareVersions orders numeric parts", function()
        local _, ns = F.NewAddon()
        F.assertEquals(ns.Util.compareVersions("1.2.3", "1.2.4"), -1)
        F.assertEquals(ns.Util.compareVersions("1.10", "1.9"), 1)
        F.assertEquals(ns.Util.compareVersions("7.3.1", "7.3.1"), 0)
        F.assertEquals(ns.Util.compareVersions("v2", "2.0"), 0)
        F.assertEquals(ns.Util.compareVersions("abc", "def"), nil)
    end)

    F.test("humanTime buckets", function()
        local _, ns = F.NewAddon()
        F.assertEquals(ns.Util.humanTime(5), "just now")
        F.assertEquals(ns.Util.humanTime(120), "2 min ago")
        F.assertEquals(ns.Util.humanTime(7200), "2 h ago")
        F.assertEquals(ns.Util.humanTime(172800), "2 d ago")
    end)

    F.test("hash is stable and differs for different input", function()
        local _, ns = F.NewAddon()
        F.assertEquals(ns.Util.hash("abc"), ns.Util.hash("abc"))
        F.assertNotEquals(ns.Util.hash("abc"), ns.Util.hash("abd"))
    end)

    F.test("throttle enforces interval and rolling budget", function()
        local _, ns = F.NewAddon()
        local now = 0
        _G.GetTime = function() return now end
        local gate = ns.Util.newThrottle(5, 3, 60)

        F.assertTrue(gate(), "first send allowed")
        now = 2
        F.assertFalse(gate(), "second send inside the interval is blocked")
        now = 5
        F.assertTrue(gate(), "send after the interval")
        now = 10
        F.assertTrue(gate(), "third send inside the budget")
        now = 15
        F.assertFalse(gate(), "budget exhausted")
        now = 70
        F.assertTrue(gate(), "budget refills after the window")
    end)
end)
