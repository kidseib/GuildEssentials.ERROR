local F = require("framework")

-- Facts in the registry are cross-checked here so an accidental edit cannot silently
-- break the CurseForge relations or the dependency detection.
local EXPECTED_REQUIRED = {
    { key = "professionmaster", slug = "profession-master", id = 574050, folder = "ProfessionMaster" },
    { key = "fdblootrolls", slug = "fdb-loot-rolls", id = 1818063, folder = "FDBLootRolls" },
    { key = "guildtool", slug = "guildtool", id = 1791591, folder = "GuildTool" },
}

local EXPECTED_RECOMMENDED = {
    ["spoken-english"] = true,
    ["cheap-upgrades"] = true,
    ["layer"] = true,
    ["guild-roster-manager"] = true,
    ["auctionator"] = true,
    ["dungeonjournal"] = true,
    ["trade-board"] = true,
    ["posty-forever"] = true,
    ["bug-grabber"] = true,
    ["bugsack"] = true,
    ["ready-forever"] = true,
    ["dungeonmanager"] = true,
    ["guildbymorricette"] = true,
    ["openmap"] = true,
    ["polestar"] = true,
    ["goblin-pawn-stars"] = true,
    ["maxdps-rotation-helper"] = true,
    ["habibi-perf-fps-ping-lag-addon-performance-monitor"] = true,
    ["oneforall-forever"] = true,
    ["social-diary"] = true,
    ["snrn-rummage"] = true,
    ["questie"] = true,
    ["baganator"] = true,
    ["syndicator"] = true,
    ["deadly-boss-mods"] = true,
}

F.describe("Registry", function()
    F.test("exactly three required addons, in the published order", function()
        local _, ns = F.NewAddon()
        F.assertEquals(ns.Registry.REQUIRED_COUNT, 3)
        F.assertEquals(#ns.Registry.required, 3)
        for index, expected in ipairs(EXPECTED_REQUIRED) do
            local entry = ns.Registry.required[index]
            F.assertEquals(entry.key, expected.key, "required order")
            F.assertEquals(entry.slug, expected.slug, "slug for " .. expected.key)
            F.assertEquals(entry.projectId, expected.id, "project id for " .. expected.key)
            F.assertEquals(entry.folders[1], expected.folder, "folder for " .. expected.key)
            F.assertTrue(entry.required == true, "required flag for " .. expected.key)
        end
    end)

    F.test("the recommended catalog has no required entries", function()
        local _, ns = F.NewAddon()
        F.assertEquals(#ns.Registry.recommended, 25)
        local seen = {}
        for _, entry in ipairs(ns.Registry.recommended) do
            F.assertTrue(EXPECTED_RECOMMENDED[entry.slug] ~= nil, "unexpected recommendation " .. tostring(entry.slug))
            F.assertFalse(entry.required, "recommendation must not be required: " .. entry.slug)
            seen[entry.slug] = true
        end
        for slug in pairs(EXPECTED_RECOMMENDED) do
            F.assertTrue(seen[slug], "missing recommendation " .. slug)
        end
    end)

    F.test("removed database addon cannot be recommended; catalog uses direct project links", function()
        local _, ns = F.NewAddon()
        F.assertNil(ns.Registry.Get("foreverdb"))
        for _, entry in ipairs(ns.Registry.ENTRIES) do
            F.assertEquals(entry.linkUrl, entry.url, "direct project link for " .. entry.key)
        end
    end)

    F.test("no two entries claim the same job", function()
        local _, ns = F.NewAddon()
        local seen = {}
        for _, entry in ipairs(ns.Registry.ENTRIES) do
            F.assertTrue(type(entry.job) == "string" and #entry.job > 0, "job for " .. entry.key)
            F.assertTrue(seen[entry.job] == nil,
                "duplicate job '" .. entry.job .. "' on " .. entry.key .. " and " .. tostring(seen[entry.job]))
            seen[entry.job] = entry.key
        end
    end)

    F.test("every entry carries usable copy and a CurseForge link", function()
        local _, ns = F.NewAddon()
        for _, entry in ipairs(ns.Registry.ENTRIES) do
            F.assertContains(entry.url, "https://www.curseforge.com/wow/addons/" .. entry.slug)
            F.assertTrue(#entry.tagline > 10, "tagline for " .. entry.key)
            F.assertTrue(#entry.summary > 20, "summary for " .. entry.key)
            F.assertTrue(#entry.why > 20, "why for " .. entry.key)
            F.assertTrue(#(entry.benefits or {}) >= 3, "benefits for " .. entry.key)
            F.assertTrue(#entry.install > 20, "install text for " .. entry.key)
            F.assertTrue(ns.Registry.categoryLabels[entry.category] ~= nil, "category for " .. entry.key)
            F.assertTrue(#entry.folders >= 1, "folder alias for " .. entry.key)
        end
    end)

    F.test("categories cover the catalogue and stay in the documented set", function()
        local _, ns = F.NewAddon()
        local allowed = {}
        for _, category in ipairs(ns.Registry.CATEGORIES) do allowed[category.key] = category.label end
        F.assertEquals(allowed.leadership, "Guild Leadership")
        F.assertEquals(allowed.immersion, "Immersion")
        F.assertEquals(allowed.gear, "Gear")
        F.assertEquals(allowed.economy, "Economy")
        F.assertEquals(allowed.exploration, "Exploration")
        F.assertEquals(allowed.dungeons, "Dungeons")
        F.assertEquals(allowed.all, "All")

        local used = {}
        for _, entry in ipairs(ns.Registry.ENTRIES) do used[entry.category] = true end
        for key in pairs(used) do F.assertTrue(allowed[key] ~= nil, "category not declared: " .. key) end
    end)

    F.test("overlap is documented where two addons do the same job", function()
        local _, ns = F.NewAddon()
        F.assertNotNil(ns.Registry.Get("guildroster").overlap)
        F.assertNotNil(ns.Registry.Get("dungeonjournal").overlap)
        F.assertNotNil(ns.Registry.Get("auctionator").overlap)
    end)

    F.test("search matches name, category and copy without case sensitivity", function()
        local _, ns = F.NewAddon()
        local auctionator = ns.Registry.Get("auctionator")
        F.assertTrue(ns.Registry.Matches(auctionator, "AUCTION"))
        F.assertTrue(ns.Registry.Matches(auctionator, "economy"))
        F.assertTrue(ns.Registry.Matches(auctionator, ""))
        F.assertFalse(ns.Registry.Matches(auctionator, "dungeon quest"))
    end)

    F.test("category filter returns only that category", function()
        local _, ns = F.NewAddon()
        local result = ns.Registry.Filter("", "dungeons")
        F.assertEquals(#result, 3)
        local slugs = {}
        for _, entry in ipairs(result) do slugs[entry.slug] = true end
        F.assertTrue(slugs["dungeonjournal"])
        F.assertTrue(slugs["dungeonmanager"])
        F.assertTrue(slugs["deadly-boss-mods"])
        F.assertEquals(#ns.Registry.Filter("", "all"), 28)
    end)

    F.test("verified metadata is present for every addon with a project id", function()
        local _, ns = F.NewAddon()
        for _, entry in ipairs(ns.Registry.ENTRIES) do
            if entry.verifiedPending then
                F.assertNil(entry.projectId, "a pending entry must not claim a project id: " .. entry.key)
                F.assertNil(entry.verified, "a pending entry must not claim verification: " .. entry.key)
            else
                F.assertNotNil(entry.verified, "verified block for " .. entry.key)
                F.assertMatches(entry.verified.date, "^%d%d%d%d%-%d%d%-%d%d$", "verified date for " .. entry.key)
                if entry.projectId then
                    F.assertTrue(entry.projectId > 0, "project id for " .. entry.key)
                    F.assertNotNil(entry.verified.version, "verified version for " .. entry.key)
                end
            end
        end
    end)
end)
