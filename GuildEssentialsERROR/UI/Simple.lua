local addonName, ns = ...

--- A deliberately plain view: one frame, one block of text, no scroll frames, no cards and no
--- templates. If a client draws the tabbed window badly, /ge simple still shows every fact the
--- addon knows. This is the fallback that cannot fail silently.
local S = {}
ns.Simple = S

local T = ns.Theme

local function setFont(fontString, size)
    local font
    if GameFontNormal and GameFontNormal.GetFont then
        font = GameFontNormal:GetFont()
    end
    if font then
        if fontString:SetFont(font, size, "OUTLINE") == false then
            fontString:SetFontObject(GameFontNormal)
        end
    elseif GameFontNormal then
        fontString:SetFontObject(GameFontNormal)
    end
    fontString:SetTextColor(T.Color(T.color.text))
end

function S.Build()
    if S.frame then return S.frame end
    local frame = CreateFrame("Frame", "GuildEssentialsERRORSimple", UIParent)
    frame:SetSize(620, 470)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)

    local bg = frame:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(T.Color(T.color.bg))

    local border = frame:CreateTexture(nil, "BORDER")
    border:SetPoint("TOPLEFT", -1, 1)
    border:SetPoint("BOTTOMRIGHT", 1, -1)
    border:SetColorTexture(T.Color(T.color.border))

    local text = frame:CreateFontString(nil, "ARTWORK")
    text:SetPoint("TOPLEFT", 14, -14)
    text:SetPoint("BOTTOMRIGHT", -14, 14)
    text:SetJustifyH("LEFT")
    text:SetJustifyV("TOP")
    setFont(text, 11)

    frame.text = text
    frame:SetScript("OnMouseDown", function(_, button)
        if button == "RightButton" then S.Toggle(false) end
    end)
    S.frame = frame
    return frame
end

local function line(state, name, detail)
    local tag = state == "ok" and "[ok] " or (state == "warn" and "[!]  " or "[ ]  ")
    return tag .. name .. (detail and (" - " .. detail) or "")
end

--- Everything the addon knows, as text. Bounded so it always fits without scrolling.
function S.Text()
    local data = ns.Detect.Snapshot()
    local guildName = ns.Guild and ns.Guild.Current() or nil
    local lines = {
        "GuildEssentials.ERROR " .. tostring(ns.version or "?"),
        "Guild: " .. tostring(guildName or "none") ..
            "   Essentials: " .. data.score .. "/" .. data.total,
        "",
        "ESSENTIALS",
    }
    for _, resolved in ipairs(data.required) do
        local state = resolved.ready and "ok" or (resolved.installed and "warn" or "none")
        local detail = resolved.ready and resolved.version or resolved.label
        lines[#lines + 1] = line(state, resolved.entryName, detail)
    end

    local installed, outdated = 0, {}
    for _, resolved in ipairs(data.recommended) do
        if resolved.installed then
            installed = installed + 1
            if resolved.outdated then
                outdated[#outdated + 1] = resolved.entryName .. " " .. tostring(resolved.version)
            end
        end
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = string.format("OPTIONAL: %d of %d installed", installed, #data.recommended)
    if #outdated > 0 then
        lines[#lines + 1] = "Outdated: " .. table.concat(outdated, ", ", 1, math.min(#outdated, 4))
    end

    lines[#lines + 1] = ""
    lines[#lines + 1] = "GUILD READINESS"
    local members, count = {}, 0
    for _, record in pairs(ns.Store.GetMembers()) do
        local state = ns.Comms.MemberState(record)
        if state then
            members[#members + 1] = { name = record.name, score = record.score or 0, state = state }
        end
    end
    table.sort(members, function(left, right) return (left.name or "") < (right.name or "") end)
    for index, member in ipairs(members) do
        if index > 12 then
            lines[#lines + 1] = "... and " .. (#members - 12) .. " more"
            break
        end
        lines[#lines + 1] = string.format("%s %d/3 (%s)", member.name, member.score, member.state)
        count = count + 1
    end
    if #members == 0 then
        lines[#lines + 1] = "No reports yet. Guildmates with this addon share readiness on login."
    end

    lines[#lines + 1] = ""
    lines[#lines + 1] = "/ge opens the full window  |  right-click this text to close"
    return table.concat(lines, "\n")
end

function S.Refresh()
    if not S.frame then return end
    S.frame.text:SetText(S.Text())
end

function S.Toggle(force)
    local wanted = force
    if wanted == nil then wanted = not ns.Store.GetSetting("simpleUI") end
    ns.Store.SetSetting("simpleUI", wanted and true or false)
    if wanted then
        if ns.UI and ns.UI.frame then ns.UI.frame:Hide() end
        S.Build():Show()
        S.Refresh()
        ns.Util.print("Plain view on. /ge simple returns to the full window.")
    else
        if S.frame then S.frame:Hide() end
        ns.Util.print("Plain view off.")
        if ns.UI then ns.UI.Show(ns.Store.GetSetting("lastTab") or "overview") end
    end
end
