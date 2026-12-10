local addonName, ns = ...

--- First launch guide. A dismissible card inside the Overview tab, never a popup that
--- interrupts play. It welcomes the player by name, explains the two tiers of addons and
--- makes the sharing decision explicit before anything is transmitted.
local O = {}
ns.Onboarding = O

local T = ns.Theme
local W = ns.Widgets

local card, shareCheck, body, stepLabels, title, tagline, identity

local STEPS = {
    "1   Essentials: the three addons we use together.",
    "2   Optional: extras you may like, never required.",
    "3   Sharing: readiness only, and only if you allow it.",
}

local function identityText()
    local player = "adventurer"
    if UnitName then
        local ok, name = pcall(UnitName, "player")
        if ok and name then player = name end
    end
    local guild
    if GetGuildInfo then
        local ok, name = pcall(GetGuildInfo, "player")
        if ok and name then guild = name end
    end
    if guild then
        return string.format("Signed in as %s of %s.", player, guild)
    end
    return string.format("Signed in as %s. No guild yet - join one to share readiness.", player)
end

local function layout()
    if not card then return end
    local width = card:GetWidth() or 640
    local textWidth = math.max(280, width - 34)
    body:SetWidth(textWidth)

    local y = 12
    title:SetPoint("TOPLEFT", 16, -y)
    y = y + 22

    tagline:SetPoint("TOPLEFT", 16, -y)
    y = y + 18

    body:SetPoint("TOPLEFT", 16, -y)
    y = y + (body:GetStringHeight() or 30) + 6

    identity:SetPoint("TOPLEFT", 16, -y)
    y = y + 18

    for index, label in ipairs(stepLabels) do
        label:SetPoint("TOPLEFT", 16, -y)
        y = y + 14 + (index == #stepLabels and 8 or 3)
    end

    shareCheck:SetPoint("TOPLEFT", 16, -y)
    y = y + 22

    card.shareHint:SetPoint("TOPLEFT", 42, -y)
    y = y + 16 + 12
    -- The two buttons are anchored to the card's bottom edge. Reserve their band here, or the
    -- last line of text is drawn underneath them.
    y = y + 34

    if math.abs((card:GetHeight() or 0) - y) >= 1 then
        card:SetHeight(y)
    end
    card.layoutY = y
end

function O.CreateCard(parent)
    card = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    card:SetHeight(170)
    T.Panel(card, T.color.panelAlt)

    local accent = card:CreateTexture(nil, "ARTWORK")
    accent:SetPoint("TOPLEFT", 0, 0)
    accent:SetPoint("BOTTOMLEFT", 0, 0)
    accent:SetWidth(3)
    accent:SetColorTexture(T.Color(T.color.gold))

    title = W.Label(card, "Welcome to GuildEssentials.ERROR", T.color.goldBright, 15)
    title:SetPoint("TOPLEFT", 16, -12)

    tagline = W.Label(card, "Glory to the guild.", T.color.gold, 12)
    tagline:SetPoint("TOPLEFT", 16, -34)

    body = W.Body(card,
        "This window checks the three addons our guild runs and explains the optional extras. "
        .. "Nothing is installed for you and nothing is enforced - it is a compass, not a rulebook.",
        T.color.text, 12)
    body:SetPoint("TOPLEFT", 16, -54)
    body:SetWidth(600)
    card.body = body

    identity = W.Label(card, identityText(), T.color.muted, 11)
    identity:SetPoint("TOPLEFT", 16, -84)
    card.identity = identity

    stepLabels = {}
    for index, text in ipairs(STEPS) do
        stepLabels[index] = W.Label(card, text, T.color.muted, 11)
        stepLabels[index]:SetPoint("TOPLEFT", 16, -(104 + index * 14))
    end

    shareCheck = W.Checkbox(card, "Share my addon readiness with guildmates", ns.Store.GetSetting("share"), function(checked)
        ns.Store.SetSetting("share", checked)
        if ns.UI then ns.UI.Refresh() end
    end)
    shareCheck:SetPoint("TOPLEFT", 16, -156)

    local shareHint = W.Label(card, "Only which of the three addons you have and their versions. No character data.", T.color.dim, 10)
    shareHint:SetPoint("TOPLEFT", shareCheck, "BOTTOMLEFT", 26, -2)
    card.shareHint = shareHint

    local dismiss = W.Button(card, "Start here", 92, function() O.Dismiss() end)
    dismiss:SetPoint("BOTTOMRIGHT", -16, 12)
    W.Tooltip(dismiss, "Close the welcome card", { "You can bring it back with /ge welcome." })
    card.dismiss = dismiss

    local readme = W.Button(card, "How it works", 110, function()
        W.ShowCopyDialog(
            "GuildEssentials.ERROR\n\n"
            .. "1. Three essentials arrive with this addon: Profession Master, FDB Loot Rolls and GuildTool.\n"
            .. "2. Recommended addons are listed in the catalog. Install only what you want.\n"
            .. "3. Guild readiness shares which of the three essentials you have loaded and their versions.\n"
            .. "   Nothing else is sent. It is optional and can be switched off in Settings.\n"
            .. "4. Player settings and other addons are never modified.",
            "How GuildEssentials.ERROR works")
    end)
    readme:SetPoint("RIGHT", dismiss, "LEFT", -8, 0)

    card:SetScript("OnSizeChanged", layout)
    layout()

    return card
end

function O.Layout()
    layout()
end

function O.Refresh()
    if shareCheck then shareCheck:SetChecked(ns.Store.GetSetting("share")) end
    if identity then identity:SetText(identityText()) end
    layout()
end

function O.RefreshVisibility()
    if not card then return end
    ns.Util.show(card, not ns.Store.GetSetting("onboarded"))
end

function O.Dismiss()
    ns.Store.SetSetting("onboarded", true)
    if card then card:Hide() end
    local overview = ns.Tabs and ns.Tabs.overview
    if overview and overview.Layout then overview:Layout() end
end

function O.Show()
    if ns.UI then ns.UI.Show("overview") end
end

function O.Replay()
    ns.Store.SetSetting("onboarded", false)
    O.Show()
    if ns.Tabs and ns.Tabs.overview and ns.Tabs.overview.Refresh then
        ns.Tabs.overview:Refresh()
    end
end
