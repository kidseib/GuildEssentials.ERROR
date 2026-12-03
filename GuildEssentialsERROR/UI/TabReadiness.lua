local addonName, ns = ...

--- Guild readiness tab: only members who actually shared are listed. A member without
--- this addon, or with sharing switched off, simply does not appear - it is never
--- reported as "missing addons".
ns.Tabs = ns.Tabs or {}
local Tab = {}
ns.Tabs.readiness = Tab

local T = ns.Theme
local W = ns.Widgets

local STATE_ORDER = { ready = 1, incomplete = 2, stale = 3, offline = 4, unverified = 5 }
local STATE_LABEL = {
    ready = "Ready",
    incomplete = "Incomplete",
    stale = "Stale",
    offline = "Offline",
    unverified = "Unverified",
}

local function isOfficer()
    if C_GuildInfo and type(C_GuildInfo.IsGuildOfficer) == "function" then
        local ok, value = pcall(C_GuildInfo.IsGuildOfficer)
        if ok and value == true then return true end
    end
    return false
end

function Tab:Build(host)
    self.host = host
    self.query = ""

    local title = W.SectionTitle(host, "Guild readiness", nil)
    title:SetPoint("TOPLEFT", 2, 0)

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
    self.share:SetPoint("TOPRIGHT", -110, -2)
    W.Tooltip(self.share, "Share your readiness",
        { "Sends which of the three essentials you have loaded, and their versions.",
          "Nothing else leaves your client. Turn it off to stop sharing entirely." })

    self.refresh = W.Button(host, "Refresh", 96, function()
        local sent = ns.Comms.SendHello()
        if sent then
            ns.Util.print("Asked the guild for readiness. Replies arrive over the next few seconds.")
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

    self.privacy = W.Body(host,
        "Guildmates without this addon are not listed here, and nobody is ever marked as missing addons for not taking part. "
        .. "Sharing is opt-out in Settings and sends a fixed record only: three statuses and three version numbers.",
        T.color.dim, 11)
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
    self.lockClaim = W.Button(self.lockCard, "This is my guild", 150, function()
        local ok, message = ns.Guild.Claim()
        ns.Util.print(message)
        if ok then Tab:Refresh() end
    end)
    self.lockClaim:SetPoint("TOPLEFT", self.lockBody, "BOTTOMLEFT", 0, -12)
    self.lockClaim:Hide()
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
        row.name = W.Label(row, "", T.color.text, 12)
        row.name:SetPoint("TOPLEFT", 6, -6)

        row.meta = W.Label(row, "", T.color.muted, 10)
        row.meta:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -3)
        row.meta:SetPoint("RIGHT", -220, 0)
        row.meta:SetJustifyH("LEFT")

        row.pill = W.StatusPill(row)
        row.pill:SetSize(120, 18)
        row.pill:SetPoint("TOPRIGHT", -64, -6)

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
    for _, widget in ipairs({ self.title, self.summary, self.officer, self.share, self.refresh,
        self.search, self.privacy, self.list.scroll }) do
        widget:SetShown(home)
    end
    self.lockCard:SetShown(not home)
    if not home then
        local lock = ns.Guild and ns.Guild.Lock()
        if lock then
            self.lockTitle:SetText("Guild readiness is off")
            self.lockBody:SetText("This copy of GuildEssentials.ERROR belongs to " .. ns.Guild.Describe()
                .. ". You are in a different guild, so nothing is shared and no roster is collected. "
                .. "Your own dashboard on the Overview tab still works normally.")
            self.lockClaim:Hide()
        else
            self.lockTitle:SetText("Lock this addon to your guild")
            self.lockBody:SetText("GuildEssentials.ERROR shares readiness inside one guild. Claim it for the guild "
                .. "you are in now and the roster, sharing and this tab start working. Only the guild master "
                .. "or an officer can claim it, and /ge unlock reverses it.")
            self.lockClaim:Show()
        end
        return
    end
    self.privacy:SetWidth(math.max(280, (self.host:GetWidth() or 640) - 12))
    self.share:SetChecked(ns.Store.GetSetting("share"))

    local all = collect()
    local counts = { ready = 0, incomplete = 0, stale = 0, offline = 0, unverified = 0 }
    for _, entry in ipairs(all) do counts[entry.state] = (counts[entry.state] or 0) + 1 end

    self.summary:SetText(string.format(
        "Participants: %d   |   Ready: %d   |   Incomplete: %d   |   Stale: %d   |   Offline: %d   |   Unverified: %d",
        #all, counts.ready or 0, counts.incomplete or 0, counts.stale or 0, counts.offline or 0, counts.unverified or 0))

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

    local empty
    if not (IsInGuild and IsInGuild()) then
        empty = "You are not in a guild. Join one and this tab fills in as guildmates share their readiness."
    elseif #all == 0 then
        empty = "Nobody has shared readiness yet. Ask guildmates to install GuildEssentials.ERROR, then press Refresh. "
            .. "Replies arrive over a few seconds - the request is deliberately rate limited."
    else
        empty = "No guildmate matches your search."
    end

    self.list:SetData(filtered, buildRow, empty)
end
