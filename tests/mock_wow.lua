-- Minimal World of Warcraft client mock for Lua 5.1 tests.
-- Only what GuildEssentials.ERROR touches is implemented; everything else returns a
-- chainable no-op so a UI build cannot crash the tests.

local Mock = {}
Mock.__index = Mock

local function newFrame(kind, name)
    local frame = {
        kind = kind or "Frame",
        name = name,
        shown = true,
        width = 100,
        height = 100,
        scripts = {},
        events = {},
        points = {},
        children = {},
        text = "",
        checked = false,
        enabled = true,
        methods = {},
    }

    -- Methods that only exist on Button/CheckButton in the real client. Calling them on a
    -- plain Frame raises "attempt to call a nil value", which is exactly what we want to catch.
    local BUTTON_ONLY = {
        RegisterForClicks = true, SetButtonState = true, GetButtonState = true,
        Click = true, SetNormalTexture = true, SetPushedTexture = true,
        SetHighlightTexture = true, SetDisabledTexture = true,
    }

    local function chain(key)
        frame.methods[key] = function(self, ...)
            if key == "SetShown" then
                self.shown = (... and true or false)
            elseif key == "Show" then
                self.shown = true
            elseif key == "Hide" then
                self.shown = false
            elseif key == "IsShown" then
                return self.shown
            elseif key == "SetSize" or key == "SetWidth" or key == "SetHeight" then
                local a, b = ...
                if key == "SetSize" then self.width, self.height = a, b
                elseif key == "SetWidth" then self.width = a
                else self.height = a end
            elseif key == "GetWidth" then
                return self.width
            elseif key == "GetHeight" then
                return self.height
            elseif key == "SetText" then
                if self.kind == "FontString" and not self.fontSet then
                    error("FontString:SetText(): Font not set", 2)
                end
                self.text = ...
            elseif key == "SetFont" or key == "SetFontObject" then
                self.fontSet = true
            elseif key == "GetText" then
                return self.text
            elseif key == "GetStringHeight" then
                return 16
            elseif key == "GetStringWidth" then
                -- Seven pixels per character stands in for the client's font metrics: wide
                -- enough that a character-count estimate under-sizes a chip or a pill.
                return #(self.text or "") * 7
            elseif key == "SetChecked" then
                self.checked = ...
            elseif key == "GetChecked" then
                return self.checked
            elseif key == "IsEnabled" then
                return self.enabled
            elseif key == "SetEnabled" then
                self.enabled = ...
            elseif key == "GetVerticalScroll" then
                return 0
            elseif key == "GetFrameLevel" then
                return self.level or 1
            elseif key == "SetFrameLevel" then
                self.level = ...
            elseif key == "GetNumChildren" then
                return #self.children
            elseif key == "GetPoint" then
                local point = self.points[1]
                if point then return point.point, point.relativeTo, point.relativePoint, point.x, point.y end
                return "CENTER", nil, nil, 0, 0
            elseif key == "GetEffectiveScale" then
                return 1
            elseif key == "GetCenter" then
                return 0, 0
            elseif key == "RegisterEvent" then
                self.events[...] = true
            end
            return self
        end
        return frame.methods[key]
    end

    setmetatable(frame, {
        __index = function(self, key)
            if type(key) ~= "string" then return nil end
            if BUTTON_ONLY[key] and frame.kind ~= "Button" and frame.kind ~= "CheckButton" then
                return nil
            end
            if key == "CreateFontString" then
                return function(_, _, _, template)
                    return newFrame("FontString")
                end
            end
            if key == "CreateTexture" then
                return function(self)
                    local texture = newFrame("Texture")
                    texture.parent = self
                    table.insert(self.children, texture)
                    return texture
                end
            end
            if key == "CreateAnimationGroup" then
                return function() return newFrame("AnimationGroup") end
            end
            if key == "ClearAllPoints" then
                return function(self)
                    self.points = {}
                    return self
                end
            end
            if key == "SetPoint" then
                return function(self, point, relativeTo, relativePoint, x, y)
                    -- The client accepts SetPoint(point, x, y) as well as the full five argument form.
                    if type(relativeTo) == "number" then
                        relativeTo, relativePoint, x, y = nil, nil, relativeTo, relativePoint
                    end
                    table.insert(self.points, { point = point, relativeTo = relativeTo, relativePoint = relativePoint, x = x, y = y })
                    return self
                end
            end
            if key == "SetScript" then
                return function(self, script, fn) self.scripts[script] = fn return self end
            end
            if key == "GetScript" then
                return function(self, script) return self.scripts[script] end
            end
            if key == "HookScript" then
                return function(self, script, fn) self.scripts[script] = fn return self end
            end
            if key == "SetBackdrop" or key == "SetBackdropColor" or key == "SetBackdropBorderColor" then
                return function(self) return self end
            end
            if key == "GetThumbTexture" then
                return function() return newFrame("Texture") end
            end
            if key:match("^%u") then return chain(key) end
            return nil
        end,
        __newindex = function(self, key, value)
            rawset(self, key, value)
        end,
    })
    return frame
end

function Mock.New()
    local mock = setmetatable({
        clock = 1000,
        epoch = 1767225600,
        combat = false,
        sent = {},
        frames = {},
        timers = {},
        chat = {},
        addons = {},
        guild = { name = "Test Guild", realm = "Forever", members = {} },
        settingsReads = 0,
    }, Mock)

    mock.GameFontNormal = newFrame("FontString")
    mock.GameFontNormal.GetFont = function() return "Fonts\\FRIZQT__.TTF", 12 end
    mock.UIParent = newFrame("Frame")
    mock.UISpecialFrames = {}

    return mock
end

function Mock:SetAddons(list)
    self.addons = list
end

function Mock:AddAddon(folder, title, options)
    options = options or {}
    table.insert(self.addons, {
        folder = folder,
        title = title or folder,
        version = options.version or "1.0.0",
        loaded = options.loaded ~= false,
        loadable = options.loadable ~= false,
        reason = options.reason or "",
    })
end

function Mock:Install()
    local mock = self

    -- Time
    _G.time = function() return mock.epoch end
    _G.GetTime = function() return mock.clock end
    _G.date = function() return "2026-12-03 12:00:00" end

    _G.UIParent = mock.UIParent
    _G.UISpecialFrames = mock.UISpecialFrames
    _G.GameFontNormal = mock.GameFontNormal
    _G.GameFontNormalSmall = mock.GameFontNormal
    _G.GameFontNormalLarge = mock.GameFontNormal
    _G.ChatFontNormal = mock.GameFontNormal
    _G.NORMAL_FONT_COLOR = { r = 1, g = 1, b = 1 }
    _G.Minimap = newFrame("Frame")
    _G.GameTooltip = newFrame("Frame")
    _G.GameTooltip.lines = {}
    _G.GameTooltip.SetText = function(self, text)
        self.title = text
        self.lines = {}
    end
    _G.GameTooltip.AddLine = function(self, text)
        table.insert(self.lines, text)
    end
    _G.GameTooltip.SetOwner = function() end
    _G.GameTooltip.Show = function() end
    _G.GameTooltip.Hide = function() end
    _G.SOUNDKIT = { IG_MAINMENU_OPTION_CHECKBOX_ON = 856, IG_MAINMENU_OPTION_CHECKBOX_OFF = 857 }
    _G.PlaySound = function() end

    _G.DEFAULT_CHAT_FRAME = {
        AddMessage = function(_, message) table.insert(mock.chat, message) end,
    }

    _G.CreateFrame = function(kind, name, parent, template)
        -- A real client rejects a non-string frame name and a non-frame parent.
        if name ~= nil and type(name) ~= "string" then
            error("CreateFrame: frameName must be a string or nil, got " .. type(name), 2)
        end
        if parent ~= nil and type(parent) ~= "table" then
            error("CreateFrame: parentFrame must be a frame or nil, got " .. type(parent), 2)
        end
        local frame = newFrame(kind, name)
        frame.parent = parent
        frame.template = template
        table.insert(mock.frames, frame)
        return frame
    end

    _G.GetCursorPosition = function() return 0, 0 end

    _G.C_Timer = {
        NewTimer = function(delay, callback)
            local timer = { delay = delay, callback = callback, cancelled = false }
            function timer:Cancel() self.cancelled = true end
            table.insert(mock.timers, timer)
            return timer
        end,
        After = function(delay, callback)
            local timer = { delay = delay, callback = callback, cancelled = false }
            table.insert(mock.timers, timer)
            return timer
        end,
    }

    _G.C_AddOns = {
        GetNumAddOns = function() return #mock.addons end,
        GetAddOnName = function(index)
            local addon = mock.addons[index]
            return addon and addon.folder or nil
        end,
        GetAddOnInfo = function(folder)
            for _, addon in ipairs(mock.addons) do
                if addon.folder:lower() == tostring(folder):lower() then
                    return addon.folder, addon.title, "", addon.loadable, addon.reason, ""
                end
            end
            return nil
        end,
        GetAddOnMetadata = function(folder, field)
            for _, addon in ipairs(mock.addons) do
                if addon.folder:lower() == tostring(folder):lower() and field == "Version" then
                    return addon.version
                end
            end
            return nil
        end,
        IsAddOnLoaded = function(folder)
            for _, addon in ipairs(mock.addons) do
                if addon.folder:lower() == tostring(folder):lower() then return addon.loaded, addon.loadable end
            end
            return false, false
        end,
        DoesAddOnExist = function(folder)
            for _, addon in ipairs(mock.addons) do
                if addon.folder:lower() == tostring(folder):lower() then return true end
            end
            return false
        end,
        GetAddOnInterfaceVersion = function() return 16001 end,
        GetAddOnDependencies = function() return "" end,
    }

    _G.C_ChatInfo = {
        RegisterAddonMessagePrefix = function() return 0 end,
        SendAddonMessage = function(prefix, message, channel, target)
            table.insert(mock.sent, { prefix = prefix, message = message, channel = channel, target = target })
            return 0
        end,
    }

    _G.C_GuildInfo = {
        GuildRoster = function() end,
        IsGuildOfficer = function() return mock.isOfficer == true end,
        CanViewOfficerNote = function() return false end,
    }

    _G.IsInGuild = function() return mock.guild ~= nil end
    _G.GetGuildInfo = function(unit)
        if not mock.guild then return nil end
        if unit and unit ~= "player" then
            local found = false
            for _, member in ipairs(mock.guild.members or {}) do
                if member.name == unit then found = true break end
            end
            if not found then return nil end
        end
        return mock.guild.name, mock.guild.rank or "Guild Master", mock.guild.rankIndex or 0, mock.guild.realm
    end
    _G.GetRealmName = function() return mock.guild and mock.guild.realm or "Forever" end
    _G.GetNumGuildMembers = function()
        return mock.guild and #mock.guild.members or 0
    end
    _G.GetGuildRosterInfo = function(index)
        local member = mock.guild and mock.guild.members[index]
        if not member then return nil end
        return member.name, "Member", 3, 60, "Warrior", "Elwynn", "", "", member.online == true,
            0, "WARRIOR", 0, 0, false, false, 0, "0x0"
    end

    _G.InCombatLockdown = function() return mock.combat == true end
    _G.IsLoggedIn = function() return true end
    _G.UnitName = function() return "Tester" end
    _G.UnitClass = function() return "Warrior", "WARRIOR" end
    _G.GetLocale = function() return "enUS" end
    _G.GetBuildInfo = function() return "1.60.1", "71139", "Nov 25 2026", 16001 end
    _G.GetAddOnMetadata = function() return nil end
    _G.SlashCmdList = {}
    _G.GameFont = nil
    _G.tinsert = table.insert
end

function Mock:FireEvent(event, ...)
    local fired = false
    for _, frame in ipairs(self.frames) do
        if frame.events[event] and frame.scripts.OnEvent then
            frame.scripts.OnEvent(frame, event, ...)
            fired = true
        end
    end
    return fired
end

function Mock:RunTimers()
    local pending = self.timers
    self.timers = {}
    for _, timer in ipairs(pending) do
        if not timer.cancelled then
            self.clock = self.clock + (timer.delay or 0)
            timer.callback()
        end
    end
end

function Mock:LastSent()
    return self.sent[#self.sent]
end

function Mock:ResetSent()
    self.sent = {}
end

return Mock
