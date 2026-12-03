local F = require("framework")

local ADDONS = {
    { "ProfessionMaster", "Profession Master", { version = "7.3.1" } },
    { "FDBLootRolls", "FDB Loot Rolls", { version = "1.2.0" } },
    { "GuildTool", "GuildTool", { version = "1.15.9" } },
    { "Auctionator", "Auctionator", { version = "358" } },
    { "Guild_Roster_Manager", "Guild Roster Manager", { version = "1.99531" } },
}

local function boot(options)
    local mock, ns = F.NewAddon({ addons = (options and options.addons) or ADDONS })
    mock.guild.members = { { name = "Tester", online = true }, { name = "Alice", online = true }, { name = "Bob", online = false } }
    mock:FireEvent("PLAYER_LOGIN")
    return mock, ns
end

F.describe("UI", function()
    F.test("first login opens the window with the onboarding card", function()
        local mock, ns = boot()
        F.assertTrue(ns.UI.IsShown(), "window opens on first login")
        F.assertFalse(ns.Store.GetSetting("onboarded"))
        F.assertEquals(ns.UI.activeKey, "overview")
        F.assertContains(ns.UI.frame.scorePill.label:GetText(), "Essentials 3/3")

        ns.Onboarding.Dismiss()
        F.assertTrue(ns.Store.GetSetting("onboarded"))
        F.assertFalse(ns.Tabs.overview.onboarding:IsShown())
    end)

    F.test("every tab builds, refreshes and relayouts without errors", function()
        local mock, ns = boot()
        for _, tab in ipairs(ns.UI.TABS) do
            ns.UI.Show(tab.key)
            F.assertEquals(ns.UI.activeKey, tab.key)
            ns.UI.Refresh()
        end
        ns.UI.Show("settings")
        F.assertContains(ns.Tabs.settings.diag:GetText(), "GuildEssentials.ERROR " .. ns.version)
        F.assertContains(ns.Tabs.settings.commandList:GetText(), "/ge help")
    end)

    F.test("the reported version matches the TOC", function()
        local mock, ns = boot()
        local handle = io.open("GuildEssentialsERROR/GuildEssentialsERROR.toc", "r")
        F.assertNotNil(handle, "TOC must be readable")
        local tocVersion, tocInterface
        for line in handle:lines() do
            tocVersion = tocVersion or line:match("^## Version:%s*(.+)$")
            tocInterface = tocInterface or line:match("^## Interface:%s*(%d+)$")
        end
        handle:close()
        F.assertEquals(ns.version, (tocVersion or ""):match("^%s*(.-)%s*$"))
        F.assertEquals(ns.interfaceVersion, tonumber(tocInterface))
    end)

    F.test("overview shows one row per essential addon with real status", function()
        local mock, ns = boot()
        ns.UI.Show("overview")
        local overview = ns.Tabs.overview
        F.assertEquals(#overview.rows, 3)
        F.assertEquals(overview.score:GetText(), "3/3")
        F.assertEquals(overview.rows[1].name:GetText(), "Profession Master")
        F.assertContains(overview.rows[1].meta:GetText(), "7.3.1")
        F.assertEquals(overview.rows[1].pill.label:GetText(), "Loaded")
    end)

    F.test("overview explains a disabled addon instead of showing a version", function()
        local mock, ns = F.NewAddon({ addons = {
            { "ProfessionMaster", "Profession Master", { loaded = false, loadable = false, reason = "DISABLED" } },
        } })
        mock:FireEvent("PLAYER_LOGIN")
        ns.UI.Show("overview")
        local row = ns.Tabs.overview.rows[1]
        F.assertEquals(row.pill.label:GetText(), "Disabled")
        F.assertContains(row.meta:GetText(), "AddOns list")
    end)

    F.test("readiness lists participants and never invents non participants", function()
        local mock, ns = boot()
        ns.Store.SetMember("Alice", { score = 3, bits = "111", t = ns.Util.now(), v = { "7.3.1", "1.4.0", "1.15.9" } })
        ns.Store.SetMember("Bob", { score = 1, bits = "100", t = ns.Util.now(), v = { "7.3.1" } })
        ns.UI.Show("readiness")
        F.assertEquals(ns.Tabs.readiness.list.count, 2)
        F.assertContains(ns.Tabs.readiness.summary:GetText(), "Participants: 2")
        F.assertContains(ns.Tabs.readiness.summary:GetText(), "Ready: 1")
        F.assertContains(ns.Tabs.readiness.summary:GetText(), "Offline: 1")
    end)

    F.test("readiness search filters without touching the stored data", function()
        local mock, ns = boot()
        ns.Store.SetMember("Alice", { score = 3, bits = "111", t = ns.Util.now() })
        ns.Store.SetMember("Bob", { score = 1, bits = "100", t = ns.Util.now() })
        ns.UI.Show("readiness")
        ns.Tabs.readiness.query = "ali"
        ns.Tabs.readiness:Refresh()
        F.assertEquals(ns.Tabs.readiness.list.count, 1)
        F.assertEquals(ns.Util.count(ns.Store.GetMembers()), 2)
    end)

    F.test("a 400 member roster renders and the row pool is reused", function()
        local mock, ns = boot()
        for index = 1, 400 do
            ns.Store.SetMember("Guildmate" .. index, { score = index % 4, bits = "111", t = ns.Util.now() })
        end
        ns.UI.Show("readiness")
        F.assertEquals(ns.Tabs.readiness.list.count, 400)
        local framesAfterFirst = #mock.frames
        for _ = 1, 5 do ns.Tabs.readiness:Refresh() end
        F.assertEquals(#mock.frames, framesAfterFirst, "no frames created by repeated refreshes")
    end)

    F.test("long names are truncated instead of overlapping the status pill", function()
        local mock, ns = boot()
        local longName = string.rep("Verylongguildmember", 4)
        ns.Store.SetMember(longName, { score = 3, bits = "111", t = ns.Util.now() })
        ns.UI.Show("readiness")
        local row = ns.Tabs.readiness.list.rows[1]
        F.assertTrue(#row.name:GetText() <= 40, "displayed name is clamped")
    end)

    F.test("the whole-guild audit lists silent members with no score and no verdict", function()
        local mock, ns = boot()
        ns.Store.SetMember("Alice", { name = "Alice", score = 3, bits = "111", t = ns.Util.now(), v = {} })
        ns.Store.SetSetting("audit", true)
        ns.UI.Show("readiness")

        local readiness = ns.Tabs.readiness
        F.assertEquals(readiness.list.count, 3, "Tester, Alice and Bob are all in the roster")

        local foundSilent = false
        for position = 1, readiness.list.count do
            local row = readiness.list.rows[position]
            if row and row.pill.label:GetText() == "No data" then
                foundSilent = true
                F.assertEquals(row.score:GetText(), "-", "silence is not a 0/3 score")
                F.assertContains(row.meta:GetText(), "no reply yet")
            end
        end
        F.assertTrue(foundSilent, "at least one member has not answered")

        F.assertContains(readiness.summary:GetText(), "Guild: 3")
        F.assertContains(readiness.summary:GetText(), "No data:")
    end)

    F.test("the audit is off by default and returns to the participant list", function()
        local mock, ns = boot()
        ns.UI.Show("readiness")
        F.assertEquals(ns.Tabs.readiness.list.count, 0, "no participants, so no rows")

        ns.Store.SetSetting("audit", true)
        ns.Tabs.readiness:Refresh()
        F.assertEquals(ns.Tabs.readiness.list.count, 3)

        ns.Store.SetSetting("audit", false)
        ns.Tabs.readiness:Refresh()
        F.assertEquals(ns.Tabs.readiness.list.count, 0, "turning it off hides the roster again")
        F.assertContains(ns.Tabs.readiness.privacy:GetText(), "not listed here")
    end)

    F.test("a category filter is never restored from a previous session", function()
        local _, ns = boot()
        ns.Store.SetSetting("catalogCategory", "economy")
        local _, fresh = F.NewAddon({ addons = {} })
        fresh.UI.Show("catalog")
        F.assertEquals(fresh.Tabs.catalog.category, "all")
        F.assertEquals(fresh.Tabs.catalog.list.count, 24)
    end)

    F.test("catalog filters by category and search, and ignore does not uninstall", function()
        local mock, ns = boot()
        ns.UI.Show("catalog")
        local catalog = ns.Tabs.catalog
        catalog.category = "economy"
        catalog:RefreshList()
        F.assertEquals(catalog.list.count, 5)
        F.assertEquals(catalog.selectedKey, "auctionator")

        catalog:Focus("auctionator")
        ns.Store.SetIgnored("auctionator", true)
        catalog:RefreshList()
        F.assertEquals(catalog.dIgnore.label:GetText(), "Restore")
        F.assertTrue(ns.Detect.Get("auctionator").installed, "ignore never disables the addon")

        catalog.category = "all"
        catalog.query = "journal"
        catalog:RefreshList()
        -- Overlap copy is searchable too, so "journal" also finds entries that mention it.
        local found = false
        for _, entry in ipairs(ns.Registry.Filter("journal", "all")) do
            if entry.key == "dungeonjournal" then found = true end
        end
        F.assertTrue(found, "the journal is found by its own name")

        catalog.query = "character owns"
        catalog:RefreshList()
        F.assertEquals(catalog.list.count, 1)
        F.assertEquals(catalog.selectedKey, "syndicator")
    end)

    F.test("catalog detail explains overlap and links to CurseForge", function()
        local mock, ns = boot()
        ns.UI.Show("catalog")
        local catalog = ns.Tabs.catalog
        catalog:Focus("guildroster")
        F.assertContains(catalog.dOverlap:GetText(), "GuildTool")
        F.assertTrue(catalog.dOverlap:IsShown())
        F.assertContains(catalog.dVerified:GetText(), "269644")
    end)

    F.test("the copy dialog opens with the link selected", function()
        local mock, ns = boot()
        local entry = ns.Registry.Get("fdblootrolls")
        ns.Widgets.ShowCopyDialog(entry.url, "Copy link")
        local dialog
        for _, frame in ipairs(mock.frames) do
            if frame.name == "GuildEssentialsERRORCopyDialog" then dialog = frame end
        end
        F.assertNotNil(dialog, "copy dialog created")
        F.assertTrue(dialog:IsShown(), "copy dialog visible")
        F.assertEquals(dialog.edit:GetText(), entry.url)
        F.assertContains(entry.url, "curseforge.com/wow/addons/")
    end)

    F.test("every tab is built when the window opens", function()
        local _, ns = boot()
        ns.UI.Show("overview")
        for _, key in ipairs({ "overview", "readiness", "catalog", "settings" }) do
            F.assertNotNil(ns.UI.hosts[key], "host for " .. key)
            F.assertNotNil(ns.Tabs[key], "module for " .. key)
        end
        F.assertNotNil(ns.Tabs.settings.rows, "settings built with the window")
        F.assertNotNil(ns.Tabs.readiness.list, "readiness built with the window")
        F.assertTrue(ns.UI.hosts.overview:IsShown())
        F.assertFalse(ns.UI.hosts.settings:IsShown())
    end)

    F.test("switching tabs shows exactly one tab", function()
        local _, ns = boot()
        ns.UI.Show("overview")
        ns.UI.Select("settings")
        F.assertTrue(ns.UI.hosts.settings:IsShown(), "settings host visible")
        F.assertFalse(ns.UI.hosts.overview:IsShown(), "previous tab hidden")
        ns.UI.Select("readiness")
        F.assertTrue(ns.UI.hosts.readiness:IsShown())
        F.assertFalse(ns.UI.hosts.settings:IsShown())
    end)

    F.test("the tab report lists every tab and whether it is built", function()
        local _, ns = boot()
        ns.UI.Show("overview")
        local report = ns.UI.TabReport()
        F.assertContains(report, "overview: shown")
        F.assertContains(report, "settings: hidden")
        ns.UI.Select("settings")
        F.assertContains(ns.UI.TabReport(), "settings: shown")
    end)

    F.test("settings shows a check state in text and a confirmation for actions", function()
        local _, ns = boot()
        ns.UI.Show("settings")
        local tab = ns.Tabs.settings
        tab.minimap:SetChecked(true)
        F.assertContains(tab.minimap.label:GetText(), "[x]")
        tab.minimap:SetChecked(false)
        F.assertContains(tab.minimap.label:GetText(), "[ ]")
        tab:Flash("Minimap button on.")
        F.assertEquals(tab.status:GetText(), "Minimap button on.")
        tab:Flash("Could not send right now.", "bad")
        F.assertEquals(tab.status:GetText(), "Could not send right now.")
    end)

    F.test("a tab whose module never loaded says so instead of doing nothing", function()
        local _, ns = boot()
        ns.UI.Show("overview")
        local saved = ns.Tabs.catalog
        ns.Tabs.catalog = nil
        ns.UI.Select("catalog")
        F.assertEquals(ns.UI.activeKey, "catalog")
        F.assertTrue(ns.UI.hosts.catalog:IsShown(), "the clicked tab is the one on screen")
        F.assertFalse(ns.UI.hosts.overview:IsShown(), "previous tab hidden")
        F.assertNotNil(ns.UI.hosts.catalog.missingNote, "missing tab explains itself")
        ns.Tabs.catalog = saved
    end)

    F.test("the plain view describes the addon without any scroll frame", function()
        local _, ns = boot()
        local text = ns.Simple.Text()
        F.assertContains(text, "GuildEssentials.ERROR")
        F.assertContains(text, "ESSENTIALS")
        F.assertContains(text, "GUILD READINESS")
        F.assertContains(text, "OPTIONAL")
        ns.Simple.Toggle(true)
        F.assertTrue(ns.Store.GetSetting("simpleUI"))
        F.assertNotNil(ns.Simple.frame)
        F.assertTrue(ns.Simple.frame:IsShown())
        ns.Simple.Toggle(false)
        F.assertFalse(ns.Store.GetSetting("simpleUI"))
    end)

    F.test("the window can be closed from the header and the footer", function()
        local mock, ns = boot()
        ns.UI.Show("overview")
        F.assertNotNil(ns.UI.frame.close, "header close button")
        F.assertNotNil(ns.UI.frame.footerClose, "footer close button")
        F.assertTrue(ns.UI.frame:IsShown())
        ns.UI.frame.close.scripts.OnMouseUp(ns.UI.frame.close, "LeftButton")
        F.assertFalse(ns.UI.frame:IsShown(), "header close hides the window")
        ns.UI.Show("overview")
        ns.UI.frame.footerClose.scripts.OnMouseUp(ns.UI.frame.footerClose, "LeftButton")
        F.assertFalse(ns.UI.frame:IsShown(), "footer close hides the window")
    end)

    F.test("the welcome card greets the player and names the guild", function()
        local mock, ns = boot()
        ns.UI.Show("overview")
        local onboarding = ns.Tabs.overview.onboarding
        F.assertNotNil(onboarding)
        F.assertContains(onboarding.identity:GetText(), "Signed in as")
        F.assertContains(onboarding.dismiss.label:GetText(), "Start here")
        ns.Onboarding.Dismiss()
        F.assertTrue(ns.Store.GetSetting("onboarded"))
        ns.Onboarding.Replay()
        F.assertFalse(ns.Store.GetSetting("onboarded"))
    end)

    F.test("the minimap button builds as a real button and follows the setting", function()
        local mock, ns = boot()
        local button = ns.Minimap.Create()
        F.assertNotNil(button, "minimap button created")
        F.assertEquals(button.kind, "Button", "minimap button must be a Button frame")
        ns.Store.SetSetting("minimap", false)
        ns.Minimap.Apply()
        F.assertFalse(button:IsShown(), "hidden when the setting is off")
        ns.Store.SetSetting("minimap", true)
        ns.Minimap.Apply()
        F.assertTrue(button:IsShown(), "shown when the setting is on")
    end)

    F.test("settings toggles persist and the minimap follows them", function()
        local mock, ns = boot()
        ns.UI.Show("settings")
        local settings = ns.Tabs.settings
        settings.minimap:SetChecked(false)
        ns.Store.SetSetting("minimap", false)
        ns.Minimap.Apply()
        F.assertFalse(ns.Store.GetSetting("minimap"))
        ns.Store.SetSetting("share", false)
        ns.UI.Refresh()
        F.assertContains(ns.UI.frame.footer:GetText(), "sharing off")
    end)

    F.test("slash commands work and are documented", function()
        local mock, ns = boot()
        local handler = SlashCmdList["GUILDESSENTIALSERROR"]
        F.assertTrue(type(handler) == "function")
        F.assertEquals(SLASH_GUILDESSENTIALSERROR1, "/ge")
        F.assertEquals(SLASH_GUILDESSENTIALSERROR2, "/guildessentials")

        handler("help")
        F.assertTrue(#mock.chat > 0)
        handler("share off")
        F.assertFalse(ns.Store.GetSetting("share"))
        handler("share on")
        F.assertTrue(ns.Store.GetSetting("share"))
        handler("bogus")
        local found = false
        for _, line in ipairs(mock.chat) do
            if line:find("Unknown command", 1, true) then found = true end
        end
        F.assertTrue(found, "unknown command is reported")

        -- The tab labels are longer than the keys, so both are accepted from chat.
        handler("recommended")
        F.assertEquals(ns.UI.activeKey, "catalog")
        handler("settings")
        F.assertEquals(ns.UI.activeKey, "settings")
        handler("readiness")
        F.assertEquals(ns.UI.activeKey, "readiness")
    end)

    F.test("repeated refreshes do not leak frames", function()
        local mock, ns = boot()
        ns.UI.Show("overview")
        local before = #mock.frames
        for _ = 1, 40 do ns.UI.Refresh() end
        F.assertEquals(#mock.frames, before, "no frame growth across 40 refreshes")
    end)

    F.test("window can be resized and position is stored", function()
        local mock, ns = boot()
        ns.UI.Show("settings")
        ns.UI.frame:SetScript("OnDragStop", nil)
        ns.Store.SetSetting("win", { point = "TOPLEFT", x = 40, y = -20 })
        ns.UI.ResetPosition()
        F.assertEquals(ns.Store.GetSetting("win").point, "CENTER")
    end)

    F.test("addon messages reach the readiness data from the UI layer", function()
        local mock, ns = boot()
        ns.UI.Show("readiness")
        local payload = ns.Comms.BuildState(ns.Detect.Snapshot())
        mock:FireEvent("CHAT_MSG_ADDON", ns.Comms.PREFIX, payload, "GUILD", "Alice")
        mock:RunTimers()
        F.assertTrue(ns.Store.GetMember("Alice") ~= nil)
        F.assertEquals(ns.Tabs.readiness.list.count, 1)
    end)

    F.test("guild change clears the cached readiness", function()
        local mock, ns = boot()
        ns.Store.SetMember("Alice", { score = 3, bits = "111", t = ns.Util.now() })
        mock.guild.name = "Other Guild"
        mock:FireEvent("PLAYER_GUILD_UPDATE")
        F.assertEquals(ns.Util.count(ns.Store.GetMembers()), 0)
    end)

    F.test("login notification is opt-in only", function()
        local mock, ns = F.NewAddon({ addons = {} })
        mock.chat = {}
        mock:FireEvent("PLAYER_LOGIN")
        F.assertEquals(#mock.chat, 0, "no chat noise by default")

        ns.Store.SetSetting("notify", true)
        mock.chat = {}
        mock:FireEvent("PLAYER_LOGIN")
        F.assertTrue(#mock.chat >= 1)
        F.assertContains(mock.chat[#mock.chat], "Essentials 0/3")
    end)

    F.test("tabs fit inside the bar at the minimum window width", function()
        local mock, ns = boot()
        local frame = ns.UI.frame
        frame:SetSize(ns.UI.MIN_WIDTH, ns.UI.MIN_HEIGHT)
        frame.scripts.OnSizeChanged(frame)
        local bar = frame.tabBar
        local barWidth = bar:GetWidth() or (frame:GetWidth() - 28)
        local total = 0
        for index, tab in ipairs(ns.UI.TABS) do
            local width = ns.UI.tabButtons[tab.key]:GetWidth()
            F.assertTrue(width >= 96, "tab " .. tab.key .. " keeps a clickable width")
            total = total + width + (index > 1 and 6 or 0)
        end
        F.assertTrue(total <= barWidth,
            string.format("tab row is %d px wide but the bar is %d px", total, barWidth))
    end)

    F.test("window size survives a reload", function()
        local mock, ns = boot()
        local frame = ns.UI.frame
        frame:SetSize(920, 700)
        frame.scripts.OnDragStop(frame)
        F.assertEquals(ns.Store.GetSetting("win").w, 920)
        F.assertEquals(ns.Store.GetSetting("win").h, 700)

        -- Rebuild the shell the way a /reload does: a fresh frame reading saved variables.
        frame:Hide()
        ns.UI.frame = nil
        ns.UI.hosts = {}
        ns.UI.tabButtons = {}
        ns.UI.Show("overview")
        F.assertEquals(ns.UI.frame:GetWidth(), 920)
        F.assertEquals(ns.UI.frame:GetHeight(), 700)
    end)

    F.test("a saved window size outside the bounds is clamped, not trusted", function()
        local mock, ns = boot()
        ns.Store.SetSetting("win", { point = "CENTER", x = 0, y = 0, w = 5000, h = 10 })
        ns.UI.frame:Hide()
        ns.UI.frame = nil
        ns.UI.hosts = {}
        ns.UI.tabButtons = {}
        ns.UI.Show("overview")
        F.assertEquals(ns.UI.frame:GetWidth(), ns.UI.MAX_WIDTH)
        F.assertEquals(ns.UI.frame:GetHeight(), ns.UI.MIN_HEIGHT)
    end)

    F.test("overview rows are spaced at least as tall as the rows themselves", function()
        local mock, ns = boot()
        local tab = ns.Tabs.overview
        local row = tab.rows[1]
        F.assertTrue(tab.ROW_HEIGHT >= row:GetHeight(),
            string.format("row height %s exceeds spacing %s", tostring(row:GetHeight()), tostring(tab.ROW_HEIGHT)))
        -- Teaser rows hold a 22px button and an 18px pill; the row must clear both.
        F.assertTrue(tab.teaserRows[1]:GetHeight() >= 42, "teaser row fits its controls")
        F.assertTrue(tab.teaser:GetHeight() >= 64 + 3 * 42 + 48, "teaser card fits its rows and button")
    end)

    F.test("a UI error is reported in the footer, not over the tab content", function()
        local mock, ns = boot()
        ns.UI.ShowError("synthetic failure for the test")
        local footer = ns.UI.frame.footer:GetText()
        F.assertContains(footer, "UI error")
        F.assertContains(footer, "/ge debug")
        F.assertEquals(ns.UI.banner, nil, "no overlay banner covers the first row")
        ns.UI.UpdateHeader()
        F.assertContains(ns.UI.frame.footer:GetText(), "Optional addons installed")
    end)

    F.test("settings checkboxes show the stored state after a refresh", function()
        local mock, ns = boot()
        ns.UI.Show("settings")
        local tab = ns.Tabs.settings
        F.assertEquals(tab.share.checked, ns.Store.GetSetting("share"))
        F.assertEquals(tab.minimap.checked, ns.Store.GetSetting("minimap"))
        F.assertEquals(tab.notify.checked, ns.Store.GetSetting("notify"))

        ns.Store.SetSetting("share", false)
        ns.Store.SetSetting("minimap", false)
        ns.UI.Refresh()
        F.assertFalse(tab.share.checked, "the checkbox follows the store, not its own memory")
        F.assertFalse(tab.minimap.checked)
        F.assertContains(tab.share.label:GetText(), "[ ]")
    end)

    F.test("clicking the plain window checkbox persists the choice", function()
        local mock, ns = boot()
        ns.UI.Show("settings")
        local tab = ns.Tabs.settings
        F.assertFalse(tab.simple.checked)
        tab.simple.button.scripts.OnClick()
        F.assertTrue(ns.Store.GetSetting("simpleUI"), "the setting is saved")
        F.assertTrue(tab.simple.checked)
        F.assertTrue(ns.Simple.frame:IsShown(), "the plain view takes over immediately")
        F.assertFalse(ns.UI.frame:IsShown(), "the tabbed window steps aside")
        tab.simple.button.scripts.OnClick()
        F.assertFalse(ns.Store.GetSetting("simpleUI"))
    end)

    F.test("header and tab rules hang from the top edge, not the window midline", function()
        local _, ns = boot()
        ns.UI.Show("overview")
        local frame = ns.UI.frame or ns.UI.main
        F.assertNotNil(frame, "main window exists")
        local rule = frame.headerRule
        F.assertNotNil(rule, "header rule is kept on the frame")
        F.assertEquals(rule.points[1].point, "TOPLEFT")
        F.assertEquals(rule.points[1].y, -58)
        F.assertEquals(rule.points[2].point, "TOPRIGHT")
        F.assertEquals(frame.tabRule.points[1].y, -94)
    end)

    F.test("no thin separator is anchored to the mid-height points of its parent", function()
        local _, ns = boot()
        for _, tab in ipairs({ "overview", "readiness", "catalog", "settings" }) do
            ns.UI.Show(tab)
        end
        local offenders = {}
        local function walk(frame, path)
            for index, child in ipairs(frame.children or {}) do
                local here = path .. "/" .. index
                if child.kind == "Texture" and (child.height or 0) <= 2 then
                    for _, point in ipairs(child.points or {}) do
                        -- LEFT/RIGHT are mid-height anchors: a 1px rule there floats in the
                        -- middle of the content and stays put while the content scrolls.
                        if point.point == "LEFT" or point.point == "RIGHT" then
                            offenders[#offenders + 1] = here .. " " .. point.point
                        end
                    end
                end
                walk(child, here)
            end
        end
        walk(ns.UI.frame or ns.UI.main, "frame")
        F.assertEquals(#offenders, 0, "mid-anchored separators: " .. table.concat(offenders, ", "))
    end)

    F.test("status pills fit their label on one line, including Not installed", function()
        local _, ns = boot()
        ns.UI.Show("catalog")
        local catalog = ns.Tabs.catalog
        local checked = 0
        for _, row in ipairs(catalog.list.rows) do
            if row.pill and row.pill:IsShown() then
                local label = row.pill.label
                F.assertTrue(label:GetStringWidth() + 20 <= row.pill:GetWidth(),
                    string.format("pill %q is %d px wide for %d px of text",
                        label:GetText() or "", row.pill:GetWidth(), label:GetStringWidth()))
                checked = checked + 1
            end
        end
        F.assertTrue(checked >= 5, "checked several rows")
        local widths = {}
        for _, row in ipairs(catalog.list.rows) do
            if row.pill and row:IsShown() then widths[row.pill:GetWidth()] = true end
        end
        local distinct = 0
        for _ in pairs(widths) do distinct = distinct + 1 end
        F.assertEquals(distinct, 1, "every pill in the list shares one width")
        -- The widest catalog status must still fit inside a 300px list.
        local probe = ns.Widgets.StatusPill(catalog.host)
        probe:Set("enabled", "Enabled, not loaded")
        F.assertTrue(probe:GetWidth() <= 160, "widest status fits: " .. probe:GetWidth())
    end)

    F.test("category chips are measured, never overlapping each other", function()
        local _, ns = boot()
        ns.UI.Show("catalog")
        local catalog = ns.Tabs.catalog
        for _, width in ipairs({ 620, 900 }) do
            local rows = catalog:LayoutCategories(width)
            F.assertTrue(rows >= 1)
            local previousRight
            for _, category in ipairs(ns.Registry.CATEGORIES) do
                local chip = catalog.categoryButtons[category.key]
                local point = chip.points[1]
                F.assertEquals(point.point, "TOPLEFT")
                F.assertTrue(chip:GetWidth() >= chip.label:GetStringWidth() + 8,
                    "chip " .. category.label .. " is wide enough for its label")
                if previousRight and point.y == previousRight.y then
                    F.assertTrue(point.x >= previousRight.right + 4,
                        string.format("chip %s at x=%d overlaps the previous chip ending at %d",
                            category.label, point.x, previousRight.right))
                end
                previousRight = { y = point.y, right = point.x + chip:GetWidth() }
            end
        end
    end)

    F.test("a long catalog name is shortened in the row and complete in the tooltip", function()
        local _, ns = boot()
        ns.UI.Show("catalog")
        local catalog = ns.Tabs.catalog
        catalog:Focus("snrnrummage")
        local row
        for _, candidate in ipairs(catalog.list.rows) do
            if candidate.name and candidate.name:GetText():find("SNRN", 1, true) then row = candidate end
        end
        F.assertNotNil(row, "the SNRN row is rendered")
        local shown = row.name:GetText()
        F.assertEquals(shown:sub(-3), "...", "the long name is shortened")
        local full = "SNRN Rummage - Smart Consumables"
        F.assertEquals(full:sub(1, #shown - 3), shown:sub(1, -4),
            "the shortened name is a prefix of the real one")
        local budget = catalog.list.scroll:GetWidth() - 8 - row.pill:GetWidth() - 22
        F.assertTrue(row.name:GetStringWidth() <= budget,
            string.format("fitted name is %d px wide, budget is %d", row.name:GetStringWidth(), budget))
        F.assertEquals(row.category:GetText(), "Economy")
        row.button.scripts.OnEnter()
        F.assertEquals(GameTooltip.title, "SNRN Rummage - Smart Consumables", "the tooltip carries the full name")
        row.button.scripts.OnLeave()
    end)

    F.test("category chips wrap instead of clipping when a category is added", function()
        local _, ns = boot()
        ns.UI.Show("catalog")
        local catalog = ns.Tabs.catalog
        local rows = catalog:LayoutCategories(300)
        F.assertTrue(rows > 1, "a narrow tab puts the chips on more than one row")
        for _, category in ipairs(ns.Registry.CATEGORIES) do
            local button = catalog.categoryButtons[category.key]
            local _, _, _, x = button:GetPoint()
            F.assertTrue(x >= 0, "chip starts inside the tab: " .. category.key)
            F.assertTrue(x + button:GetWidth() <= 300, "chip fits the tab width: " .. category.key)
        end
        F.assertEquals(catalog:LayoutCategories(2000), 1, "a wide tab keeps one row")
        F.assertEquals(catalog.list.scroll.points[1].y, -70, "one row of chips keeps the original list offset")
    end)

    F.test("the catalog count has its own strip below the list", function()
        local mock, ns = boot()
        ns.UI.Show("catalog")
        local tab = ns.Tabs.catalog
        local points = tab.list.scroll.points
        local bottom
        for _, point in ipairs(points) do
            if point.point == "BOTTOMLEFT" then bottom = point.y end
        end
        F.assertEquals(bottom, 16, "the list stops above the count line")
        F.assertContains(tab.count:GetText(), "24 optional addons")
    end)

    F.test("repeated refreshes and tab switches create no new frames", function()
        local mock, ns = boot()
        for _, tab in ipairs(ns.UI.TABS) do ns.UI.Show(tab.key) end
        local afterFirstPass = #mock.frames

        for _ = 1, 20 do
            for _, tab in ipairs(ns.UI.TABS) do
                ns.UI.Show(tab.key)
                ns.UI.Refresh()
            end
        end
        F.assertEquals(#mock.frames, afterFirstPass,
            "80 refreshes across four tabs must reuse the frames that already exist")
    end)

    F.test("settings text follows the window width instead of a fixed 620px", function()
        local mock, ns = boot()
        local frame = ns.UI.frame
        frame:SetSize(ns.UI.MIN_WIDTH, ns.UI.MIN_HEIGHT)
        ns.UI.Show("settings")
        local tab = ns.Tabs.settings
        F.assertNotNil(tab.wide, "the settings tab tracks its wide labels")
        local contentWidth = ns.UI.MIN_WIDTH - 28
        for index, label in ipairs(tab.wide) do
            local width = label:GetWidth() or 0
            F.assertTrue(width > 0, "label " .. index .. " has a width")
            F.assertTrue(width <= contentWidth - 4,
                string.format("label %d is %d px wide in a %d px tab", index, width, contentWidth))
        end

        frame:SetSize(920, 700)
        frame.scripts.OnSizeChanged(frame)
        tab:Relayout()
        local wider = tab.wide[1]:GetWidth() or 0
        F.assertTrue(wider > (contentWidth - 20), "a wider window gives the text more room")
    end)

    F.test("the catalog detail pane shows evidence and note on separate lines", function()
        local mock, ns = boot()
        ns.UI.Show("catalog")
        local tab = ns.Tabs.catalog
        F.assertNotNil(tab.dVerified, "detail pane has an evidence line")
        F.assertNotNil(tab.dEvidence, "detail pane has a note line")
        tab:ShowDetail("posty")
        F.assertContains(tab.dVerified:GetText(), "CurseForge project")
        F.assertTrue((tab.dEvidence:GetText() or "") ~= "", "the note explains how it was checked")
    end)

    F.test("teaser rows anchor their text to the status pill, not a guessed offset", function()
        local mock, ns = boot()
        ns.UI.Show("overview")
        local tab = ns.Tabs.overview
        F.assertTrue(#tab.teaserRows >= 1, "the overview shows teaser rows")
        for index, row in ipairs(tab.teaserRows) do
            local anchored = false
            for _, point in ipairs(row.detail.points or {}) do
                if point.relativeTo == row.pill and point.point == "RIGHT" then anchored = true end
            end
            F.assertTrue(anchored, "teaser row " .. index .. " keeps its text off the pill")
        end
    end)

    F.test("every essential state renders in every tab without an error", function()
        local cases = {
            { name = "all missing", addons = {} },
            { name = "all loaded", addons = {
                { "ProfessionMaster", "Profession Master", { version = "7.3.1" } },
                { "FDBLootRolls", "FDB Loot Rolls", { version = "1.2.0" } },
                { "GuildTool", "GuildTool", { version = "1.15.9" } },
            } },
            { name = "all disabled", addons = {
                { "ProfessionMaster", "Profession Master", { loaded = false, loadable = false, reason = "DISABLED" } },
                { "FDBLootRolls", "FDB Loot Rolls", { loaded = false, loadable = false, reason = "DISABLED" } },
                { "GuildTool", "GuildTool", { loaded = false, loadable = false, reason = "DISABLED" } },
            } },
            { name = "all incompatible", addons = {
                { "ProfessionMaster", "Profession Master", { loaded = false, loadable = false, reason = "INTERFACE_VERSION" } },
                { "FDBLootRolls", "FDB Loot Rolls", { loaded = false, loadable = false, reason = "INTERFACE_VERSION" } },
                { "GuildTool", "GuildTool", { loaded = false, loadable = false, reason = "INTERFACE_VERSION" } },
            } },
            { name = "one of each", addons = {
                { "ProfessionMaster", "Profession Master", { version = "7.3.1" } },
                { "FDBLootRolls", "FDB Loot Rolls", { loaded = false, loadable = false, reason = "DISABLED" } },
                { "GuildTool", "GuildTool", { loaded = false, loadable = false, reason = "INTERFACE_VERSION" } },
            } },
        }
        for _, case in ipairs(cases) do
            local mock, ns = boot({ addons = case.addons })
            for _, key in ipairs({ "overview", "readiness", "catalog", "settings" }) do
                ns.UI.Show(key)
                ns.UI.Refresh()
                F.assertEquals(ns.UI.activeKey, key, case.name .. ": " .. key .. " opens")
            end
            local data = ns.Detect.Snapshot()
            F.assertTrue(data.score >= 0 and data.score <= 3, case.name .. ": score is in range")
            F.assertEquals(mock.errors and #mock.errors or 0, 0, case.name .. ": no Lua errors")
        end
    end)
end)
