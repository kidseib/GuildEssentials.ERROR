local addonName, ns = ...

--- Main window shell: header, tab bar, content host, footer. Tabs are built lazily on
--- first open, so the addon costs nothing until a player looks at it.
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

local function moduleFor(key)
    return ns.Tabs and ns.Tabs[key]
end

local function headerText()
    local data = ns.Detect.Snapshot()
    return string.format("Essentials %d/%d", data.score, data.total)
end

function UI.UpdateHeader()
    if not UI.frame then return end
    local data = ns.Detect.Snapshot()
    UI.frame.score:SetText(headerText())
    local status = data.score == data.total and "loaded" or (data.score == 0 and "missing" or "incomplete")
    UI.frame.scorePill:Set(status, headerText())

    local sharing = ns.Store.GetSetting("share") and "sharing on" or "sharing off"
    local installed = 0
    for _, resolved in ipairs(data.recommended) do
        if resolved.installed then installed = installed + 1 end
    end
    UI.frame.footer:SetText(string.format(
        "Optional addons installed: %d/%d  |  %s  |  /ge help",
        installed, #data.recommended, sharing))
end

local function selectTab(key)
    if not UI.frame then return end
    local module = moduleFor(key)
    if not module then return end

    UI.activeKey = key
    ns.Store.SetSetting("lastTab", key)

    for tabKey, host in pairs(UI.hosts) do
        host:SetShown(tabKey == key)
    end
    for tabKey, button in pairs(UI.tabButtons) do
        local active = tabKey == key
        button.underline:SetShown(active)
        button.label:SetTextColor(T.Color(active and T.color.goldBright or T.color.muted))
    end

    if module.Refresh then module:Refresh() end
end

function UI.Select(key)
    if not UI.frame then UI.Show(key) return end
    selectTab(key)
end

local function buildFrame()
    local frame = CreateFrame("Frame", "GuildEssentialsERRORFrame", UIParent, "BackdropTemplate")
    frame:SetSize(UI.DEFAULT_WIDTH, UI.DEFAULT_HEIGHT)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:SetResizable(true)
    if frame.SetResizeBounds then
        frame:SetResizeBounds(UI.MIN_WIDTH, UI.MIN_HEIGHT, UI.MAX_WIDTH, UI.MAX_HEIGHT)
    end
    frame:RegisterForDrag("LeftButton")
    T.Panel(frame, T.color.bg)
    T.Shadow(frame)

    local position = ns.Store.GetSetting("win") or { point = "CENTER", x = 0, y = 0 }
    frame:SetPoint(position.point or "CENTER", UIParent, position.point or "CENTER", position.x or 0, position.y or 0)
    frame:SetScript("OnDragStart", function(self)
        self:StartMoving()
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, _, x, y = self:GetPoint()
        ns.Store.SetSetting("win", { point = point or "CENTER", x = math.floor(x or 0), y = math.floor(y or 0) })
    end)

    -- Header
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

    local close = W.Button(header, "x", 24, function() UI.Hide() end)
    close:SetPoint("TOPRIGHT", 0, 0)
    close:SetSize(24, 22)
    frame.close = close

    T.Divider(frame, -58)

    -- Tab bar
    local tabBar = CreateFrame("Frame", nil, frame)
    tabBar:SetPoint("TOPLEFT", 14, -62)
    tabBar:SetPoint("TOPRIGHT", -14, -62)
    tabBar:SetHeight(30)
    frame.tabBar = tabBar

    local previous
    for _, tab in ipairs(UI.TABS) do
        local button = CreateFrame("Frame", nil, tabBar)
        button:SetSize(150, 28)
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
        UI.tabButtons[tab.key] = button
        previous = button
    end

    T.Divider(frame, -94)

    -- Content host
    local content = CreateFrame("Frame", nil, frame)
    content:SetPoint("TOPLEFT", 14, -100)
    content:SetPoint("BOTTOMRIGHT", -14, 30)
    frame.content = content

    local grip = CreateFrame("Frame", nil, frame)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", -2, 2)
    grip:EnableMouse(true)
    local gripTexture = grip:CreateTexture(nil, "ARTWORK")
    gripTexture:SetAllPoints()
    gripTexture:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetScript("OnMouseDown", function()
        frame:StartSizing("BOTTOMRIGHT")
    end)
    grip:SetScript("OnMouseUp", function()
        frame:StopMovingOrSizing()
        local point, _, _, x, y = frame:GetPoint()
        ns.Store.SetSetting("win", { point = point or "CENTER", x = math.floor(x or 0), y = math.floor(y or 0) })
    end)

    local footer = W.Label(frame, "", T.color.dim, 11)
    footer:SetPoint("BOTTOMLEFT", 16, 10)
    frame.footer = footer

    frame:SetScript("OnSizeChanged", function()
        local active = moduleFor(UI.activeKey)
        if active and active.Relayout then active:Relayout() end
    end)

    table.insert(UISpecialFrames, "GuildEssentialsERRORFrame")
    UI.frame = frame
end

local function hostFor(key)
    local host = UI.hosts[key]
    if host then return host end
    host = CreateFrame("Frame", nil, UI.frame.content)
    host:SetAllPoints()
    UI.hosts[key] = host
    local module = moduleFor(key)
    if module and module.Build then module:Build(host) end
    host:Hide()
    return host
end

function UI.Show(tabKey)
    if not UI.frame then buildFrame() end
    tabKey = tabKey or ns.Store.GetSetting("lastTab") or "overview"
    if not moduleFor(tabKey) then tabKey = "overview" end

    hostFor(tabKey)
    UI.frame:Show()
    selectTab(tabKey)
    UI.UpdateHeader()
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
    if module and module.Refresh then module:Refresh() end
    if ns.Onboarding then ns.Onboarding.RefreshVisibility() end
end

function UI.ResetPosition()
    if not UI.frame then return end
    UI.frame:ClearAllPoints()
    UI.frame:SetPoint("CENTER")
    ns.Store.SetSetting("win", { point = "CENTER", x = 0, y = 0 })
end
