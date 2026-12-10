local addonName, ns = ...

--- Guild readiness tab: only members who actually shared are listed. A member without
--- this addon, or with sharing switched off, simply does not appear - it is never
--- reported as "missing addons".
ns.Tabs = ns.Tabs or {}
local Tab = {}
ns.Tabs.readiness = Tab

local T = ns.Theme
local W = ns.Widgets

local STATE_ORDER = { ready = 1, incomplete = 2, stale = 3, offline = 4, unverified = 5, nodata = 6 }
local STATE_LABEL = {
    ready = "Ready",
    incomplete = "Incomplete",
    stale = "Stale",
    offline = "Offline",
    unverified = "Unverified",
    nodata = "No data",
}

local PRIVACY = "Guildmates without this addon are not listed here, and nobody is ever marked as missing addons for not taking part. "
    .. "Sharing is opt-out in Settings and sends a fixed record only: three statuses and three version numbers."

local function isOfficer()
    return ns.Util.isOfficer()
end

function Tab:Build(host)
    self.host = host
    self.query = ""

    local title = W.SectionTitle(host, "Guild readiness", nil)
    title:SetPoint("TOPLEFT", 2, 0)
    self.title = title

    self.summary = W.Label(host, "", T.color.muted, 11)
    self.summary:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)

    self.officer = W.Label(host, "", T.color.info, 11)
    self.officer:SetPoint("TOPLEFT", self.summary, "BOTTOMLEFT", 0, -3)
    self.officer:Hide()

    self.share = W.Checkbox(host, "Share mine", ns.Store.GetSetting("share"), function(checked)
        ns.Store.SetSetting("share", checked)
        Tab:Refresh()
        if ns.UI then ns.UI.UpdateHeader() end
    end)
    -- Far enough left that the whole "[x] Share mine" label ends before the Refresh button: the
    -- label grows to the right of its 18px box, and at -110 it was drawn under Refresh.
    self.share:SetPoint("TOPRIGHT", -200, -2)
    W.Tooltip(self.share, "Share your readiness",
        { "Sends which of the three essentials you have loaded, and their versions.",
          "Nothing else leaves your client. Turn it off to stop sharing entirely." })

    self.refresh = W.Button(host, "Refresh", 96, function()
        local sent = ns.Comms.SendHello()
        if sent then
            Tab:BeginWaiting()
        elseif not ns.Store.GetSetting("share") then
            ns.Util.print("Sharing is off. Enable 'Share mine' to take part.")
        elseif not (IsInGuild and IsInGuild()) then
            ns.Util.print("You are not in a guild.")
        elseif InCombatLockdown and InCombatLockdown() then
            ns.Util.print("Not during combat - the request will be sent when combat ends.")
        else
            ns.Util.print("Just a moment - requests are rate limited to protect the guild channel.")
        end
    end)
    self.refresh:SetPoint("TOPRIGHT", 0, -2)

    self.search = W.Search(host, 260, "Search guildmates", function(text)
        Tab.query = text
        Tab:Refresh()
    end)
    self.search:SetPoint("TOPLEFT", 0, -64)
    self.search:SetSize(260, 26)

    -- The audit lists the whole roster, not just the members who answered. Off by default: the
    -- readiness list is the tab's normal view, and this one names people who did not reply.
    self.whole = W.Checkbox(host, "Whole guild", ns.Store.GetSetting("audit"), function(checked)
        ns.Store.SetSetting("audit", checked)
        if checked then ns.Audit.Refresh(true) end
        Tab:Refresh()
    end)
    -- Anchored like "Share mine" above it: the checkbox frame is 20px and its label grows to the
    -- right, so right-anchoring at 0 would push the label off the window edge.
    self.whole:SetPoint("TOPRIGHT", -110, -66)
    W.Tooltip(self.whole, "Whole guild audit",
        { "Lists every guildmate, including the ones who did not answer.",
          "No data means the addon is not installed, sharing is off, or they have not logged in since the request.",
          "Nobody is marked as missing addons for not taking part." })

    -- Shown while the request is in flight, so the answer does not have to be a chat message.
    self.waiting = W.Label(host, "", T.color.gold, 11)
    self.waiting:SetPoint("TOPLEFT", self.search, "TOPRIGHT", 12, -7)
    -- Stop before the right-hand column, whatever the window width is.
    self.waiting:SetPoint("RIGHT", self.whole, "LEFT", -8, 0)
    self.waiting:Hide()

    self.privacy = W.Body(host, PRIVACY, T.color.dim, 11)
    self.privacy:SetPoint("TOPLEFT", self.search, "BOTTOMLEFT", 0, -8)

    self.list = W.List(host, 42)
    self.list.scroll:SetPoint("TOPLEFT", self.privacy, "BOTTOMLEFT", 0, -8)
    self.list.scroll:SetPoint("BOTTOMRIGHT", 0, 0)

    -- Shown instead of the roster when this player is not in the guild the addon belongs to.
    self.lockCard = W.Card(host)
    self.lockCard:SetPoint("TOPLEFT", 0, 0)
    self.lockCard:SetPoint("TOPRIGHT", 0, 0)
    self.lockCard:SetHeight(150)
    self.lockCard:Hide()

    self.lockTitle = W.Label(self.lockCard, "Guild readiness is off", T.color.goldBright, 14)
    self.lockTitle:SetPoint("TOPLEFT", 14, -12)
    self.lockBody = W.Body(self.lockCard, "", T.color.muted, 12)
    self.lockBody:SetPoint("TOPLEFT", self.lockTitle, "BOTTOMLEFT", 0, -8)
    self.lockBody:SetWidth(560)
    self.lockClaim = W.Button(self.lockCard, "Use my current guild", 160, function()
        local ok, message = ns.Guild.Unpin()
        ns.Util.print(message)
        if ok then Tab:Refresh() end
    end)
    self.lockClaim:SetPoint("TOPLEFT", self.lockBody, "BOTTOMLEFT", 0, -12)
    self.lockClaim:Hide()
end

--- Called when a probe actually left the client. Keeps the tab honest for a few seconds:
--- replies trickle in over the next seconds, and the label counts them without a chat message.
function Tab:BeginWaiting()
    local generation = (self.waitGeneration or 0) + 1
    self.waitGeneration = generation
    self.waitStarted = ns.Util.clock()
    self.waitBefore = ns.Util.count(ns.Store.GetMembers())
    self:Refresh()
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(12, function()
            if self.waitGeneration ~= generation then return end
            self.waitStarted = nil
            self:Refresh()
        end)
    end
end

local function collect()
    local entries = {}
    for _, record in pairs(ns.Store.GetMembers()) do
        local state = ns.Comms.MemberState(record)
        if state then
            entries[#entries + 1] = {
                name = record.name,
                score = record.score or 0,
                bits = record.bits or "000",
                versions = record.v or {},
                state = state,
                seen = record.t or 0,
            }
        end
    end
    table.sort(entries, function(left, right)
        local leftOrder = STATE_ORDER[left.state] or 9
        local rightOrder = STATE_ORDER[right.state] or 9
        if leftOrder ~= rightOrder then return leftOrder < rightOrder end
        return (left.name or "") < (right.name or "")
    end)
    return entries
end

local function buildRow(row, entry)
    if not row.name then
        row.pill = W.StatusPill(row)
        row.pill:SetSize(120, 18)
        row.pill:SetPoint("TOPRIGHT", -64, -6)

        row.name = W.Label(row, "", T.color.text, 12)
        row.name:SetPoint("TOPLEFT", 6, -6)
        row.name:SetPoint("RIGHT", row.pill, "LEFT", -8, 0)
        row.name:SetWordWrap(false)

        row.meta = W.Label(row, "", T.color.muted, 10)
        row.meta:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -3)
        row.meta:SetPoint("RIGHT", row.pill, "LEFT", -8, 0)
        row.meta:SetJustifyH("LEFT")

        row.score = W.Label(row, "", T.color.goldBright, 13)
        row.score:SetPoint("RIGHT", -8, 0)
        row.score:SetWidth(50)
        row.score:SetJustifyH("RIGHT")

        row.line = row:CreateTexture(nil, "ARTWORK")
        row.line:SetPoint("BOTTOMLEFT", 4, 0)
        row.line:SetPoint("BOTTOMRIGHT", -4, 0)
        row.line:SetHeight(1)
        row.line:SetColorTexture(T.Color(T.color.border))
    end

    row.name:SetText(ns.Util.sanitize(entry.name, 40))
    row.pill:Set(entry.state, STATE_LABEL[entry.state] or entry.state)

    if entry.silent then
        -- An audit row says only what the client knows: this member has not answered. It is not
        -- a zero score, so it does not print one.
        row.score:SetText("-")
        row.meta:SetText(entry.online
            and "Online now  |  no reply yet"
            or "Offline when last seen  |  no reply yet")
        W.Tooltip(row.pill, entry.name, {
            "No reply to this copy of GuildEssentials.ERROR.",
            "Either the addon is not installed, sharing is switched off, or this member has not logged in since the request.",
            "Not counted as missing addons, and never shared with anyone.",
        })
        return
    end

    row.score:SetText(ns.Util.formatScore(entry.score, ns.Registry.REQUIRED_COUNT))

    local parts = {}
    for index, version in ipairs(entry.versions) do
        local entryDef = ns.Registry.required[index]
        local name = entryDef and entryDef.name:gsub("%s.*", "") or ("#" .. index)
        parts[#parts + 1] = name .. " " .. (version or "-")
    end
    local seen = ns.Util.humanTime(ns.Util.now() - (entry.seen or 0))
    row.meta:SetText(ns.Util.join(parts, "  |  ") .. "  |  seen " .. seen)

    W.Tooltip(row.pill, entry.name, {
        "Status: " .. (STATE_LABEL[entry.state] or entry.state),
        "Essentials: " .. ns.Util.formatScore(entry.score, ns.Registry.REQUIRED_COUNT),
        "Reported " .. seen,
    })
end

function Tab:Refresh()
    if not self.list then return end

    local home = ns.Guild == nil or ns.Guild.IsHome()
    local widgets = { self.summary, self.officer, self.share, self.refresh,
        self.search, self.whole, self.privacy, self.list.scroll }
    if self.title then table.insert(widgets, 1, self.title) end
    for _, widget in ipairs(widgets) do
        ns.Util.show(widget, home)
    end
    ns.Util.show(self.lockCard, not home)
    if not home then
        self.lockTitle:SetText("Readiness is pinned to " .. ns.Guild.Describe())
        self.lockBody:SetText("You are in a different guild, so nothing is shared and no roster is collected here. "
            .. "Your own dashboard on the Overview tab still works normally. "
            .. "Pinning is optional - switch to your current guild to use readiness wherever you are.")
        ns.Util.show(self.lockClaim, not ns.Guild.IsFixed())
        return
    end
    self.privacy:SetWidth(math.max(280, (self.host:GetWidth() or 640) - 12))
    self.share:SetChecked(ns.Store.GetSetting("share"))

    local wanted = ns.Store.GetSetting("audit")
    self.whole:SetChecked(wanted and true or false)
    -- Throttled to one roster scan a minute inside the module, so this is safe from a paint path.
    if wanted then ns.Audit.Refresh() end
    local audit = wanted and ns.Audit.Available()

    local all, counts, summary
    if audit then
        local roster, auditSummary = ns.Audit.Rows()
        summary = auditSummary
        all = roster
        counts = {}
        for _, entry in ipairs(all) do counts[entry.state] = (counts[entry.state] or 0) + 1 end
        -- The guild size comes from the roster, not from the rows: the row list is capped.
        self.summary:SetText(string.format(
            "Guild: %d   |   Answered: %d   |   No data: %d   |   Online now: %d",
            summary.members, summary.answered, summary.silent, summary.online))
        self.privacy:SetText(ns.Audit.Explain(summary.members))
    else
        all = collect()
        counts = { ready = 0, incomplete = 0, stale = 0, offline = 0, unverified = 0 }
        for _, entry in ipairs(all) do counts[entry.state] = (counts[entry.state] or 0) + 1 end
        self.summary:SetText(string.format(
            "Participants: %d   |   Ready: %d   |   Incomplete: %d   |   Stale: %d   |   Offline: %d   |   Unverified: %d",
            #all, counts.ready or 0, counts.incomplete or 0, counts.stale or 0, counts.offline or 0, counts.unverified or 0))
        self.privacy:SetText(PRIVACY)
    end

    if isOfficer() then
        self.officer:SetText("Officer view: you see every guildmate who opted in. No action is automated.")
        self.officer:Show()
    else
        self.officer:Hide()
    end

    local query = ns.Util.lower(ns.Util.trim(self.query))
    local filtered = {}
    for _, entry in ipairs(all) do
        if query == "" or ns.Util.lower(entry.name):find(query, 1, true) then
            filtered[#filtered + 1] = entry
        end
    end

    local waiting = self.waiting and self.waitStarted ~= nil
        and (ns.Util.clock() - self.waitStarted) < 12
    if waiting then
        local answered = ns.Util.count(ns.Store.GetMembers()) - (self.waitBefore or 0)
        if answered < 0 then answered = 0 end
        -- Short on purpose: this line shares its band with the "Whole guild" checkbox, and the
        -- old "replies arrive over the next few seconds" ran under it.
        self.waiting:SetText(answered > 0
            and string.format("Asking the guild... %d answered so far.", answered)
            or "Asking the guild...")
    end
    if self.waiting then ns.Util.show(self.waiting, waiting) end

    local empty
    if not (IsInGuild and IsInGuild()) then
        empty = "You are not in a guild. Join one and this tab fills in as guildmates share their readiness."
    elseif audit and summary and summary.members == 0 then
        empty = "The guild roster is not loaded yet. Open the guild panel once, then press Refresh."
    elseif #all == 0 then
        empty = "Nobody has shared readiness yet. Ask guildmates to install GuildEssentials.ERROR, then press Refresh. "
            .. "Replies arrive over a few seconds - the request is deliberately rate limited."
    else
        empty = "No guildmate matches your search."
    end

    self.list:SetData(filtered, buildRow, empty)
    ns.Widgets.AlignPills(self.list.rows)
end
