local addonName, ns = ...

--- Recommended addon catalog. Optional addons stay optional: the catalog only explains,
--- links and detects. Nothing here installs, enables or reconfigures another addon.
ns.Tabs = ns.Tabs or {}
local Tab = {}
ns.Tabs.catalog = Tab

local T = ns.Theme
local W = ns.Widgets

function Tab:Build(host)
    self.host = host
    self.query = ""
    -- Never restored from SavedVariables: a filter left over from a previous session silently
    -- hides addons, which reads as "the new entries are missing".
    self.category = "all"
    self.selectedKey = nil

    local title = W.SectionTitle(host, "Recommended addons", nil)
    title:SetPoint("TOPLEFT", 2, 0)

    self.hint = W.Label(host, "Optional. Install what you like, ignore the rest - it never affects your readiness score.",
        T.color.muted, 11)
    self.hint:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    -- Stop before the search field: a long one-line hint used to run underneath it.
    self.hint:SetPoint("RIGHT", self.search, "LEFT", -12, 0)
    self.hint:SetWordWrap(true)

    self.search = W.Search(host, 240, "Search addons", function(text)
        Tab.query = text
        Tab:RefreshList()
    end)
    self.search:SetPoint("TOPRIGHT", 0, -2)

    self.categoryButtons = {}
    for _, category in ipairs(ns.Registry.CATEGORIES) do
        local button = W.Button(host, category.label, 0, function()
            Tab.category = category.key
            ns.Store.SetSetting("catalogCategory", category.key)
            Tab:RefreshList()
        end)
        button:SetHeight(22)
        button.label:SetFontObject(GameFontNormalSmall)
        button.label:SetText(category.label)
        self.categoryButtons[category.key] = button
    end

    self.list = W.List(host, 40)
    self.list.scroll:SetWidth(300)

    -- Its own strip under the list column. Anchored to the host's bottom-right it was drawn over
    -- the detail panel's Ignore button; anchored to the list's bottom it covers nothing.
    self.count = W.Label(host, "", T.color.dim, 10)
    self.count:SetPoint("TOPLEFT", self.list.scroll, "BOTTOMLEFT", 0, -2)

    self.detail = W.Card(host)
    self.detail:SetPoint("TOPLEFT", self.list.scroll, "TOPRIGHT", 10, 0)
    self.detail:SetPoint("BOTTOMRIGHT", 0, 0)

    self.detailScroll = W.Scroll(self.detail)
    self.detailScroll:SetPoint("TOPLEFT", 12, -10)
    self.detailScroll:SetPoint("BOTTOMRIGHT", -12, 40)
    local content = self.detailScroll.content
    self.detailContent = content

    self.dName = W.Label(content, "", T.color.goldBright, 16)
    self.dCategory = W.Label(content, "", T.color.muted, 11)
    self.dSummary = W.Body(content, "", T.color.text, 12)
    self.dWhyTitle = W.Label(content, "Why it helps", T.color.gold, 12)
    self.dWhy = W.Body(content, "", T.color.muted, 12)
    self.dBenefitsTitle = W.Label(content, "What you get", T.color.gold, 12)
    self.dBenefits = W.Body(content, "", T.color.muted, 12)
    self.dOverlapTitle = W.Label(content, "Do not double up", T.color.warn, 12)
    self.dOverlap = W.Body(content, "", T.color.muted, 12)
    self.dInstallTitle = W.Label(content, "How to install", T.color.gold, 12)
    self.dInstall = W.Body(content, "", T.color.muted, 12)
    self.dVerified = W.Body(content, "", T.color.dim, 10)
    self.dVerified:SetWordWrap(true)
    -- The evidence note is a sentence, not a field: it gets its own line so the facts above it
    -- stay scannable instead of running into a wall of text.
    self.dEvidence = W.Body(content, "", T.color.dim, 10)
    self.dEvidence:SetWordWrap(true)

    -- "Copy link", like the Overview rows: the three buttons must fit the detail pane at the
    -- 660px minimum width, where the longer label pushed Ignore on top of Open.
    self.dCopy = W.Button(self.detail, "Copy link", 92, function()
        local entry = ns.Registry.Get(Tab.selectedKey)
        if entry then W.ShowCopyDialog(entry.linkUrl or entry.url, "CurseForge: " .. entry.name) end
    end)
    self.dCopy:SetPoint("BOTTOMLEFT", 12, 10)

    self.dOpen = W.Button(self.detail, "Open", 70, function()
        local entry = ns.Registry.Get(Tab.selectedKey)
        if not entry then return end
        local ok, message = ns.Integrations.Open(entry)
        if not ok then ns.Util.print(message) end
    end)
    self.dOpen:SetPoint("BOTTOMLEFT", self.dCopy, "BOTTOMRIGHT", 6, 0)

    self.dIgnore = W.Button(self.detail, "Ignore", 80, function()
        local entry = ns.Registry.Get(Tab.selectedKey)
        if not entry then return end
        local ignored = not ns.Store.IsIgnored(entry.key)
        ns.Store.SetIgnored(entry.key, ignored)
        ns.Util.print((ignored and "Ignoring " or "Restoring ") .. entry.name .. " in the catalog.")
        Tab:RefreshList()
        Tab:ShowDetail(entry.key)
    end)
    self.dIgnore:SetPoint("BOTTOMRIGHT", self.detail, "BOTTOMRIGHT", -12, 10)

    self.list:SetData({}, function() end, "")
    self:LayoutCategories()
    self:RefreshList()
end

--- Fits the name into the space left of the status pill. The pill width changes with the status
--- text ("Enabled, not loaded" is wider than "Loaded"), so the budget is measured, not guessed.
function Tab:FitRow(row)
    if not row.name or not row.entryName then return end
    -- Rows are anchored to the scroll content, so the scroll width is the budget that is always
    -- known, even before the client has laid the row out for the first time.
    local rowWidth = (self.list and self.list.scroll and self.list.scroll:GetWidth()) or 0
    if rowWidth < 80 then rowWidth = row:GetWidth() or 300 end
    local pillWidth = (row.pill and row.pill:GetWidth()) or 92
    local available = math.max(40, rowWidth - 8 - pillWidth - 22)
    row.name:SetText(ns.Util.FitText(row.name, row.entryName, available))
end

function Tab:FitRows()
    if not self.list then return end
    for _, row in ipairs(self.list.rows) do
        if row:IsShown() then Tab:FitRow(row) end
    end
end

local function buildRow(row, entry)
    if not row.name then
        row.pill = W.StatusPill(row)
        row.pill:SetSize(92, 17)
        row.pill:SetPoint("TOPRIGHT", -6, -10)

        row.name = W.Label(row, "", T.color.text, 12)
        row.name:SetPoint("TOPLEFT", 6, -5)
        row.name:SetPoint("RIGHT", row.pill, "LEFT", -8, 0)
        row.name:SetWordWrap(false)

        row.category = W.Label(row, "", T.color.muted, 10)
        row.category:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -3)
        row.category:SetPoint("RIGHT", row.pill, "LEFT", -8, 0)
        row.category:SetJustifyH("LEFT")

        row.button = CreateFrame("Button", nil, row)
        row.button:SetAllPoints()

        row.line = row:CreateTexture(nil, "ARTWORK")
        row.line:SetPoint("BOTTOMLEFT", 4, 0)
        row.line:SetPoint("BOTTOMRIGHT", -4, 0)
        row.line:SetHeight(1)
        row.line:SetColorTexture(T.Color(T.color.border))
    end

    row.entryName = entry.name
    row.category:SetText(ns.Registry.CategoryLabel(entry.category))

    local resolved = ns.Detect.Get(entry.key)
    local ignored = ns.Store.IsIgnored(entry.key)
    if ignored then
        row.pill:Set("stale", "Ignored")
        row.name:SetTextColor(T.Color(T.color.dim))
    elseif resolved and resolved.installed then
        row.pill:Set(resolved.status, resolved.label)
        row.name:SetTextColor(T.Color(T.color.text))
    else
        row.pill:Set("missing", "Not installed")
        row.name:SetTextColor(T.Color(T.color.text))
    end

    Tab:FitRow(row)

    row.button:SetScript("OnClick", function() Tab:ShowDetail(entry.key) end)
    row.button:SetScript("OnEnter", function()
        row.name:SetTextColor(T.Color(T.color.goldBright))
        GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
        GameTooltip:SetText(entry.name, 0.95, 0.82, 0.48, 1, true)
        GameTooltip:AddLine(entry.tagline, 0.85, 0.84, 0.81, true)
        GameTooltip:AddLine(ns.Registry.CategoryLabel(entry.category), 0.55, 0.55, 0.55, true)
        GameTooltip:Show()
    end)
    row.button:SetScript("OnLeave", function()
        row.name:SetTextColor(T.Color(ignored and T.color.dim or T.color.text))
        GameTooltip:Hide()
    end)
end

function Tab:ShowDetail(key)
    local entry = ns.Registry.Get(key)
    if not entry then return end
    self.selectedKey = key

    local resolved = ns.Detect.Get(key)
    local ignored = ns.Store.IsIgnored(key)

    self.dName:SetText(entry.name)
    self.dCategory:SetText(ns.Registry.CategoryLabel(entry.category)
        .. "  |  " .. (entry.required and "Essential" or "Optional"))

    local statusLine = "Status: " .. (resolved and resolved.label or "not checked")
    if resolved and resolved.version then statusLine = statusLine .. "  |  version " .. resolved.version end
    if resolved and resolved.outdated then
        statusLine = statusLine .. "  |  older than the tested snapshot "
            .. resolved.knownVersion .. " - check CurseForge"
    end
    if resolved and resolved.detectedFolder then
        -- Shown so a player can confirm what was actually found, even when the folder name
        -- differs from the project name.
        statusLine = statusLine .. "  |  detected as " .. resolved.detectedFolder
        if resolved.detectedTitle and resolved.detectedTitle ~= resolved.detectedFolder then
            statusLine = statusLine .. " (" .. resolved.detectedTitle .. ")"
        end
    end
    if entry.job then
        -- The catalog gives every entry exactly one job, so a player can see at a glance that
        -- nothing here duplicates something they already run.
        statusLine = statusLine .. "  |  job: " .. entry.job:gsub("%-", " ")
    end
    if ignored then statusLine = statusLine .. "  |  ignored in this catalog" end
    self.dSummary:SetText(entry.summary .. "\n" .. statusLine)

    self.dWhy:SetText(entry.why)
    local benefits = {}
    for _, benefit in ipairs(entry.benefits or {}) do
        benefits[#benefits + 1] = "- " .. benefit
    end
    self.dBenefits:SetText(table.concat(benefits, "\n"))
    self.dInstall:SetText(entry.install)
    self.dOverlap:SetText(entry.overlap or "")

    local overlapShown = entry.overlap ~= nil
    ns.Util.show(self.dOverlapTitle, overlapShown)
    ns.Util.show(self.dOverlap, overlapShown)

    local verified = entry.verified or {}
    local verifiedText = "CurseForge project " .. tostring(entry.projectId or "unconfirmed")
    if verified.version then verifiedText = verifiedText .. "  |  verified file " .. verified.version end
    if verified.fileId then verifiedText = verifiedText .. " (file " .. tostring(verified.fileId) .. ")" end
    if verified.date then verifiedText = verifiedText .. "  |  checked " .. verified.date end
    self.dVerified:SetText(verifiedText)
    self.dEvidence:SetText(verified.note or "")

    self.dIgnore:SetText(ignored and "Restore" or "Ignore")
    self.dOpen:SetEnabled(resolved and resolved.installed or false)

    self:layoutDetail()
end

function Tab:layoutDetail()
    -- Leave room for the scroll bar in the scroll frame's gutter, not just for the border.
    local width = (self.detailScroll:GetWidth() or 300) - 12
    if width < 80 then width = 300 end

    local y = 0
    local function place(label, gap)
        label:ClearAllPoints()
        label:SetPoint("TOPLEFT", 0, -y)
        label:SetWidth(width)
        y = y + (label:GetStringHeight() or 14) + (gap or 6)
    end

    self.dName:ClearAllPoints()
    self.dName:SetPoint("TOPLEFT", 0, 0)
    y = 22

    place(self.dCategory, 8)
    place(self.dSummary, 10)
    place(self.dWhyTitle, 4)
    place(self.dWhy, 10)
    place(self.dBenefitsTitle, 4)
    place(self.dBenefits, 10)
    if self.dOverlap:IsShown() then
        place(self.dOverlapTitle, 4)
        place(self.dOverlap, 10)
    end
    place(self.dInstallTitle, 4)
    place(self.dInstall, 10)
    place(self.dVerified, 2)
    place(self.dEvidence, 4)

    self.detailScroll:SetContentHeight(y + 8)
end

--- Category chips flow left to right and wrap onto another row when the tab is narrow, so a new
--- category can never clip the last chip. The list starts below the last row.
function Tab:LayoutCategories(width)
    if not self.host then return 0 end
    local hostWidth = width or self.host:GetWidth() or 600
    local gap, rowHeight, top = 4, 26, -44
    local x, row = 0, 0
    for _, category in ipairs(ns.Registry.CATEGORIES) do
        local button = self.categoryButtons[category.key]
        if button then
            -- Measure the label with its real font: a six-pixel-per-character estimate made
            -- "Guild Leadership" wider than its button and the chips overlapped each other.
            local measured = button.label and button.label:GetStringWidth()
            if type(measured) ~= "number" or measured <= 0 then measured = #category.label * 7 end
            local chipWidth = math.max(46, math.ceil(measured) + 22)
            if x > 0 and x + chipWidth > hostWidth then
                x, row = 0, row + 1
            end
            button:ClearAllPoints()
            button:SetSize(chipWidth, 22)
            button:SetPoint("TOPLEFT", x, top - row * rowHeight)
            x = x + chipWidth + gap
        end
    end
    self.categoryRows = row + 1
    if self.list and self.list.scroll then
        local listTop = top - (self.categoryRows - 1) * rowHeight - 26
        self.list.scroll:ClearAllPoints()
        self.list.scroll:SetPoint("TOPLEFT", 0, listTop)
        -- BOTTOMLEFT, not BOTTOM: BOTTOM is the middle of the host's bottom edge, so the second
        -- anchor pulled the list's left edge to the middle of the tab while TOPLEFT held it left.
        self.list.scroll:SetPoint("BOTTOMLEFT", self.host, "BOTTOMLEFT", 0, 16)
    end
    return self.categoryRows
end

function Tab:RefreshList()
    if not self.list then return end

    for key, button in pairs(self.categoryButtons) do
        local active = key == self.category
        button:SetBackdropBorderColor(T.Color(active and T.color.gold or T.color.border))
        button.label:SetTextColor(T.Color(active and T.color.goldBright or T.color.muted))
    end

    local entries = {}
    local recommended = {}
    for _, entry in ipairs(ns.Registry.recommended) do
        recommended[#recommended + 1] = entry
    end
    table.sort(recommended, function(left, right)
        return left.name < right.name
    end)

    for _, entry in ipairs(recommended) do
        local categoryOk = (self.category == "all" or entry.category == self.category)
        if categoryOk and ns.Registry.Matches(entry, self.query) then
            entries[#entries + 1] = entry
        end
    end

    self.list:SetData(entries, buildRow, "No recommended addon matches this search. Try 'All' or a different word.")
    W.AlignPills(self.list.rows)
    self:FitRows()
    if self.count then
        local total = #ns.Registry.recommended
        local filtered = (self.category ~= "all") or (ns.Util.trim(self.query or "") ~= "")
        self.count:SetText(filtered and string.format("Showing %d of %d", #entries, total)
            or string.format("%d optional addons", total))
        self.count:SetTextColor(T.Color(filtered and T.color.warn or T.color.dim))
    end

    local visible = false
    for _, entry in ipairs(entries) do
        if entry.key == self.selectedKey then visible = true end
    end
    if visible then
        self:ShowDetail(self.selectedKey)
    elseif #entries > 0 then
        self:ShowDetail(entries[1].key)
    else
        self.selectedKey = nil
    end
end

function Tab:Focus(key)
    if not key then return end
    self.selectedKey = key
    self.category = "all"
    self:RefreshList()
end

function Tab:Refresh()
    self:RefreshList()
end

function Tab:Relayout()
    self:LayoutCategories()
    self:FitRows()
    if self.detailScroll then self:layoutDetail() end
end
