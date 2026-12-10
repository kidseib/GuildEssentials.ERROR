local addonName, ns = ...

--- Settings tab: every switch is a real preference with a plain explanation. Diagnostics
--- live here too, so a guildmate can read back or copy what the addon sees.
ns.Tabs = ns.Tabs or {}
local Tab = {}
ns.Tabs.settings = Tab

local T = ns.Theme
local W = ns.Widgets

--- Shows a result line in the window for a few seconds. One timer per message, replaced by
--- the next one, so pressing buttons repeatedly cannot pile up timers.
function Tab:Flash(message, kind)
    if not self.status then return end
    self.status:SetText(tostring(message))
    self.status:SetTextColor(T.Color(kind == "bad" and T.color.bad or T.color.ok))
    self.flashToken = (self.flashToken or 0) + 1
    local token = self.flashToken
    if C_Timer and C_Timer.After then
        C_Timer.After(6, function()
            if Tab.flashToken == token and Tab.status then Tab.status:SetText("") end
        end)
    end
end

function Tab:Build(host)
    self.host = host

    self.scroll = W.Scroll(host)
    self.scroll:SetAllPoints()
    local content = self.scroll.content
    self.content = content

    self.rows = {}
    local function row(frame, height, gap, auto)
        self.rows[#self.rows + 1] = { frame = frame, height = height, gap = gap or 6, auto = auto }
        return frame
    end

    -- Feedback line. A switch that changes a setting and prints to chat looks broken while the
    -- window is open, so every action also confirms itself here.
    self.status = W.Body(content, "", T.color.ok, 11)
    self.status:SetWidth(620)
    row(self.status, 16, 2, true)

    row(W.SectionTitle(content, "Display", nil), 20, 6)

    self.minimap = row(W.Checkbox(content, "Show the minimap button", ns.Store.GetSetting("minimap"), function(checked)
        ns.Store.SetSetting("minimap", checked)
        if ns.Minimap then ns.Minimap.Apply() end
        Tab:Flash(checked and "Minimap button on." or "Minimap button off.")
    end), 20, 6)

    self.notify = row(W.Checkbox(content, "Notify me when an essential addon needs attention", ns.Store.GetSetting("notify"), function(checked)
        ns.Store.SetSetting("notify", checked)
        Tab:Flash(checked and "Login notes on." or "Login notes off.")
    end), 20, 2)

    self.notifyHint = W.Label(content, "Off by default. When on, one short chat line on login if something is missing or disabled.", T.color.dim, 10)
    row(self.notifyHint, 14, 8, true)

    self.simple = row(W.Checkbox(content, "Use the plain window instead of tabs", ns.Store.GetSetting("simpleUI") and true or false, function(checked)
        ns.Store.SetSetting("simpleUI", checked and true or false)
        if checked and ns.Simple then
            ns.Simple.Toggle(true)
        else
            Tab:Flash("Tabbed window on. /ge opens it.")
        end
    end), 20, 2)

    self.simpleHint = W.Label(content, "A single scrolling page with the same facts. Use it if the tabbed window draws badly on your client.",
        T.color.dim, 10)
    row(self.simpleHint, 14, 10, true)

    row(W.Button(content, "Reset window position", 170, function()
        ns.UI.ResetPosition()
        Tab:Flash("Window position reset.")
    end), 24, 16)

    row(W.SectionTitle(content, "Guild", nil), 20, 6)

    self.lockText = W.Body(content, "", T.color.muted, 11)
    self.lockText:SetWidth(620)
    row(self.lockText, 30, 4, true)

    local lockRow = CreateFrame("Frame", nil, content)
    lockRow:SetHeight(24)
    self.lockClaim = W.Button(lockRow, "Pin to this guild", 140, function()
        local ok, message = ns.Guild.Pin()
        Tab:Flash(message, ok and "ok" or "bad")
        if ok then Tab:Refresh() end
    end)
    self.lockClaim:SetPoint("LEFT", 0, 0)
    self.lockUnlock = W.Button(lockRow, "Follow any guild", 130, function()
        local ok, message = ns.Guild.Unpin()
        Tab:Flash(message, ok and "ok" or "bad")
        if ok then Tab:Refresh() end
    end)
    self.lockUnlock:SetPoint("LEFT", self.lockClaim, "RIGHT", 8, 0)
    row(lockRow, 24, 14)

    row(W.SectionTitle(content, "Guild sharing", nil), 20, 6)

    self.share = row(W.Checkbox(content, "Share my addon readiness with my guild", ns.Store.GetSetting("share"), function(checked)
        ns.Store.SetSetting("share", checked)
        if ns.UI then ns.UI.UpdateHeader() end
        Tab:Flash(checked and "Sharing on - your readiness is sent to guildmates on login."
            or "Sharing off - nothing is sent.")
    end), 20, 4)

    self.shareText = W.Body(content,
        "What is sent: which of the three essential addons is loaded, installed but disabled, or missing, "
        .. "their version numbers, and the time of the report. That is the whole message. "
        .. "No character data, gear, location, notes or play times are included, and nothing leaves the game client.",
        T.color.muted, 11)
    self.shareText:SetWidth(620)
    row(self.shareText, 46, 8, true)

    self.clearData = row(W.Button(content, "Clear shared guild data", 170, function()
        ns.Store.ClearMembers()
        Tab:Flash("Shared readiness data cleared.")
        if ns.UI then ns.UI.Refresh() end
    end), 24, 6)

    self.testRequest = W.Button(content, "Send test request", 150, function()
        if not ns.Store.GetSetting("share") then
            Tab:Flash("Sharing is off - nothing was sent.", "bad")
            return
        end
        if ns.Comms.SendHello() then
            Tab:Flash("Request sent. Replies appear in Guild Readiness.")
        else
            Tab:Flash("Could not send right now (combat, no guild, or rate limited).", "bad")
        end
    end)
    self.testRequest:SetPoint("LEFT", self.clearData, "RIGHT", 8, 0)

    row(W.SectionTitle(content, "Onboarding", nil), 20, 6)

    row(W.Button(content, "Show the welcome card again", 200, function()
        ns.Onboarding.Replay()
    end), 24, 16)

    row(W.SectionTitle(content, "Diagnostics", nil), 20, 6)

    self.diag = W.Body(content, "", T.color.muted, 11)
    self.diag:SetWidth(620)
    row(self.diag, 178, 6, true)

    self.copyDiag = row(W.Button(content, "Copy diagnostics", 140, function()
        W.ShowCopyDialog(Tab:DiagnosticsText(), "Diagnostics")
    end), 24, 6)

    self.scan = W.Button(content, "Rescan addons", 120, function()
        ns.Detect.Scan()
        ns.Detect.Invalidate()
        Tab:Flash("Addon list rescanned.")
        ns.UI.Refresh()
    end)
    self.scan:SetPoint("LEFT", self.copyDiag, "RIGHT", 8, 0)

    row(W.SectionTitle(content, "Commands", nil), 20, 6)

    self.commandList = W.Body(content, "", T.color.muted, 11)
    self.commandList:SetWidth(620)
    row(self.commandList, 96, 10, true)

    self:ApplyLayout()
end

function Tab:DiagnosticsText()
    local data = ns.Detect.Snapshot()
    local stats = ns.Store.Stats()
    local lines = {
        "GuildEssentials.ERROR " .. tostring(ns.version),
        "Interface: " .. tostring(ns.interfaceVersion),
        "Protocol: " .. ns.Comms.HEADER,
        "Essentials: " .. ns.Util.formatScore(data.score, data.total) .. " (" .. tostring(data.bits) .. ")",
        "Installed required: " .. tostring(data.installedRequired) .. "/" .. tostring(data.total),
        "Sharing: " .. (ns.Store.GetSetting("share") and "on" or "off"),
        "Guild: " .. tostring(ns.Store.Meta().guildKey ~= "" and ns.Store.Meta().guildKey or "none"),
        "Roster size: " .. tostring(ns.Comms.RosterSize()),
        "Participants cached: " .. tostring(ns.Util.count(ns.Store.GetMembers())),
        "Audit: " .. (ns.Store.GetSetting("audit") and "whole guild" or "participants only"),
        "Messages sent: " .. tostring(stats.sends) .. ", received: " .. tostring(stats.receives) .. ", dropped: " .. tostring(stats.dropped),
    }
    for _, resolved in ipairs(data.required) do
        lines[#lines + 1] = resolved.key .. ": " .. resolved.status
            .. (resolved.version and (" v" .. resolved.version) or "")
            .. (resolved.folder and (" [" .. resolved.folder .. "]") or "")
    end
    return table.concat(lines, "\n")
end

--- Positions every settings row in reading order and grows rows that wrap to more lines.
function Tab:ApplyLayout()
    -- The 660px minimum window leaves about 632px of content. A fixed 620px body plus the
    -- scroll bar was a few pixels too wide there, so wide labels follow the tab instead.
    local width = (self.host and self.host:GetWidth()) or 0
    if width < 320 and self.scroll then width = self.scroll:GetWidth() or 0 end
    if width < 320 then width = 620 end
    width = math.floor(width - 14)
    for _, label in ipairs(self.wide or {}) do
        if label.SetWidth then label:SetWidth(width) end
    end

    local y = 0
    for _, item in ipairs(self.rows or {}) do
        local frame = item.frame
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", 0, -y)
        -- Wrapping rows follow the tab width, so a long sentence cannot run under the scroll bar
        -- at the minimum window size.
        if item.auto and frame.SetWidth then frame:SetWidth(width) end
        local height = item.height
        if item.auto and frame.GetStringHeight then
            height = math.max(height, frame:GetStringHeight() or 0)
        end
        y = y + height + item.gap
    end
    self.scroll:SetContentHeight(y + 20)
end

function Tab:Refresh()
    if not self.diag then return end

    self.minimap:SetChecked(ns.Store.GetSetting("minimap"))
    self.notify:SetChecked(ns.Store.GetSetting("notify"))
    self.share:SetChecked(ns.Store.GetSetting("share"))
    self.simple:SetChecked(ns.Store.GetSetting("simpleUI") and true or false)

    if self.lockText and ns.Guild then
        local lock = ns.Guild.Lock()
        local guildName = ns.Guild.Current()
        if lock then
            self.lockText:SetText("Pinned to " .. ns.Guild.Describe()
                .. ". This copy only serves that guild; anywhere else readiness stays off.")
        else
            self.lockText:SetText("Works in any guild. Each copy serves the guild its player is in: "
                .. "readiness only travels on the guild channel, so guilds never see each other's data. "
                .. "You are in " .. tostring(guildName or "no guild") .. ". "
                .. "Pinning is optional and only useful if you want this copy tied to one guild.")
        end
        self.lockText:SetWidth(math.max(280, (self.scroll:GetWidth() or 620) - 24))
        ns.Util.show(self.lockClaim, lock == nil and guildName ~= nil)
        ns.Util.show(self.lockUnlock, lock ~= nil and not ns.Guild.IsFixed())
    end

    self.diag:SetText(self:DiagnosticsText())
    local width = self.scroll:GetWidth() or 620
    self.shareText:SetWidth(math.max(280, width - 24))
    self.diag:SetWidth(math.max(280, width - 24))
    self.commandList:SetWidth(math.max(280, width - 24))

    self.commandList:SetText(table.concat({
        "/ge - open this window",
        "/ge help - list every command",
        "/ge share on|off - toggle guild sharing",
        "/ge refresh - ask the guild for readiness",
        "/ge diagnostics - print the diagnostics block",
        "/ge minimap - toggle the minimap button",
        "/ge reset - reset position and onboarding",
        "/ge scan - rescan installed addons",
        "/guildessentials - same as /ge",
    }, "\n"))
    self.wide = { self.status, self.lockText, self.shareText, self.diag, self.commandList,
        self.notifyHint, self.simpleHint }
    self:ApplyLayout()
end

function Tab:Relayout()
    if self.diag then
        self:Refresh()
        self:ApplyLayout()
    end
end
