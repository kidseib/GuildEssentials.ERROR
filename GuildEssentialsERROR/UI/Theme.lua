local addonName, ns = ...

--- Dark charcoal panels with a restrained gold accent, close to the modern client's
--- own windows so the addon does not look foreign next to the default UI.
local T = {}
ns.Theme = T

T.color = {
    bg = { 0.055, 0.055, 0.065, 0.97 },
    panel = { 0.105, 0.105, 0.118, 1 },
    panelAlt = { 0.135, 0.135, 0.150, 1 },
    panelHover = { 0.175, 0.175, 0.195, 1 },
    border = { 0.32, 0.28, 0.20, 1 },
    gold = { 0.84, 0.67, 0.33, 1 },
    goldBright = { 0.96, 0.82, 0.48, 1 },
    text = { 0.93, 0.92, 0.89, 1 },
    muted = { 0.62, 0.61, 0.58, 1 },
    dim = { 0.42, 0.42, 0.44, 1 },
    ok = { 0.42, 0.76, 0.47, 1 },
    warn = { 0.93, 0.73, 0.31, 1 },
    bad = { 0.86, 0.41, 0.37, 1 },
    info = { 0.55, 0.70, 0.92, 1 },
}

T.statusColor = {
    loaded = T.color.ok,
    enabled = T.color.info,
    disabled = T.color.warn,
    missing = T.color.bad,
    incompatible = T.color.bad,
    unknown = T.color.muted,
    ready = T.color.ok,
    incomplete = T.color.warn,
    offline = T.color.muted,
    stale = T.color.muted,
    unverified = T.color.info,
    nodata = T.color.dim,
}

local MEDIA = "Interface\\AddOns\\GuildEssentialsERROR\\Media\\"

function T.Media(file)
    return MEDIA .. file
end

function T.Color(rgb)
    return rgb[1], rgb[2], rgb[3], rgb[4] or 1
end

function T.Panel(frame, layer)
    frame:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true,
        tileSize = 12,
        edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    local color = layer or T.color.panel
    frame:SetBackdropColor(T.Color(color))
    frame:SetBackdropBorderColor(T.Color(T.color.border))
end

--- A 1px separator that follows the modern UI's quiet dividers. Anchored to the TOP edge:
--- "LEFT"/"RIGHT" are the parent's mid-height points, so anchoring there used to drop the rule
--- into the middle of the tab content, where it stayed put while the content scrolled.
function T.Divider(parent, yOffset)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(T.Color(T.color.border))
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, yOffset or 0)
    line:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, yOffset or 0)
    return line
end

function T.StyleText(fontString, color, size)
    local font, baseSize
    if GameFontNormal and GameFontNormal.GetFont then
        font, baseSize = GameFontNormal:GetFont()
    end
    if not font then
        fontString:SetFontObject(GameFontNormal or GameFontHighlight)
    elseif fontString:SetFont(font, size or baseSize or 12, "OUTLINE") == false then
        fontString:SetFontObject(GameFontNormal or GameFontHighlight)
    end
    fontString:SetTextColor(T.Color(color or T.color.text))
end

function T.Shadow(frame)
    if not frame.shadow then
        local shadow = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
        shadow:SetPoint("TOPLEFT", frame, "TOPLEFT", -12, 12)
        shadow:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 12, -12)
        shadow:SetColorTexture(0, 0, 0, 0.45)
        frame.shadow = shadow
    end
end
