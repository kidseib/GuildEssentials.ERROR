local addonName, ns = ...

--- Minimap button: our own frame, positioned on the minimap edge. It does not use secure
--- code, so showing, hiding or dragging it is always allowed.
local M = {}
ns.Minimap = M

local T = ns.Theme

local button = nil
local RADIUS_OFFSET = 6

local function positionFromAngle(angle)
    if not button or not Minimap then return end
    local radius = (Minimap:GetWidth() / 2) + RADIUS_OFFSET
    local x = math.cos(angle) * radius
    local y = math.sin(angle) * radius
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function angleFromCursor()
    local scale = UIParent:GetEffectiveScale() / Minimap:GetEffectiveScale()
    local cursorX, cursorY = GetCursorPosition()
    local centerX, centerY = Minimap:GetCenter()
    return math.atan2((cursorY * scale) - centerY, (cursorX * scale) - centerX)
end

function M.Create()
    if button then return button end

    button = CreateFrame("Button", "GuildEssentialsERRORMinimapButton", Minimap, "BackdropTemplate")
    button:SetSize(28, 28)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel((tonumber(Minimap:GetFrameLevel()) or 0) + 8)
    button:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 8, edgeSize = 6,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    button:SetBackdropColor(0.05, 0.05, 0.06, 1)

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 3, -3)
    icon:SetPoint("BOTTOMRIGHT", -3, 3)
    icon:SetTexture(T.Media("icon"))
    icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
    button.icon = icon

    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetPoint("TOPLEFT", 2, -2)
    highlight:SetPoint("BOTTOMRIGHT", -2, 2)
    highlight:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    highlight:SetBlendMode("ADD")

    if button.RegisterForClicks then
        button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    end
    button:RegisterForDrag("LeftButton")

    button:SetScript("OnClick", function(_, mouse)
        if mouse == "RightButton" then
            ns.UI.Show("settings")
        else
            ns.UI.Toggle()
        end
    end)

    local dragging = false
    button:SetScript("OnDragStart", function(self)
        dragging = true
        self:SetScript("OnUpdate", function()
            local angle = angleFromCursor()
            if angle then positionFromAngle(angle) end
        end)
    end)
    button:SetScript("OnDragStop", function(self)
        dragging = false
        self:SetScript("OnUpdate", nil)
        local angle = angleFromCursor()
        if angle then
            local degrees = math.deg(angle)
            if degrees < 0 then degrees = degrees + 360 end
            ns.Store.SetSetting("minimapAngle", degrees)
            positionFromAngle(angle)
        end
    end)

    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("GuildEssentials.ERROR", 0.95, 0.82, 0.48, 1, true)
        local data = ns.Detect.Snapshot()
        GameTooltip:AddLine(string.format("Essentials %d/%d", data.score, data.total), 0.85, 0.84, 0.81, 1)
        GameTooltip:AddLine("Left click: open  |  Right click: settings", 0.62, 0.61, 0.58, 1)
        GameTooltip:AddLine("Drag to move", 0.62, 0.61, 0.58, 1)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)

    M.Apply()
    return button
end

function M.IsCreated()
    return button ~= nil
end

function M.Apply()
    if not button then return end
    local shown = ns.Store.GetSetting("minimap")
    ns.Util.show(button, shown and true or false)
    local angle = math.rad(ns.Store.GetSetting("minimapAngle") or 210)
    positionFromAngle(angle)
end

function M.Toggle()
    local value = ns.Store.ToggleSetting("minimap")
    M.Apply()
    return value
end
