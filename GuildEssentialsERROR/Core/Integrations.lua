local addonName, ns = ...

--- Verified adapters for the supported addons. We never touch another addon's settings
--- or files: opening a window reuses that addon's own slash command, and nothing else.
local I = {}
ns.Integrations = I

local function slashFunction(key)
    if type(key) ~= "string" or key == "" then return nil end
    local handler = SlashCmdList and SlashCmdList[key]
    if type(handler) == "function" then return handler end
    return nil
end

function I.HasSlash(key)
    return slashFunction(key) ~= nil
end

--- Reads the public API a supported addon exposes, when it exists.
function I.ApiVersion(entry)
    if not entry or not entry.apiGlobal then return nil end
    local api = _G[entry.apiGlobal]
    if type(api) ~= "table" then return nil end
    if entry.apiVersionField then
        local value = api[entry.apiVersionField]
        if type(value) == "string" or type(value) == "number" then return tostring(value) end
    end
    return "available"
end

--- Runs the addon's own slash command. Returns ok, message.
function I.Open(entry)
    if not entry then return false, "Unknown addon." end
    for _, key in ipairs(entry.slashKeys or {}) do
        local handler = slashFunction(key)
        if handler then
            local ok, err = pcall(handler, "")
            if ok then return true, entry.name .. " opened." end
            return false, "Could not open " .. entry.name .. ": " .. tostring(err)
        end
    end
    local command = entry.commands and entry.commands[1] and entry.commands[1].cmd
    if command then
        return false, "Open it with " .. command .. " in chat (it does not publish a slash handler we can call)."
    end
    return false, entry.name .. " has no window to open."
end

--- Command text shown in the dashboard; only commands verified against the addon ZIP.
function I.CommandText(entry)
    if not entry or not entry.commands or #entry.commands == 0 then return nil end
    return entry.commands[1].cmd
end
