local addonName, ns = ...

local W = {}
ns.Widgets = W

local T = ns.Theme

local function colorText(fontString, rgb)
    fontString:SetTextColor(T.Color(rgb))
end
W.ColorText = colorText

--- Standard button. Flat, dark, with a gold border on hover, so it reads as a tool
--- rather than a Blizzard action button.
function W.Button(parent, text, width, onClick)
    local button = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    button:SetSize(width or 120, 24)
    button:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 8, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    button:SetBackdropColor(T.Color(T.color.panelAlt))
    button:SetBackdropBorderColor(T.Color(T.color.border))

    local label = button:CreateFontString(nil, "OVERLAY")
    label:SetPoint("CENTER", 0, 0)
    T.StyleText(label, T.color.text)
    label:SetText(text or "")
    button.label = label

    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 1, 1, 0.05)

    button:EnableMouse(true)
    button:SetScript("OnMouseDown", function(self)
        self.label:SetPoint("CENTER", 0, -1)
    end)
    button:SetScript("OnEnter", function(self)
        if self.enabled == false then return end
        self:SetBackdropBorderColor(T.Color(T.color.gold))
        self.label:SetTextColor(T.Color(T.color.goldBright))
    end)
    button:SetScript("OnLeave", function(self)
        self:SetBackdropBorderColor(T.Color(T.color.border))
        if self.enabled ~= false then self.label:SetTextColor(T.Color(T.color.text)) end
    end)
    button:SetScript("OnMouseUp", function(self, mouse)
        self.label:SetPoint("CENTER", 0, 0)
        if mouse == "LeftButton" and self.enabled ~= false and onClick then onClick(self) end
    end)

    function button:SetEnabled(enabled)
        self.enabled = enabled and true or false
        if enabled then
            self.label:SetTextColor(T.Color(T.color.text))
            self:SetAlpha(1)
        else
            self.label:SetTextColor(T.Color(T.color.dim))
            self:SetAlpha(0.6)
        end
    end

    function button:SetText(value)
        self.label:SetText(value or "")
    end

    return button
end

function W.Label(parent, text, rgb, size, justify)
    local label = parent:CreateFontString(nil, "OVERLAY")
    T.StyleText(label, rgb or T.color.text, size)
    label:SetJustifyH(justify or "LEFT")
    label:SetText(text or "")
    return label
end

--- Wrapping body text. Call :SetWidth in the parent layout.
function W.Body(parent, text, rgb, size)
    local label = parent:CreateFontString(nil, "OVERLAY")
    T.StyleText(label, rgb or T.color.muted, size)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(true)
    label:SetText(text or "")
    return label
end

--- Coloured dot plus text. Colour never carries the message on its own: the text
--- always names the state, so the UI works for colour blind players too.
function W.StatusPill(parent)
    local pill = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    pill:SetSize(132, 20)
    pill:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 8, edgeSize = 8,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    pill:SetBackdropColor(T.Color(T.color.panelAlt))
    pill:SetBackdropBorderColor(T.Color(T.color.border))

    pill.dot = pill:CreateTexture(nil, "ARTWORK")
    pill.dot:SetSize(7, 7)
    pill.dot:SetPoint("LEFT", 7, 0)

    pill.label = W.Label(pill, "", T.color.text, 11)
    pill.label:SetPoint("LEFT", pill.dot, "RIGHT", 5, 0)
    pill.label:SetPoint("RIGHT", -4, 0)
    pill.label:SetJustifyH("LEFT")

    --- Grows to fit its label so a status such as "Enabled, not loaded" stays on one line.
    function pill:Fit()
        local width = self.label:GetStringWidth()
        if type(width) ~= "number" or width <= 0 then width = #(self.label:GetText() or "") * 6 end
        self:SetWidth(math.max(52, math.ceil(width) + 24))
    end

    function pill:Set(status, text)
        local rgb = T.statusColor[status] or T.color.muted
        self.dot:SetColorTexture(T.Color(rgb))
        self.label:SetText(text or status or "")
        self.label:SetTextColor(T.Color(rgb))
        self:Fit()
    end

    return pill
end

function W.Card(parent)
    local card = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    T.Panel(card, T.color.panel)
    return card
end

--- Scroll area with a slim custom scrollbar and mouse wheel support.
function W.Scroll(parent)
    local scroll = CreateFrame("ScrollFrame", nil, parent)
    scroll:EnableMouseWheel(true)
    -- A zero-sized scroll frame clips its whole scroll child away, which looks like an empty
    -- tab. Size it from the parent immediately instead of waiting for OnSizeChanged.
    if (scroll:GetWidth() or 0) < 10 or (scroll:GetHeight() or 0) < 10 then
        local width, height = parent:GetWidth() or 0, parent:GetHeight() or 0
        if width > 1 and height > 1 then
            scroll:SetSize(width, height)
        end
    end
    if scroll.SetClipsChildren then scroll:SetClipsChildren(true) end

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(1, 1)
    scroll:SetScrollChild(content)

    local bar = CreateFrame("Slider", nil, scroll, "BackdropTemplate")
    bar:SetOrientation("VERTICAL")
    bar:SetWidth(6)
    bar:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 0, 0)
    bar:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", 0, 0)
    bar:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground" })
    bar:SetBackdropColor(0, 0, 0, 0.35)
    local thumb = bar:CreateTexture(nil, "ARTWORK")
    thumb:SetColorTexture(T.Color(T.color.border))
    bar:SetThumbTexture(thumb)

    bar:SetValueStep(1)
    bar:SetObeyStepOnDrag(true)
    bar:SetMinMaxValues(0, 0)
    bar:SetScript("OnValueChanged", function(self, value)
        scroll:SetVerticalScroll(value)
    end)

    scroll.bar = bar
    scroll.content = content

    local function clampScroll()
        local viewHeight = scroll:GetHeight() or 0
        local contentHeight = content:GetHeight() or 0
        local maxScroll = math.max(0, contentHeight - viewHeight)
        local current = scroll:GetVerticalScroll() or 0
        if current > maxScroll then current = maxScroll end
        if current < 0 then current = 0 end
        scroll:SetVerticalScroll(current)
        bar:SetMinMaxValues(0, math.max(0.01, maxScroll))
        bar:SetValue(current)
        if maxScroll < 1 then bar:Hide() else bar:Show() end
    end
    scroll.clampScroll = clampScroll

    scroll:SetScript("OnMouseWheel", function(self, delta)
        local step = 40 * (delta or 0)
        local value = (self:GetVerticalScroll() or 0) - step
        if value < 0 then value = 0 end
        self:SetVerticalScroll(value)
        clampScroll()
    end)

    scroll:SetScript("OnSizeChanged", function()
        content:SetWidth(math.max(1, (scroll:GetWidth() or 1) - 8))
        clampScroll()
    end)

    function scroll:SetContentHeight(height)
        content:SetHeight(math.max(1, height))
        content:SetWidth(math.max(1, (self:GetWidth() or 1) - 8))
        clampScroll()
    end

    function scroll:ScrollToTop()
        self:SetVerticalScroll(0)
        bar:SetValue(0)
    end

    return scroll
end

--- Makes every pill in a list share the widest fitted width, so the status column lines up
--- instead of stepping in and out with each label. Returns the shared width.
function W.AlignPills(rows)
    local widest = 0
    for _, row in ipairs(rows or {}) do
        if row.pill and row:IsShown() then
            widest = math.max(widest, row.pill:GetWidth() or 0)
        end
    end
    if widest <= 0 then return 0 end
    for _, row in ipairs(rows or {}) do
        if row.pill and row:IsShown() then row.pill:SetWidth(widest) end
    end
    return widest
end

--- Row list built on a scroll area, with pooled rows so refreshes do not leak frames.
function W.List(parent, rowHeight)
    local list = {}
    list.rowHeight = rowHeight or 34
    list.rows = {}
    list.count = 0

    list.scroll = W.Scroll(parent)
    list.content = list.scroll.content

    list.empty = W.Body(list.content, "", T.color.muted, 12)
    list.empty:SetPoint("TOPLEFT", 8, -12)
    list.empty:SetPoint("RIGHT", -8, 0)
    list.empty:Hide()

    function list:Row(position)
        local row = self.rows[position]
        if row then return row end
        row = CreateFrame("Frame", nil, self.content)
        row:SetHeight(self.rowHeight)
        row:SetPoint("TOPLEFT", self.content, "TOPLEFT", 0, -(position - 1) * self.rowHeight)
        row:SetPoint("TOPRIGHT", self.content, "TOPRIGHT", 0, -(position - 1) * self.rowHeight)
        local hover = row:CreateTexture(nil, "HIGHLIGHT")
        hover:SetAllPoints()
        hover:SetColorTexture(1, 1, 1, 0.035)
        self.rows[position] = row
        return row
    end

    --- data: array of entries, build(row, entry, position) fills a row.
    function list:SetData(data, build, emptyText)
        self.count = #data
        for position = 1, #data do
            local row = self:Row(position)
            row:Show()
            build(row, data[position], position)
        end
        for position = #data + 1, #self.rows do
            self.rows[position]:Hide()
        end
        if #data == 0 then
            self.empty:SetText(emptyText or "Nothing to show.")
            self.empty:Show()
        else
            self.empty:Hide()
        end
        self.scroll:SetContentHeight(#data * self.rowHeight + 8)
        self.scroll:ScrollToTop()
    end

    function list:Refresh()
        self.scroll:SetContentHeight(self.count * self.rowHeight + 8)
    end

    return list
end

--- Search field with a 0.2s debounce so typing does not rebuild the list per keystroke.
function W.Search(parent, width, placeholder, onChanged)
    local box = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    box:SetSize(width or 240, 26)
    box:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 8, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    box:SetBackdropColor(0.03, 0.03, 0.04, 1)
    box:SetBackdropBorderColor(T.Color(T.color.border))

    local icon = box:CreateTexture(nil, "ARTWORK")
    icon:SetSize(14, 14)
    icon:SetPoint("LEFT", 7, 0)
    icon:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
    icon:SetDesaturated(true)
    icon:SetVertexColor(T.Color(T.color.muted))

    local edit = CreateFrame("EditBox", nil, box)
    edit:SetHeight(18)
    edit:SetPoint("LEFT", icon, "RIGHT", 5, 0)
    edit:SetPoint("RIGHT", -6, 0)
    edit:SetAutoFocus(false)
    edit:SetFontObject(ChatFontNormal)
    edit:SetTextColor(T.Color(T.color.text))
    edit:SetMaxLetters(40)
    box.edit = edit

    local hint = W.Label(box, placeholder or "Search", T.color.dim, 12)
    hint:SetPoint("LEFT", edit, "LEFT", 2, 0)
    box.hint = hint

    local pending
    local function fire()
        if pending then pending:Cancel() end
        pending = C_Timer.NewTimer(0.2, function()
            pending = nil
            if onChanged then onChanged(box:GetText()) end
        end)
    end

    edit:SetScript("OnTextChanged", function(self)
        local text = self:GetText() or ""
        if text == "" then hint:Show() else hint:Hide() end
        fire()
    end)
    edit:SetScript("OnEscapePressed", function(self)
        self:SetText("")
        self:ClearFocus()
    end)
    edit:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

    function box:GetText()
        return self.edit:GetText() or ""
    end

    function box:SetText(value)
        self.edit:SetText(value or "")
        if (value or "") == "" then self.hint:Show() else self.hint:Hide() end
    end

    function box:ClearFocus()
        self.edit:ClearFocus()
    end

    return box
end

function W.Checkbox(parent, label, checked, onClick)
    local box = CreateFrame("Frame", nil, parent)
    box:SetSize(20, 20)

    local button = CreateFrame("Button", nil, box, "BackdropTemplate")
    button:SetSize(18, 18)
    button:SetPoint("LEFT", 0, 0)
    button:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 8, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    button:SetBackdropColor(0.03, 0.03, 0.04, 1)
    button:SetBackdropBorderColor(T.Color(T.color.border))

    -- A solid fill instead of the Blizzard checkmark texture: that file is not in every client,
    -- and a missing texture makes the box look like it never responds.
    local check = button:CreateTexture(nil, "ARTWORK")
    check:SetSize(10, 10)
    check:SetPoint("CENTER")
    check:SetColorTexture(T.Color(T.color.goldBright))
    box.check = check
    box.button = button

    local text = W.Label(box, label, T.color.text, 12)
    text:SetPoint("LEFT", button, "RIGHT", 6, 0)
    box.label = text
    box.text = label

    function box:SetChecked(value)
        self.checked = value and true or false
        ns.Util.show(check, self.checked)
        button:SetBackdropBorderColor(T.Color(self.checked and T.color.gold or T.color.border))
        -- Text as well as the fill: if a client cannot draw the fill, the state is still legible.
        text:SetText((self.checked and "[x] " or "[ ] ") .. tostring(self.text or ""))
    end

    box:SetChecked(checked)

    button:SetScript("OnClick", function()
        box:SetChecked(not box.checked)
        if onClick then onClick(box.checked) end
    end)
    button:SetScript("OnEnter", function() button:SetBackdropBorderColor(T.Color(T.color.goldBright)) end)
    button:SetScript("OnLeave", function()
        button:SetBackdropBorderColor(T.Color(box.checked and T.color.gold or T.color.border))
    end)

    return box
end

function W.Tooltip(frame, title, lines)
    frame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title, 0.95, 0.82, 0.48, 1, true)
        for _, line in ipairs(lines or {}) do
            GameTooltip:AddLine(line, 0.85, 0.84, 0.81, true)
        end
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
end

--- Modal with a preselected, copyable string. The client has no clipboard API, so we
--- select the text and tell the player to press Ctrl+C.
local copyDialog

local function buildCopyDialog(text, title)
    if not copyDialog then
        local dialog = CreateFrame("Frame", "GuildEssentialsERRORCopyDialog", UIParent, "BackdropTemplate")
        dialog:SetSize(520, 170)
        dialog:SetPoint("CENTER")
        dialog:SetFrameStrata("FULLSCREEN_DIALOG")
        dialog:EnableMouse(true)
        dialog:SetMovable(true)
        dialog:RegisterForDrag("LeftButton")
        dialog:SetScript("OnDragStart", dialog.StartMoving)
        dialog:SetScript("OnDragStop", dialog.StopMovingOrSizing)
        T.Panel(dialog, T.color.bg)
        T.Shadow(dialog)

        dialog.title = W.Label(dialog, "Copy link", T.color.goldBright, 14)
        dialog.title:SetPoint("TOPLEFT", 16, -14)

        dialog.hint = W.Body(dialog, "The text is selected. Press Ctrl+C to copy, then Esc to close.", T.color.muted, 12)
        dialog.hint:SetPoint("TOPLEFT", dialog.title, "BOTTOMLEFT", 0, -8)
        dialog.hint:SetWidth(470)

        local box = CreateFrame("Frame", nil, dialog, "BackdropTemplate")
        box:SetPoint("TOPLEFT", dialog.hint, "BOTTOMLEFT", 0, -8)
        box:SetSize(470, 58)
        box:SetBackdrop({
            bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 8, edgeSize = 10,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        box:SetBackdropColor(0.03, 0.03, 0.04, 1)
        box:SetBackdropBorderColor(T.Color(T.color.border))

        local edit = CreateFrame("EditBox", nil, box)
        edit:SetPoint("TOPLEFT", 6, -6)
        edit:SetPoint("BOTTOMRIGHT", -6, 6)
        if edit.SetMultiLine then edit:SetMultiLine(true) end
        if edit.SetAutoFocus then edit:SetAutoFocus(false) end
        local styled = false
        if ChatFontNormal then
            styled = pcall(edit.SetFontObject, edit, ChatFontNormal)
        end
        if not styled then
            T.StyleText(edit, T.color.text, 12)
        end
        edit:SetTextColor(T.Color(T.color.text))
        edit:SetScript("OnEscapePressed", function() dialog:Hide() end)
        dialog.edit = edit

        local close = W.Button(dialog, "Close", 90, function() dialog:Hide() end)
        close:SetPoint("BOTTOMRIGHT", -16, 14)
        dialog:SetScript("OnShow", function(self)
            if self.edit.SetFocus then self.edit:SetFocus() end
            if self.edit.HighlightText then self.edit:HighlightText() end
        end)

        table.insert(UISpecialFrames, "GuildEssentialsERRORCopyDialog")
        copyDialog = dialog
    end

    copyDialog.title:SetText(title or "Copy link")
    copyDialog.edit:SetText(text or "")
    copyDialog:Show()
    if copyDialog.Raise then copyDialog:Raise() end
    if copyDialog.edit.SetFocus then copyDialog.edit:SetFocus() end
    if copyDialog.edit.HighlightText then copyDialog.edit:HighlightText() end
    return copyDialog
end

--- Some clients refuse the EditBox or the dialog; the link is still printed to chat so a
--- player is never left with a button that appears to do nothing.
function W.ShowCopyDialog(text, title)
    local ok, err = pcall(buildCopyDialog, text, title)
    if not ok then
        ns.Util.print("|cffff6060Copy window unavailable|r: " .. tostring(err))
        ns.Util.print((title or "Link") .. ": " .. tostring(text))
    end
end

--- Small section header with an optional icon.
function W.SectionTitle(parent, text, icon)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetHeight(20)
    local label = W.Label(holder, text, T.color.goldBright, 13)
    label:SetPoint("LEFT", 0, 0)
    holder.label = label
    if icon then
        local texture = holder:CreateTexture(nil, "ARTWORK")
        texture:SetSize(16, 16)
        texture:SetPoint("LEFT", label, "RIGHT", 6, 0)
        texture:SetTexture(icon)
        texture:SetDesaturated(true)
        texture:SetVertexColor(T.Color(T.color.gold))
    end
    return holder
end
