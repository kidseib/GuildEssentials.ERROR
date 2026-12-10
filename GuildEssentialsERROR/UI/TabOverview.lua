local addonName, ns = ...

--- Overview tab: onboarding card, the personal readiness score and the three
--- essential addons, each with a real status, version and a working action.
ns.Tabs = ns.Tabs or {}
local Tab = {}
ns.Tabs.overview = Tab

local T = ns.Theme
local W = ns.Widgets

local ROW_HEIGHT = 54

local function scoreWord(score, total)
    if score >= total then return "All set", T.color.ok end
    if score == 0 then return "Needs setup", T.color.bad end
    return "Almost there", T.color.warn
end

function Tab:Build(host)
    self.host = host

    self.scroll = W.Scroll(host)
    self.scroll:SetAllPoints()
    local content = self.scroll.content
    self.content = content

    self.onboarding = ns.Onboarding.CreateCard(content)

    -- Readiness card
    local card = W.Card(content)
    self.card = card

    local title = W.SectionTitle(card, "Your essentials", T.Media("icon"))
    title:SetPoint("TOPLEFT", 14, -12)
    self.title = title

    local score = W.Label(card, "0/3", T.color.goldBright, 30)
    score:SetPoint("TOPRIGHT", -16, -8)
    self.score = score

    local word = W.Label(card, "Needs setup", T.color.warn, 11)
    word:SetPoint("RIGHT", score, "RIGHT", 0, 0)
    word:SetPoint("TOP", score, "BOTTOM", 0, 2)
    self.word = word

    self.segments = {}
    for index = 1, ns.Registry.REQUIRED_COUNT do
        local segment = card:CreateTexture(nil, "ARTWORK")
        segment:SetHeight(5)
        segment:SetColorTexture(T.Color(T.color.dim))
        self.segments[index] = segment
    end

    self.ROW_HEIGHT = ROW_HEIGHT
    self.rows = {}
    for index = 1, ns.Registry.REQUIRED_COUNT do
        local row = CreateFrame("Frame", nil, card)
        row:SetHeight(54)
        row.bg = row:CreateTexture(nil, "BACKGROUND")
        row.bg:SetAllPoints()
        row.bg:SetColorTexture(1, 1, 1, index % 2 == 0 and 0.02 or 0.0)

        row.pill = W.StatusPill(row)
        row.pill:SetPoint("TOPRIGHT", -12, -4)
        row.pill:SetSize(150, 19)

        row.name = W.Label(row, "", T.color.text, 13)
        row.name:SetPoint("TOPLEFT", 12, -5)
        row.name:SetPoint("RIGHT", row.pill, "LEFT", -8, 0)
        row.name:SetWordWrap(false)

        row.meta = W.Label(row, "", T.color.muted, 11)
        row.meta:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -2)
        row.meta:SetJustifyH("LEFT")

        row.open = W.Button(row, "Open", 70, function()
            local entry = ns.Registry.Get(row.entryKey)
            local ok, message = ns.Integrations.Open(entry)
            if not ok then ns.Util.print(message) end
            Tab:Refresh()
        end)
        row.open:SetHeight(20)
        row.open:SetPoint("TOPRIGHT", -12, -26)

        row.copy = W.Button(row, "Copy link", 76, function()
            local entry = ns.Registry.Get(row.entryKey)
            W.ShowCopyDialog(entry.linkUrl or entry.url, "CurseForge: " .. entry.name)
        end)
        row.copy:SetHeight(20)
        row.copy:SetPoint("RIGHT", row.open, "LEFT", -6, 0)
        -- Bound the meta line by the Copy link button, not the pill: the longer "older than the
        -- version" sentence wraps to a second line, and that line ran under the row's buttons.
        row.meta:SetPoint("RIGHT", row.copy, "LEFT", -8, 0)

        self.rows[index] = row
    end

    -- Sharing note
    self.note = W.Body(content, "", T.color.muted, 12)

    -- Recommended teaser
    local teaser = W.Card(content)
    self.teaser = teaser

    local teaserTitle = W.SectionTitle(teaser, "Worth a look", nil)
    teaserTitle:SetPoint("TOPLEFT", 14, -12)

    self.teaserHint = W.Body(teaser, "Optional extras. Never installed for you, never counted against you.", T.color.muted, 11)

    self.teaserRows = {}
    self.teaserCount = 0
    for index = 1, 3 do
        local row = CreateFrame("Frame", nil, teaser)
        row:SetHeight(42)

        row.name = W.Label(row, "", T.color.text, 12)
        row.name:SetPoint("TOPLEFT", 0, -4)

        row.detail = W.Label(row, "", T.color.muted, 11)
        row.detail:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -2)
        row.detail:SetJustifyH("LEFT")

        row.pill = W.StatusPill(row)
        row.pill:SetSize(124, 18)
        row.pill:SetPoint("TOPRIGHT", -92, -4)
        -- Anchor to the pill instead of a guessed offset: a fixed -160 ran the detail text
        -- underneath the status pill.
        row.detail:SetPoint("RIGHT", row.pill, "LEFT", -8, 0)

        row.info = W.Button(row, "Details", 84, function()
            ns.UI.Show("catalog")
            if ns.Tabs.catalog and ns.Tabs.catalog.Focus then
                ns.Tabs.catalog:Focus(row.entryKey)
            end
        end)
        row.info:SetSize(84, 22)
        row.info:SetPoint("TOPRIGHT", 0, -2)

        self.teaserRows[index] = row
    end

    self.browse = W.Button(teaser, "Browse all recommended addons", 220, function()
        ns.UI.Show("catalog")
    end)
    self.browse:SetPoint("BOTTOMRIGHT", -14, 12)

    self:Layout()
end

function Tab:Layout()
    if not self.card then return end
    local width = self.scroll:GetWidth()
    if not width or width < 50 then width = 700 end
    local inner = width - 8

    local y = 0
    local onboardingShown = self.onboarding and self.onboarding:IsShown()
    if onboardingShown then
        self.onboarding:ClearAllPoints()
        self.onboarding:SetPoint("TOPLEFT", 0, -y)
        self.onboarding:SetPoint("TOPRIGHT", 0, -y)
        if ns.Onboarding.Layout then ns.Onboarding.Layout() end
        y = y + (self.onboarding:GetHeight() or 120) + 10
    end

    self.card:ClearAllPoints()
    self.card:SetPoint("TOPLEFT", 0, -y)
    self.card:SetPoint("TOPRIGHT", 0, -y)
    local cardHeight = 92 + ns.Registry.REQUIRED_COUNT * ROW_HEIGHT + 10
    self.card:SetHeight(cardHeight)

    -- Segments sit under the title, left of the score.
    local segmentWidth = math.max(40, (inner - 250) / ns.Registry.REQUIRED_COUNT - 6)
    for index, segment in ipairs(self.segments) do
        segment:ClearAllPoints()
        segment:SetPoint("TOPLEFT", 16 + (index - 1) * (segmentWidth + 6), -36)
        segment:SetWidth(segmentWidth)
    end

    for index, row in ipairs(self.rows) do
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 8, -(76 + (index - 1) * ROW_HEIGHT))
        row:SetPoint("TOPRIGHT", -8, -(76 + (index - 1) * ROW_HEIGHT))
    end

    y = y + cardHeight + 8

    self.note:ClearAllPoints()
    self.note:SetPoint("TOPLEFT", 0, -y)
    self.note:SetWidth(inner - 10)
    y = y + math.max(30, (self.note:GetStringHeight() or 22) + 8)

    self.teaser:ClearAllPoints()
    self.teaser:SetPoint("TOPLEFT", 0, -y)
    self.teaser:SetPoint("TOPRIGHT", 0, -y)
    local shown = math.max(1, self.teaserCount or 0)
    local teaserHeight = 64 + shown * 42 + 48
    self.teaser:SetHeight(teaserHeight)

    self.teaserHint:ClearAllPoints()
    self.teaserHint:SetPoint("TOPLEFT", 16, -36)
    self.teaserHint:SetWidth(inner - 40)

    for index, row in ipairs(self.teaserRows) do
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 16, -(64 + (index - 1) * 42))
        row:SetPoint("TOPRIGHT", -16, -(64 + (index - 1) * 42))
    end

    y = y + teaserHeight + 12
    self.scroll:SetContentHeight(y)
end

function Tab:Relayout()
    if self.host and self.host:IsShown() then self:Layout() end
end

function Tab:ApplyOnboardingVisibility()
    if not self.onboarding then return end
    local complete = ns.Store.GetSetting("onboarded")
    ns.Util.show(self.onboarding, not complete)
end

function Tab:Refresh()
    if not self.card then return end
    self:ApplyOnboardingVisibility()
    if self.onboarding and not ns.Store.GetSetting("onboarded") then
        ns.Onboarding.Refresh()
    end

    local data = ns.Detect.Snapshot()
    self.score:SetText(ns.Util.formatScore(data.score, data.total))
    local word, rgb = scoreWord(data.score, data.total)
    self.word:SetText(word)
    self.word:SetTextColor(T.Color(rgb))

    for index, segment in ipairs(self.segments) do
        local resolved = data.required[index]
        local color = resolved and resolved.ready and T.color.ok or T.color.dim
        if resolved and (resolved.status == "disabled" or resolved.status == "incompatible") then
            color = T.color.warn
        elseif resolved and resolved.status == "missing" then
            color = T.color.bad
        end
        segment:SetColorTexture(T.Color(color))
    end

    for index, row in ipairs(self.rows) do
        local resolved = data.required[index]
        local entry = ns.Registry.required[index]
        row.entryKey = entry.key
        row.name:SetText(entry.name)

        local meta
        if resolved.ready then
            meta = "Loaded" .. (resolved.version and (" - version " .. resolved.version) or "")
            if ns.Integrations.ApiVersion(entry) then
                meta = meta .. " - API available"
            end
        else
            meta = resolved.hint
        end
        if resolved.outdated then
            meta = meta .. " - older than the version this build was checked against ("
                .. resolved.knownVersion .. "); check CurseForge for updates"
        end
        row.meta:SetText(meta)
        row.pill:Set(resolved.status, resolved.label)
        W.Tooltip(row.pill, entry.name, { entry.tagline, resolved.hint })

        row.open:SetEnabled(resolved.ready or resolved.status == "enabled")
        local command = ns.Integrations.CommandText(entry)
        if command then
            W.Tooltip(row.open, "Open " .. entry.name, { "Uses the addon's own command: " .. command })
        end
    end

    W.AlignPills(self.rows)
    W.AlignPills(self.teaserRows)

    self.note:SetText("Sharing: GuildEssentials.ERROR can tell your guildmates which of these three addons you have loaded and which version. "
        .. "No gear, locations, notes or play times are sent. Turn it off any time in Settings.")

    local shown = 0
    for _, entry in ipairs(ns.Registry.recommended) do
        if not ns.Store.IsIgnored(entry.key) and shown < #self.teaserRows then
            shown = shown + 1
            local row = self.teaserRows[shown]
            local resolved = ns.Detect.Get(entry.key)
            row.entryKey = entry.key
            row:Show()
            row.name:SetText(entry.name)
            row.detail:SetText(ns.Registry.CategoryLabel(entry.category) .. " - " .. entry.tagline)
            row.pill:Set(resolved and (resolved.installed and resolved.status or "missing") or "missing",
                resolved and (resolved.installed and resolved.label or "Not installed") or "Not installed")
        end
    end
    for index = shown + 1, #self.teaserRows do
        self.teaserRows[index]:Hide()
    end
    self.teaserCount = shown

    self:Layout()
end
