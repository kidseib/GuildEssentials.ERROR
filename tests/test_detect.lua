local F = require("framework")

local REQUIRED_FOLDERS = {
    { folder = "ProfessionMaster", title = "Profession Master", version = "7.3.1" },
    { folder = "FDBLootRolls", title = "FDB Loot Rolls", version = "1.2.0" },
    { folder = "GuildTool", title = "GuildTool", version = "1.15.9" },
}

local function addonsFor(mask)
    local addons = {}
    for index, addon in ipairs(REQUIRED_FOLDERS) do
        local bit = 2 ^ (index - 1)
        if math.floor(mask / bit) % 2 == 1 then
            addons[#addons + 1] = { addon.folder, addon.title, { version = addon.version } }
        end
    end
    return addons
end

local function resolvedByKey(ns)
    local map = {}
    local data = ns.Detect.Snapshot()
    for _, resolved in ipairs(data.required) do map[resolved.key] = resolved end
    return map, data
end

F.describe("Detect", function()
    F.test("all eight presence combinations give the right score and bits", function()
        for mask = 0, 7 do
            local _, ns = F.NewAddon({ addons = addonsFor(mask) })
            local map, data = resolvedByKey(ns)
            local expectedScore = 0
            local expectedBits = ""
            for index = 1, 3 do
                local bit = math.floor(mask / (2 ^ (index - 1))) % 2
                expectedBits = expectedBits .. (bit == 1 and "1" or "0")
                if bit == 1 then expectedScore = expectedScore + 1 end
            end
            F.assertEquals(data.score, expectedScore, "score for mask " .. mask)
            F.assertEquals(data.bits, expectedBits, "bits for mask " .. mask)
            F.assertEquals(data.total, 3)
            F.assertEquals(ns.Util.count(map), 3)

            if mask == 0 then
                F.assertEquals(map.professionmaster.status, "missing")
                F.assertFalse(map.professionmaster.installed)
            end
            if mask == 7 then
                F.assertEquals(map.guildtool.status, "loaded")
                F.assertEquals(map.guildtool.version, "1.15.9")
                F.assertTrue(map.guildtool.ready)
            end
        end
    end)

    F.test("disabled and incompatible addons count as installed but not ready", function()
        local _, ns = F.NewAddon({ addons = {
            { "ProfessionMaster", "Profession Master", { loaded = false, loadable = false, reason = "DISABLED" } },
            { "FDBLootRolls", "FDB Loot Rolls", { loaded = false, loadable = false, reason = "INTERFACE_VERSION" } },
            { "GuildTool", "GuildTool", { loaded = false, loadable = false, reason = "DEP_MISSING" } },
        } })
        local map, data = resolvedByKey(ns)
        F.assertEquals(map.professionmaster.status, "disabled")
        F.assertEquals(map.fdblootrolls.status, "incompatible")
        F.assertEquals(map.guildtool.status, "incompatible")
        F.assertEquals(data.bits, "222")
        F.assertEquals(data.score, 0)
        F.assertEquals(data.installedRequired, 3)
        F.assertEquals(data.broken, 3)
    end)

    F.test("enabled but not loaded is reported separately from loaded", function()
        local _, ns = F.NewAddon({ addons = {
            { "ProfessionMaster", "Profession Master", { loaded = false, loadable = true } },
        } })
        local map, data = resolvedByKey(ns)
        F.assertEquals(map.professionmaster.status, "enabled")
        F.assertEquals(data.bits, "200")
        F.assertFalse(map.professionmaster.ready)
        F.assertTrue(map.professionmaster.installed)
    end)

    F.test("unknown client reason is reported as unknown, not as missing", function()
        local _, ns = F.NewAddon({ addons = {
            { "GuildTool", "GuildTool", { loaded = false, loadable = false, reason = "SOMETHING_NEW" } },
        } })
        local map = resolvedByKey(ns)
        F.assertEquals(map.guildtool.status, "unknown")
        F.assertTrue(map.guildtool.installed)
    end)

    F.test("title fallback finds addons whose folder differs from the project", function()
        local _, ns = F.NewAddon({ addons = {
            { "GRM_SomeFolder", "Guild Roster Manager", { version = "1.99531" } },
            { "JournalFolder", "DungeonJournal", { version = "3.0.1" } },
        } })
        local guildRoster = ns.Detect.Get("guildroster")
        local journal = ns.Detect.Get("dungeonjournal")
        F.assertEquals(guildRoster.status, "loaded")
        F.assertEquals(guildRoster.matchedBy, "title")
        F.assertEquals(guildRoster.version, "1.99531")
        F.assertEquals(journal.status, "loaded")
        F.assertEquals(journal.matchedBy, "title")
    end)

    F.test("folders that differ only in punctuation or spacing are still matched", function()
        local mock, ns = F.NewAddon()
        mock:AddAddon("SNRN_Rummage", "SNRN Rummage - Smart Consumables")
        mock:AddAddon("Posty", "Posty Forever")
        ns.Detect.Scan()
        F.assertEquals(ns.Detect.Get("snrnrummage").status, "loaded")
        F.assertEquals(ns.Detect.Get("snrnrummage").detectedFolder, "SNRN_Rummage")
        F.assertEquals(ns.Detect.Get("posty").status, "loaded")
        F.assertEquals(ns.Detect.Get("posty").detectedFolder, "Posty")
    end)

    F.test("an addon is matched by title when its folder name is unexpected", function()
        local mock, ns = F.NewAddon()
        mock:AddAddon("SomeRandomFolder", "Posty Forever")
        ns.Detect.Scan()
        local resolved = ns.Detect.Get("posty")
        F.assertEquals(resolved.status, "loaded")
        F.assertEquals(resolved.matchedBy, "title")
    end)

    F.test("a partial or unrelated SNRN addon is not mistaken for Rummage", function()
        local mock, ns = F.NewAddon()
        mock:AddAddon("SnrnMadness", "Something Else")
        ns.Detect.Scan()
        F.assertEquals(ns.Detect.Get("snrnrummage").status, "missing")

        -- The author publishes an "SNRN" family, so the bare word must not be enough.
        local otherMock, other = F.NewAddon()
        otherMock:AddAddon("Mystery", "Snrn")
        other.Detect.Scan()
        F.assertEquals(other.Detect.Get("snrnrummage").status, "missing")
        F.assertEquals(other.Detect.Get("snrnrummage").matchedBy, nil)
    end)

    F.test("client colour markup is stripped before titles are compared", function()
        local _, ns = F.NewAddon()
        F.assertEquals(ns.Detect.StripEscapes("|cff33ccffSNRN|r Rummage"), "SNRN Rummage")
        F.assertEquals(ns.Detect.StripEscapes("|TInterface\\Icons\\x:0|t Name"), " Name")
        F.assertEquals(ns.Detect.StripEscapes("a||b"), "a|b")
        F.assertEquals(ns.Detect.StripEscapes("|Hitem:1|h[Thing]|h"), "[Thing]")
    end)

    F.test("SNRN Rummage is found in its real folder with its real TOC title", function()
        local mock, ns = F.NewAddon()
        mock:AddAddon("Rummage", "|cff33ccffSNRN|r Rummage", { version = "0.5.0" })
        ns.Detect.Scan()
        local resolved = ns.Detect.Get("snrnrummage")
        F.assertEquals(resolved.status, "loaded")
        F.assertEquals(resolved.matchedBy, "folder")
        F.assertEquals(resolved.detectedFolder, "Rummage")
        F.assertEquals(resolved.version, "0.5.0")
        F.assertEquals(resolved.detectedTitle, "|cff33ccffSNRN|r Rummage")
        F.assertFalse(resolved.outdated, "0.5.0 is the verified snapshot, not outdated")
    end)

    F.test("SNRN Rummage reports disabled and enabled-not-loaded truthfully", function()
        local disabledMock, disabled = F.NewAddon()
        disabledMock:AddAddon("Rummage", "|cff33ccffSNRN|r Rummage", { loaded = false, loadable = false, reason = "DISABLED" })
        disabled.Detect.Scan()
        F.assertEquals(disabled.Detect.Get("snrnrummage").status, "disabled")

        local pendingMock, pending = F.NewAddon()
        pendingMock:AddAddon("Rummage", "|cff33ccffSNRN|r Rummage", { loaded = false, loadable = true })
        pending.Detect.Scan()
        F.assertEquals(pending.Detect.Get("snrnrummage").status, "enabled")
    end)

    F.test("a colour-coded title matches even when the folder is unexpected", function()
        local mock, ns = F.NewAddon()
        mock:AddAddon("Rummage_dev", "|cff33ccffSNRN|r Rummage")
        ns.Detect.Scan()
        local resolved = ns.Detect.Get("snrnrummage")
        F.assertEquals(resolved.status, "loaded")
        F.assertEquals(resolved.matchedBy, "title")
    end)

    F.test("a similarly named addon is not mistaken for SNRN Rummage", function()
        local mock, ns = F.NewAddon()
        mock:AddAddon("RummageBank", "Rummage Bank")
        ns.Detect.Scan()
        F.assertEquals(ns.Detect.Get("snrnrummage").status, "missing")
    end)

    F.test("folder aliases win and the documented folders are found", function()
        local _, ns = F.NewAddon({ addons = {
            { "Guild_Roster_Manager", "Guild Roster Manager" },
            { "ForeverDungeonJournal", "DungeonJournal" },
            { "LayerSwap", "Layer-Swap" },
            { "Spoken_Quests", "Spoken: English" },
        } })
        F.assertEquals(ns.Detect.Get("guildroster").matchedBy, "folder")
        F.assertEquals(ns.Detect.Get("dungeonjournal").matchedBy, "folder")
        F.assertEquals(ns.Detect.Get("layerswap").matchedBy, "folder")
        F.assertEquals(ns.Detect.Get("spokenenglish").matchedBy, "folder")
        F.assertEquals(ns.Detect.Get("layerswap").status, "loaded")
    end)

    F.test("the core Spoken addon does not satisfy the Spoken: English recommendation", function()
        local _, ns = F.NewAddon({ addons = {
            { "Spoken", "Spoken" },
        } })
        F.assertEquals(ns.Detect.Get("spokenenglish").status, "missing")
    end)

    F.test("an empty client addon list is handled without errors", function()
        local _, ns = F.NewAddon({ addons = {} })
        local data = ns.Detect.Snapshot()
        F.assertEquals(data.score, 0)
        F.assertEquals(data.bits, "000")
        F.assertEquals(#data.recommended, 24)
    end)

    F.test("an addon older than the version this build knows is reported as outdated", function()
        local _, ns = F.NewAddon({ addons = { { "ProfessionMaster", "Profession Master", { version = "6.0.0" } } } })
        local resolved = ns.Detect.Get("professionmaster")
        F.assertTrue(resolved.outdated, "older version flagged")
        F.assertEquals(resolved.knownVersion, "7.3.1")
        F.assertEquals(resolved.version, "6.0.0")
    end)

    F.test("a newer or equal version is not reported as outdated", function()
        local _, ns = F.NewAddon({ addons = { { "ProfessionMaster", "Profession Master", { version = "7.3.1" } } } })
        F.assertNil(ns.Detect.Get("professionmaster").outdated)
    end)

    F.test("snapshot is invalidated when addons change", function()
        local mock, ns = F.NewAddon({ addons = {} })
        F.assertEquals(ns.Detect.Snapshot().score, 0)
        mock:AddAddon("ProfessionMaster", "Profession Master")
        -- Without invalidation the cached snapshot is returned on purpose.
        F.assertEquals(ns.Detect.Snapshot().score, 0)
        ns.Detect.Invalidate()
        ns.Detect.Scan()
        F.assertEquals(ns.Detect.Snapshot().score, 1)
    end)

    F.test("version metadata is sanitized and clamped", function()
        local _, ns = F.NewAddon({ addons = {
            { "GuildTool", "GuildTool", { version = "1.15.9-beta build" } },
        } })
        local resolved = ns.Detect.Get("guildtool")
        F.assertEquals(#resolved.version <= 24, true)
        F.assertTrue(resolved.version:find("1.15.9") ~= nil)
    end)

    F.test("describe returns label and version for tooltips", function()
        local _, ns = F.NewAddon({ addons = addonsFor(7) })
        local resolved = ns.Detect.Get("fdblootrolls")
        F.assertContains(ns.Detect.Describe(resolved), "FDB Loot Rolls")
        F.assertContains(ns.Detect.Describe(resolved), "1.2.0")
    end)

    F.test("the published TOC title of every checked addon resolves to its own entry", function()
        -- Titles read from the published CurseForge packages on 2026-12-03.
        local titles = {
            guildroster = "Guild Roster Manager",
            cheapupgrades = "Cheap Upgrades",
            layerswap = "LayerSwap",
            auctionator = "Auctionator",
            tradeboard = "|cffDA8CFFTrade Board |c999999FFMoP",
            posty = "Posty (Forever)",
            buggrabber = "BugGrabber",
            bugsack = "BugSack",
            readyforever = "Ready Forever",
            dungeonmanager = "|cffe3b55bDungeonManager|r",
            openmap = "|cffe6b85cOpen|rMap",
            goblinpawnstars = "Goblin Pawn Stars",
            maxdps = "MaxDps",
            habibiperf = "Habibi Perf",
            snrnrummage = "|cff33ccffSNRN|r Rummage",
            questie = "Questie|cFF00FF00 v12.18.0|r",
            baganator = "Baganator",
            syndicator = "Syndicator",
            dungeonjournal = "DungeonJournal",
            professionmaster = "|cffDA8CFFProfession Master |c999999FFCataclysm",
            fdblootrolls = "FDB Loot Rolls",
            guildtool = "|cff7fd4c1GuildTool|r",
        }
        for key, title in pairs(titles) do
            local mock, ns = F.NewAddon()
            mock:AddAddon("zzUnrelatedFolder", title)
            ns.Detect.Scan()
            F.assertEquals(ns.Detect.Get(key).status, "loaded", "title resolves " .. key)
        end
    end)

    F.test("similarly named addons are not mistaken for each other", function()
        local decoys = {
            { "TradeSkillMaster", "TradeSkillMaster", "tradeboard" },
            { "AuctionatorLite", "Auctionator Lite", "auctionator" },
            { "BugSackLite", "BugSack Lite", "bugsack" },
            { "MaxDpsPlus", "MaxDps Plus", "maxdps" },
            { "DungeonManagerPlus", "Dungeon Manager Plus", "dungeonmanager" },
            { "Spoken_Developer", "|cffb48cffSpoken|r |cff6cb8ffDeveloper|r", "spokenenglish" },
            { "QuestHelper", "QuestHelper", "questie" },
        }
        for _, decoy in ipairs(decoys) do
            local mock, ns = F.NewAddon()
            mock:AddAddon(decoy[1], decoy[2])
            ns.Detect.Scan()
            F.assertEquals(ns.Detect.Get(decoy[3]).status, "missing",
                decoy[1] .. " must not resolve " .. decoy[3])
        end
    end)

    F.test("folders that only the published packages reveal resolve on their own", function()
        local folders = {
            { "!BugGrabber", "buggrabber" },
            { "Posty_Forever", "posty" },
            { "social_diary", "socialdiary" },
            { "ForeverDungeonJournal", "dungeonjournal" },
            { "SpokenPlacesAudio", "spokenenglish" },
            { "Spoken_Bosses", "spokenenglish" },
            { "MaxDps", "maxdps" },
        }
        for _, pair in ipairs(folders) do
            local mock, ns = F.NewAddon()
            mock:AddAddon(pair[1], "something else entirely")
            ns.Detect.Scan()
            local resolved = ns.Detect.Get(pair[2])
            F.assertEquals(resolved.status, "loaded", pair[1] .. " resolves " .. pair[2])
            F.assertEquals(resolved.matchedBy, "folder")
        end
    end)
end)
