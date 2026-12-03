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
        F.assertEquals(#ns.Registry.recommended, 24)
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
        F.assertEquals(allowed.debug, "Debug & Performance")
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

    F.test("categories describe what the addon actually does", function()
        local _, ns = F.NewAddon()
        local byCategory = {}
        for _, entry in ipairs(ns.Registry.ENTRIES) do
            byCategory[entry.category] = byCategory[entry.category] or {}
            table.insert(byCategory[entry.category], entry.key)
        end
        local debug = byCategory.debug or {}
        local seen = {}
        for _, key in ipairs(debug) do seen[key] = true end
        F.assertTrue(seen.buggrabber, "Bug Grabber is a debugging tool")
        F.assertTrue(seen.bugsack, "Bug Sack is a debugging tool")
        F.assertTrue(seen.habibiperf, "Habibi Perf measures performance")
        F.assertEquals(#debug, 3, "nothing else belongs in the debugging category")
        F.assertEquals(ns.Registry.Get("posty").category, "economy", "mail is an economy tool, not leadership")
        F.assertEquals(ns.Registry.Get("readyforever").category, "leadership")
        F.assertEquals(ns.Registry.Get("polestar").category, "exploration")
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
        F.assertEquals(#ns.Registry.Filter("", "all"), 27)
    end)

    F.test("every entry carries a dated verification block", function()
        local _, ns = F.NewAddon()
        for _, entry in ipairs(ns.Registry.ENTRIES) do
            F.assertNotNil(entry.verified, "verified block for " .. entry.key)
            F.assertMatches(entry.verified.date, "^%d%d%d%d%-%d%d%-%d%d$", "verified date for " .. entry.key)
            if entry.projectId then
                F.assertTrue(entry.projectId > 0, "project id for " .. entry.key)
            end
            if entry.verified.version then
                F.assertMatches(entry.verified.version, "^%d+", "version shape for " .. entry.key)
            end
        end
    end)

    F.test("every entry names an install folder that was checked against the published package", function()
        local _, ns = F.NewAddon()
        for _, entry in ipairs(ns.Registry.ENTRIES) do
            F.assertTrue(#(entry.folders or {}) > 0, "at least one folder for " .. entry.key)
            F.assertNil(entry.folderUnverified, "no guessed folder left in the catalog: " .. entry.key)
            F.assertTrue(entry.verified ~= nil, "verification block for " .. entry.key)
            F.assertTrue(entry.verified.date ~= nil, "check date for " .. entry.key)
            F.assertTrue(entry.verified.note ~= nil, "evidence note for " .. entry.key)
        end
    end)

    F.test("folders that only the published packages reveal are in the alias list", function()
        local _, ns = F.NewAddon()
        local function has(key, folder)
            for _, alias in ipairs(ns.Registry.Get(key).folders) do
                if alias == folder then return true end
            end
            return false
        end
        -- Each of these differs from what the project page suggests.
        F.assertTrue(has("posty", "Posty_Forever"), "Posty ships Posty_Forever")
        F.assertTrue(has("buggrabber", "!BugGrabber"), "BugGrabber ships !BugGrabber so it loads first")
        F.assertTrue(has("socialdiary", "social_diary"), "Social Diary ships social_diary")
        F.assertTrue(has("maxdps", "MaxDps"), "MaxDps ships MaxDps")
        F.assertTrue(has("dungeonjournal", "ForeverDungeonJournal"), "DungeonJournal ships ForeverDungeonJournal")
        F.assertTrue(has("spokenenglish", "Spoken_Places"), "Spoken content module")
        F.assertTrue(has("spokenenglish", "SpokenPlacesAudio"), "Spoken English audio pack")
        F.assertFalse(has("spokenenglish", "Spoken_English"), "there is no Spoken_English folder upstream")
    end)

    F.test("title patterns are anchored, so a short prefix cannot claim another addon", function()
        local _, ns = F.NewAddon()
        local seen = {}
        for _, entry in ipairs(ns.Registry.ENTRIES) do
            local pattern = entry.titlePattern
            if pattern then
                F.assertEquals(pattern:sub(1, 1), "^", "title pattern is anchored: " .. entry.key)
                F.assertNil(seen[pattern], "duplicate title pattern: " .. pattern)
                seen[pattern] = entry.key
            end
        end
    end)

    F.test("the removed officer addon cannot come back unnoticed", function()
        local _, ns = F.NewAddon()
        F.assertNil(ns.Registry.Get("guildbymorricette"))
        for _, entry in ipairs(ns.Registry.ENTRIES) do
            F.assertFalse(entry.slug == "guildbymorricette", "unverified project must stay out of the catalog")
        end
    end)
end)
