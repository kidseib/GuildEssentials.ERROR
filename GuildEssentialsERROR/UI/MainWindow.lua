local addonName, ns = ...

--- Main window shell: header, tab bar, content host, footer. Tabs are built lazily on
--- first open, so the addon costs nothing until a player looks at it.
---
--- Every build stage runs in its own pcall: if this client rejects one widget, the rest
--- of the window still appears and the failure is printed instead of leaving a blank panel.
local UI = {}
ns.UI = UI

local T = ns.Theme
local W = ns.Widgets

UI.MIN_WIDTH, UI.MIN_HEIGHT = 660, 460
UI.DEFAULT_WIDTH, UI.DEFAULT_HEIGHT = 760, 560
UI.MAX_WIDTH, UI.MAX_HEIGHT = 1040, 800

UI.TABS = {
    { key = "overview", label = "Overview" },
    { key = "readiness", label = "Guild Readiness" },
    { key = "catalog", label = "Recommended Addons" },
    { key = "settings", label = "Settings" },
}

UI.frame = nil
UI.hosts = {}
UI.tabButtons = {}
UI.activeKey = nil
UI.errors = {}

local function moduleFor(key)
    return ns.Tabs and ns.Tabs[key]
end

local function clampNumber(value, low, high, fallback)
    if type(value) ~= "number" or value ~= value then return fallback end
    if value < low then return low end
    if value > high then return high end
    return value
end

--- Remembers the frame position and size. Size used to be dropped on reload, so a player who
--- resized the window got the default size back on every login.
local function saveGeometry(frame)
    local point, _, _, x, y = frame:GetPoint()
    ns.Store.SetSetting("win", {
        point = point or "CENTER",
        x = math.floor(x or 0),
        y = math.floor(y or 0),
        w = math.floor(frame:GetWidth() or UI.DEFAULT_WIDTH),
        h = math.floor(frame:GetHeight() or UI.DEFAULT_HEIGHT),
    })
end

--- Tabs share the bar width evenly. Fixed widths overflowed the 660px minimum and clipped the
--- last tab against the frame edge.
function UI.LayoutTabs()
    local bar = UI.frame and UI.frame.tabBar
    if not bar then return end
    local count = #UI.TABS
    local gap = 6
    -- A client that resolves TOPLEFT/TOPRIGHT anchors reports the bar width. Until it does, set
    -- it explicitly from the frame, which is the same geometry: the bar is inset 14px per side.
    local frameWidth = UI.frame:GetWidth() or UI.DEFAULT_WIDTH
    -- Keep the bar's own width in step with the frame. On a live client the two anchors already
    -- stretch it, so this is a no-op there and the source of truth everywhere else.
    bar:SetWidth(frameWidth - 28)
    local barWidth = bar:GetWidth() or (frameWidth - 28)
    local available = barWidth - gap * (count - 1)
    local width = math.max(96, math.floor(available / count))
    local previous
    for _, tab in ipairs(UI.TABS) do
        local button = UI.tabButtons[tab.key]
        if button then
            button:ClearAllPoints()
            button:SetSize(width, 28)
            if previous then
                button:SetPoint("LEFT", previous, "RIGHT", gap, 0)
            else
                button:SetPoint("LEFT", 0, 0)
            end
            previous = button
        end
    end
end

local function headerText()
    local data = ns.Detect.Snapshot()
    return string.format("Essentials %d/%d", data.score, data.total)
end

function UI.UpdateHeader()
    if not UI.frame then return end
    local data = ns.Detect.Snapshot()
    if UI.frame.score then UI.frame.score:SetText(headerText()) end
    if UI.frame.scorePill then
        local status = data.score == data.total and "loaded" or (data.score == 0 and "missing" or "incomplete")
        UI.frame.scorePill:Set(status, headerText())
    end

    local sharing
    if ns.Guild and not ns.Guild.IsHome() then
        sharing = "readiness off - pinned to " .. ns.Guild.Describe()
    else
        sharing = ns.Store.GetSetting("share") and "sharing on" or "sharing off"
    end
    local installed = 0
    for _, resolved in ipairs(data.recommended) do
        if resolved.installed then installed = installed + 1 end
    end
    if UI.frame.footer then
        if UI.footerError then
            UI.footerError = nil
            UI.frame.footer:SetTextColor(T.Color(T.color.dim))
        end
        UI.frame.footer:SetText(string.format(
            "Optional addons installed: %d/%d  |  %s  |  /ge help",
            installed, #data.recommended, sharing))
    end
end

--- Records a failure and, once the window exists, shows it on screen too. A screenshot is
--- then enough to diagnose a client quirk without asking the player to retype chat.
function UI.ShowError(message)
    UI.errors[#UI.errors + 1] = message
    ns.Util.print("|cffff6060UI error|r " .. tostring(message))
    if not UI.frame or not UI.frame.footer then return end
    -- The footer already spans the bottom of the window: no tab content is covered, and the
    -- message is visible without hunting for a banner that overlapped the first row.
    UI.frame.footer:SetTextColor(T.Color(T.color.bad))
    UI.frame.footer:SetText("UI error: " .. tostring(message):sub(1, 140) .. "  |  /ge debug")
    UI.footerError = true
end

--- Runs one build stage. A failure is recorded and printed, never fatal for the window.
local function section(name, fn)
    local ok, err = pcall(fn)
    if not ok then UI.ShowError(name .. ": " .. tostring(err)) end
    return ok
end

local hostFor

local function selectTab(key)
    if not UI.frame then return end

    UI.activeKey = key
    ns.Store.SetSetting("lastTab", key)

    -- Visibility first, and before any lookup that can fail. A tab whose module is missing used
    -- to leave the previously shown tab on screen, so clicking it looked like nothing happened.
    for tabKey, host in pairs(UI.hosts) do
        ns.Util.show(host, tabKey == key)
    end

    local module = moduleFor(key)
    if not module then
        local host = hostFor(key)
        if host and not host.missingNote then
            host.missingNote = W.Body(host, "This tab did not load on this client.\n\n"
                .. "Type /ge debug and send the output.", T.color.bad, 12)
            host.missingNote:SetPoint("TOPLEFT", 12, -12)
            host.missingNote:SetPoint("RIGHT", -12, 0)
            local names = {}
            for tabKey in pairs(ns.Tabs or {}) do names[#names + 1] = tabKey end
            table.sort(names)
            ns.Util.print("Tab '" .. tostring(key) .. "' is missing. Loaded tabs: "
                .. (#names > 0 and table.concat(names, ", ") or "none"))
        end
        return
    end

    pcall(hostFor, key)
    for tabKey, button in pairs(UI.tabButtons) do
        local active = tabKey == key
        if button.underline then ns.Util.show(button.underline, active) end
        if button.label then
            button.label:SetTextColor(T.Color(active and T.color.goldBright or T.color.muted))
        end
    end

    if module.Refresh then
        local ok, err = pcall(module.Refresh, module)
        if not ok then UI.ShowError("refresh " .. key .. ": " .. tostring(err)) end
    end
    -- Layout is a separate stage: a widget update that fails must not leave the tab unsized.
    local layout = module.Layout or module.Relayout
    if layout then
        local ok, err = pcall(layout, module)
        if not ok then UI.ShowError("layout " .. key .. ": " .. tostring(err)) end
    end
end

--- One-shot relayout on the next frame. Widgets built while the frame was hidden can hold a
--- stale parent size, and a single pass after the client has laid the window out fixes that.
--- The handler removes itself, so this is not an OnUpdate loop.
function UI.RequestRelayout()
    if not UI.frame or UI.relayoutQueued then return end
    UI.relayoutQueued = true
    if C_Timer and C_Timer.After then
        C_Timer.After(0.05, function()
            UI.relayoutQueued = false
            UI.relayoutAll()
        end)
        return
    end
    local waited = 0
    UI.frame:SetScript("OnUpdate", function(self, elapsed)
        waited = waited + (elapsed or 0)
        if waited < 0.05 then return end
        self:SetScript("OnUpdate", nil)
        UI.relayoutQueued = false
        UI.relayoutAll()
    end)
end

function UI.relayoutAll()
    if not UI.frame then return end
    UI.LayoutTabs()
    for key, host in pairs(UI.hosts) do
        if host.ClearAllPoints then
            host:ClearAllPoints()
            host:SetPoint("TOPLEFT", UI.frame.content, "TOPLEFT", 0, 0)
            host:SetPoint("BOTTOMRIGHT", UI.frame.content, "BOTTOMRIGHT", 0, 0)
            -- Same reasoning as the tab bar: the two anchors already define this width on a live
            -- client, and setting it explicitly gives every tab a number to lay out against.
            local width = (UI.frame:GetWidth() or UI.DEFAULT_WIDTH) - 28
            if width > 100 then host:SetWidth(width) end
        end
        local module = moduleFor(key)
        local layout = module and (module.Layout or module.Relayout)
        if layout then pcall(layout, module) end
    end
    if ns.Simple and ns.Simple.frame and ns.Simple.frame:IsShown() then ns.Simple.Refresh() end
    UI.VerifyDrawable()
end

--- Counts visible non-empty text regions below a frame. Used once per session to prove that a
--- tab actually drew something; a tab with zero text is a blank page whatever the cause.
local function countText(frame, depth)
    if not frame or depth > 4 then return 0 end
    local found = 0
    if frame.GetRegions then
        local ok, regions = pcall(frame.GetRegions, frame)
        if ok and regions then
            for _, region in ipairs(regions) do
                if region.GetText and region.IsShown then
                    local textOk, text = pcall(region.GetText, region)
                    if textOk and type(text) == "string" and text ~= "" and region:IsShown() then
                        found = found + 1
                    end
                end
            end
        end
    end
    if frame.GetChildren then
        local ok, children = pcall(frame.GetChildren, frame)
        if ok and children then
            for _, child in ipairs(children) do
                if child.IsShown and child:IsShown() then
                    found = found + countText(child, depth + 1)
                end
            end
        end
    end
    return found
end

--- Runs once per session: if the visible tab drew no text at all, show the plain view so the
--- player still gets the information instead of an empty window.
function UI.VerifyDrawable()
    if UI.verifiedDrawable then return end
    UI.verifiedDrawable = true
    local host = UI.hosts[UI.activeKey]
    if not host or not host.GetRegions then return end
    -- Only judge a tab that actually holds frames. A client that cannot report its regions
    -- tells us nothing, and guessing would swap the window for the plain view for no reason.
    local okChildren, children = pcall(host.GetChildren, host)
    if not okChildren or not children or #children == 0 then return end
    local texts = countText(host, 0)
    if texts == 0 and ns.Simple then
        ns.Util.print("The tabbed window drew no text on this client. Switching to the plain view; /ge window tries the tabs again.")
        ns.Simple.Toggle(true)
    end
end

--- Names the tabs that never registered, so a load-time error in one tab file is visible
--- instead of silently turning that page into a no-op.
function UI.MissingTabs()
    local missing = {}
    for _, tab in ipairs(UI.TABS) do
        if not moduleFor(tab.key) then missing[#missing + 1] = tab.key end
    end
    return missing
end

--- Per-tab report for /ge tabs. If a tab is ever blank again, this says whether the host
--- exists, whether it is shown, and how big it is.
function UI.TabReport()
    local lines = {}
    for _, tab in ipairs(UI.TABS) do
        local host = UI.hosts[tab.key]
        if not host then
            lines[#lines + 1] = tab.key .. ": not built yet"
        else
            lines[#lines + 1] = string.format("%s: %s  %dx%d  frameLevel %s", tab.key,
                host:IsShown() and "shown" or "hidden",
                math.floor(host:GetWidth() or -1), math.floor(host:GetHeight() or -1),
                tostring(host:GetFrameLevel()))
        end
    end
    return table.concat(lines, "\n")
end

function UI.Select(key)
    if not UI.frame then UI.Show(key) return end
    selectTab(key)
end

local function buildFrame()
    local frame
    section("frame", function()
        frame = CreateFrame("Frame", "GuildEssentialsERRORFrame", UIParent, "BackdropTemplate")
        UI.frame = frame
        local saved = ns.Store.GetSetting("win") or {}
        frame:SetSize(clampNumber(saved.w, UI.MIN_WIDTH, UI.MAX_WIDTH, UI.DEFAULT_WIDTH),
            clampNumber(saved.h, UI.MIN_HEIGHT, UI.MAX_HEIGHT, UI.DEFAULT_HEIGHT))
        frame:SetFrameStrata("DIALOG")
        frame:SetClampedToScreen(true)
        frame:SetMovable(true)
        frame:EnableMouse(true)
        frame:SetResizable(true)
        -- 8.0+ uses SetResizeBounds, 5.x-7.x uses the min/max caps. Both are optional.
        if frame.SetResizeBounds then
            frame:SetResizeBounds(UI.MIN_WIDTH, UI.MIN_HEIGHT, UI.MAX_WIDTH, UI.MAX_HEIGHT)
        else
            if frame.SetMinResize then frame:SetMinResize(UI.MIN_WIDTH, UI.MIN_HEIGHT) end
            if frame.SetMaxResize then frame:SetMaxResize(UI.MAX_WIDTH, UI.MAX_HEIGHT) end
        end
        frame:RegisterForDrag("LeftButton")
        T.Panel(frame, T.color.bg)
        T.Shadow(frame)

        local position = saved
        frame:SetPoint(position.point or "CENTER", UIParent, position.point or "CENTER", position.x or 0, position.y or 0)
        frame:SetScript("OnDragStart", function(self)
            self:StartMoving()
        end)
        frame:SetScript("OnDragStop", function(self)
            self:StopMovingOrSizing()
            saveGeometry(self)
        end)
        frame:SetScript("OnSizeChanged", function()
            -- Every tab follows the new size, not only the visible one: switching tabs after a
            -- resize must not show a page laid out for the old width.
            UI.relayoutAll()
        end)
    end)
    if not frame then return end

    section("header", function()
        local header = CreateFrame("Frame", nil, frame)
        header:SetPoint("TOPLEFT", 14, -12)
        header:SetPoint("TOPRIGHT", -14, -12)
        header:SetHeight(42)
        frame.header = header

        local icon = header:CreateTexture(nil, "ARTWORK")
        icon:SetSize(32, 32)
        icon:SetPoint("LEFT", 0, 0)
        icon:SetTexture(T.Media("icon"))
        frame.icon = icon

        local title = W.Label(header, "GuildEssentials.ERROR", T.color.goldBright, 17)
        title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 9, -1)
        frame.title = title

        local subtitle = W.Label(header, "Guild companion for World of Warcraft: Forever", T.color.muted, 11)
        subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
        frame.subtitle = subtitle

        local scorePill = W.StatusPill(header)
        scorePill:SetPoint("LEFT", title, "RIGHT", 12, -1)
        scorePill:Set("incomplete", "Essentials 0/3")
        frame.scorePill = scorePill
        frame.score = scorePill.label

        local close = W.Button(header, "X", 26, function() UI.Hide() end)
        close:SetPoint("TOPRIGHT", 0, 0)
        close:SetSize(26, 22)
        W.Tooltip(close, "Close", { "Closes the window. Esc does the same." })
        frame.close = close

        frame.headerRule = T.Divider(frame, -58)
    end)

    section("tabs", function()
        local tabBar = CreateFrame("Frame", nil, frame)
        tabBar:SetPoint("TOPLEFT", 14, -62)
        tabBar:SetPoint("TOPRIGHT", -14, -62)
        tabBar:SetHeight(30)
        tabBar:SetFrameLevel((tonumber(frame:GetFrameLevel()) or 0) + 3)
        frame.tabBar = tabBar

        local previous
        for _, tab in ipairs(UI.TABS) do
            local button = CreateFrame("Frame", nil, tabBar)
            button:SetSize(158, 28)
            button:EnableMouse(true)
            if previous then
                button:SetPoint("LEFT", previous, "RIGHT", 6, 0)
            else
                button:SetPoint("LEFT", 0, 0)
            end

            local label = W.Label(button, tab.label, T.color.muted, 12)
            label:SetPoint("CENTER", 0, 2)
            button.label = label

            local underline = button:CreateTexture(nil, "ARTWORK")
            underline:SetPoint("BOTTOMLEFT", 0, 0)
            underline:SetPoint("BOTTOMRIGHT", 0, 0)
            underline:SetHeight(2)
            underline:SetColorTexture(T.Color(T.color.gold))
            underline:Hide()
            button.underline = underline

            local hover = button:CreateTexture(nil, "HIGHLIGHT")
            hover:SetAllPoints()
            hover:SetColorTexture(1, 1, 1, 0.04)

            button:SetScript("OnMouseUp", function(_, mouse)
                if mouse == "LeftButton" then selectTab(tab.key) end
            end)
            button:SetScript("OnEnter", function()
                if UI.activeKey ~= tab.key then label:SetTextColor(T.Color(T.color.text)) end
            end)
            button:SetScript("OnLeave", function()
                if UI.activeKey ~= tab.key then label:SetTextColor(T.Color(T.color.muted)) end
            end)
            W.Tooltip(button, tab.label, { "Switch to the " .. tab.label .. " tab." })
            UI.tabButtons[tab.key] = button
            previous = button
        end
        UI.LayoutTabs()

        frame.tabRule = T.Divider(frame, -94)
    end)

    section("content", function()
        local content = CreateFrame("Frame", nil, frame)
        content:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -100)
        content:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -14, 30)
        content:SetFrameLevel((tonumber(frame:GetFrameLevel()) or 0) + 3)
        frame.content = content

        local grip = CreateFrame("Frame", nil, frame)
        grip:SetSize(16, 16)
        grip:SetPoint("BOTTOMRIGHT", -2, 2)
        grip:SetFrameLevel((tonumber(frame:GetFrameLevel()) or 0) + 3)
        grip:EnableMouse(true)
        local gripTexture = grip:CreateTexture(nil, "ARTWORK")
        gripTexture:SetAllPoints()
        gripTexture:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
        grip:SetScript("OnMouseDown", function()
            frame:StartSizing("BOTTOMRIGHT")
        end)
        grip:SetScript("OnMouseUp", function()
            frame:StopMovingOrSizing()
            saveGeometry(frame)
        end)
        frame.grip = grip
    end)

    section("footer", function()
        local footer = W.Label(frame, "", T.color.dim, 11)
        footer:SetPoint("BOTTOMLEFT", 16, 10)
        footer:SetPoint("RIGHT", frame, "RIGHT", -104, 0)
        footer:SetJustifyH("LEFT")
        frame.footer = footer

        local footerClose = W.Button(frame, "Close", 80, function() UI.Hide() end)
        footerClose:SetPoint("BOTTOMRIGHT", -14, 8)
        frame.footerClose = footerClose
    end)

    section("esc", function()
        if type(UISpecialFrames) == "table" then
            local found = false
            for _, name in ipairs(UISpecialFrames) do
                if name == "GuildEssentialsERRORFrame" then found = true break end
            end
            if not found then table.insert(UISpecialFrames, "GuildEssentialsERRORFrame") end
        end
    end)

    if #UI.errors > 0 then
        section("error banner", function()
            local banner = W.Label(frame, "UI error - type /ge debug and send the output", T.color.bad, 10)
            banner:SetPoint("BOTTOMLEFT", 16, 22)
            banner:SetPoint("RIGHT", frame, "RIGHT", -16, 0)
            banner:SetJustifyH("LEFT")
        end)
    end
end

hostFor = function(key)
    local host = UI.hosts[key]
    if host then return host end
    local parent = UI.frame and UI.frame.content
    if not parent then return nil end
    host = CreateFrame("Frame", nil, parent)
    host:SetAllPoints(parent)
    if (host:GetWidth() or 0) < 10 or (host:GetHeight() or 0) < 10 then
        -- Some clients do not resolve SetAllPoints before the parent is shown. Anchor both
        -- corners explicitly so the tab always has a real drawing area.
        host:ClearAllPoints()
        host:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
        host:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
    end
    host:SetFrameLevel((tonumber(parent:GetFrameLevel()) or 0) + 1)
    UI.hosts[key] = host

    local module = moduleFor(key)
    if module and module.Build then
        local ok, err = pcall(module.Build, module, host)
        if not ok then
            UI.ShowError("build " .. key .. ": " .. tostring(err))
            local failure = W.Body(host, "This tab could not be drawn on this client.\n"
                .. tostring(err) .. "\n\nType /ge debug and send the output.", T.color.bad, 11)
            failure:SetPoint("TOPLEFT", 8, -8)
            failure:SetPoint("RIGHT", -8, 0)
        end
        local layout = module.Layout or module.Relayout
        if layout and ok then
            local laidOut, layoutErr = pcall(layout, module)
            if not laidOut then UI.ShowError("layout " .. key .. ": " .. tostring(layoutErr)) end
        end
    end
    host:Hide()
    return host
end

function UI.Show(tabKey)
    if ns.Simple and ns.Store.GetSetting("simpleUI") then
        if ns.Simple then ns.Simple.Toggle(true) end
        return
    end
    if not UI.frame then buildFrame() end
    tabKey = tabKey or ns.Store.GetSetting("lastTab") or "overview"
    if not moduleFor(tabKey) then tabKey = "overview" end
    if not UI.frame then
        ns.Util.print("The window could not be created on this client. Type /ge debug.")
        return
    end

    -- Show the frame before building anything. Widgets built while the frame is hidden can
    -- anchor to a parent that still reports zero size, and a zero-sized scroll frame clips its
    -- whole content away - which looks exactly like an empty page.
    UI.frame:Show()

    pcall(hostFor, tabKey)
    for _, tab in ipairs(UI.TABS) do pcall(hostFor, tab.key) end

    -- Exactly one host visible, whatever happened above.
    for key, host in pairs(UI.hosts) do ns.Util.show(host, key == tabKey) end
    UI.activeKey = tabKey

    pcall(selectTab, tabKey)
    UI.UpdateHeader()
    UI.RequestRelayout()

    -- If the tab that should be visible has no drawing area, the window is not usable on this
    -- client. Say so once and switch to the plain view rather than leaving a black page.
    local host = UI.hosts[tabKey]
    if host and (host:GetWidth() or 0) < 10 then
        if not UI.fallbackNoticed then
            UI.fallbackNoticed = true
            ns.Util.print("The window has no drawing area on this client. Showing the plain view; /ge tabs for details.")
        end
        if ns.Simple then ns.Simple.Toggle(true) end
    end
end

function UI.Hide()
    if UI.frame then UI.frame:Hide() end
end

function UI.Toggle()
    if UI.frame and UI.frame:IsShown() then
        UI.Hide()
    else
        UI.Show()
    end
end

function UI.IsShown()
    return UI.frame ~= nil and UI.frame:IsShown()
end

--- Refreshes only the visible tab. Called from WoW events, never from a timer.
function UI.Refresh()
    if not UI.frame or not UI.frame:IsShown() then return end
    UI.UpdateHeader()
    local module = moduleFor(UI.activeKey)
    if module and module.Refresh then
        local ok, err = pcall(module.Refresh, module)
        if not ok then UI.ShowError("refresh: " .. tostring(err)) end
    end
    if ns.Onboarding then ns.Onboarding.RefreshVisibility() end
end

function UI.ResetPosition()
    if not UI.frame then return end
    UI.frame:ClearAllPoints()
    UI.frame:SetPoint("CENTER")
    -- Keep the size the player chose; only the position is being reset.
    ns.Store.SetSetting("win", {
        point = "CENTER", x = 0, y = 0,
        w = math.floor(UI.frame:GetWidth() or UI.DEFAULT_WIDTH),
        h = math.floor(UI.frame:GetHeight() or UI.DEFAULT_HEIGHT),
    })
end

--- Capability probe. Answers "does this client support what we use" in one command,
--- so a report from a player is actionable instead of a screenshot of a blank window.
function UI.Probe()
    local report = {}
    local function rec(name, ok, detail)
        report[#report + 1] = name .. (ok and "=ok" or "=FAIL") .. (detail and ("[" .. detail .. "]") or "")
    end

    local probeFrame
    rec("createFrame(BackdropTemplate)", pcall(function()
        probeFrame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    end))

    if probeFrame then
        rec("SetBackdrop", pcall(function()
            probeFrame:SetBackdrop({
                bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
                edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
                tile = true, tileSize = 12, edgeSize = 12,
                insets = { left = 3, right = 3, top = 3, bottom = 3 },
            })
            probeFrame:SetBackdropColor(0, 0, 0, 0.5)
            probeFrame:SetBackdropBorderColor(1, 1, 1, 1)
        end))

        local font, size = nil, nil
        if GameFontNormal and GameFontNormal.GetFont then
            local ok, f, s = pcall(GameFontNormal.GetFont, GameFontNormal)
            if ok then font, size = f, s end
        end
        rec("GameFontNormal", font ~= nil, tostring(font) .. "/" .. tostring(size))

        rec("CreateFontString+SetFont", pcall(function()
            local text = probeFrame:CreateFontString(nil, "OVERLAY")
            if font then
                text:SetFont(font, 12, "OUTLINE")
            else
                text:SetFontObject(GameFontNormal)
            end
            text:SetText("probe")
            text:SetWidth(100)
            text:GetStringHeight()
        end))

        rec("CreateTexture(HIGHLIGHT)", pcall(function()
            local hover = probeFrame:CreateTexture(nil, "HIGHLIGHT")
            hover:SetAllPoints()
            hover:SetColorTexture(1, 1, 1, 0.05)
        end))

        rec("ScrollFrame", pcall(function()
            local scroll = CreateFrame("ScrollFrame", nil, probeFrame)
            local content = CreateFrame("Frame", nil, scroll)
            scroll:SetScrollChild(content)
            if scroll.SetClipsChildren then scroll:SetClipsChildren(true) end
            scroll:SetVerticalScroll(0)
            content:SetSize(10, 10)
        end))

        rec("Slider", pcall(function()
            local bar = CreateFrame("Slider", nil, probeFrame, "BackdropTemplate")
            bar:SetOrientation("VERTICAL")
            bar:SetMinMaxValues(0, 0.01)
            local thumb = bar:CreateTexture(nil, "ARTWORK")
            thumb:SetColorTexture(1, 1, 1, 0.2)
            bar:SetThumbTexture(thumb)
        end))

        rec("SetResizeBounds", pcall(function() probeFrame:SetResizeBounds(100, 100, 200, 200) end))
        rec("StartSizing", pcall(function()
            probeFrame:SetMovable(true)
            probeFrame:SetResizable(true)
            probeFrame:StartSizing("BOTTOMRIGHT")
            probeFrame:StopMovingOrSizing()
        end))
        rec("UISpecialFrames", type(UISpecialFrames) == "table")
        rec("GetNumChildren", pcall(function() probeFrame:GetNumChildren() end))
        rec("C_Timer.NewTimer", type(C_Timer) == "table" and type(C_Timer.NewTimer) == "function")
        rec("C_ChatInfo.SendAddonMessage", C_ChatInfo and type(C_ChatInfo.SendAddonMessage) == "function")

        probeFrame:Hide()
    end

    for _, key in ipairs({ "C_AddOns", "C_GuildInfo", "GetAddOnMetadata" }) do
        rec(key, _G[key] ~= nil)
    end
    return report
end

--- Full state dump used by /ge debug.
function UI.DebugText()
    local lines = {}
    lines[#lines + 1] = "GuildEssentials.ERROR " .. tostring(ns.version) .. " | interface " .. tostring(ns.interfaceVersion)
    local frame = UI.frame
    lines[#lines + 1] = "frame: " .. (frame and (frame:IsShown() and "shown" or "hidden") or "NOT CREATED")
    if frame then
        lines[#lines + 1] = string.format("size: %dx%d", math.floor(frame:GetWidth() or -1), math.floor(frame:GetHeight() or -1))
        lines[#lines + 1] = "children: " .. tostring(frame:GetNumChildren())
        lines[#lines + 1] = string.format("header=%s tabBar=%s content=%s footer=%s",
            tostring(frame.header ~= nil), tostring(frame.tabBar ~= nil),
            tostring(frame.content ~= nil), tostring(frame.footer ~= nil))
    end
    local registered = {}
    for key in pairs(ns.Tabs or {}) do registered[#registered + 1] = key end
    table.sort(registered)
    lines[#lines + 1] = "tabs registered: " .. (#registered > 0 and table.concat(registered, ", ") or "none")
    lines[#lines + 1] = "tab buttons: " .. tostring(ns.Util.count(UI.tabButtons)) .. " | active: " .. tostring(UI.activeKey)
    local hosts = {}
    for key, host in pairs(UI.hosts) do
        hosts[#hosts + 1] = key .. (host:IsShown() and "+" or "-")
    end
    table.sort(hosts)
    lines[#lines + 1] = "hosts: " .. (#hosts > 0 and table.concat(hosts, " ") or "none")
    lines[#lines + 1] = "errors: " .. (#UI.errors > 0 and table.concat(UI.errors, " || ") or "none")

    -- Geometry of the visible tab. A tab that builds but shows nothing is almost always a
    -- zero-sized scroll area or a clipped scroll child, and these numbers say which.
    local host = UI.activeKey and UI.hosts[UI.activeKey]
    if host then
        lines[#lines + 1] = string.format("host %s: %dx%d level=%s shown=%s children=%s",
            tostring(UI.activeKey), math.floor(host:GetWidth() or -1), math.floor(host:GetHeight() or -1),
            tostring(host.GetFrameLevel and host:GetFrameLevel()), tostring(host:IsShown()),
            tostring(host.GetNumChildren and host:GetNumChildren()))
        local tab = ns.Tabs and ns.Tabs[UI.activeKey]
        local scroll = tab and tab.scroll
        if scroll then
            lines[#lines + 1] = string.format("scroll: %dx%d | content: %dx%d | offset=%s",
                math.floor(scroll:GetWidth() or -1), math.floor(scroll:GetHeight() or -1),
                math.floor(scroll.content:GetWidth() or -1), math.floor(scroll.content:GetHeight() or -1),
                tostring(scroll.GetVerticalScroll and scroll:GetVerticalScroll()))
            if scroll.content.GetChildren then
                local kids = { scroll.content:GetChildren() }
                lines[#lines + 1] = "content children: " .. tostring(#kids)
                for index = 1, math.min(#kids, 5) do
                    local kid = kids[index]
                    lines[#lines + 1] = string.format("  %d %s %dx%d shown=%s", index,
                        tostring(kid.kind or (kid.GetObjectType and kid:GetObjectType()) or "?"),
                        math.floor(kid:GetWidth() or -1), math.floor(kid:GetHeight() or -1), tostring(kid:IsShown()))
                end
            end
        end
    end
    return table.concat(lines, "\n")
end
