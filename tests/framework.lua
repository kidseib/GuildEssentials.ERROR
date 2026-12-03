-- Tiny test framework: no dependencies, Lua 5.1, exit code 1 on failure.
local F = {}

F.tests = {}
F.failures = 0
F.assertions = 0
F.current = nil

function F.describe(name, fn)
    local previous = F.current
    F.current = name
    fn()
    F.current = previous
end

function F.test(name, fn)
    table.insert(F.tests, { name = (F.current and (F.current .. " / ") or "") .. name, fn = fn })
end

local function fail(message)
    F.failures = F.failures + 1
    error(message, 3)
end

function F.assertEquals(actual, expected, message)
    F.assertions = F.assertions + 1
    if actual ~= expected then
        fail((message or "assertEquals") .. ": expected <" .. tostring(expected) .. "> but got <" .. tostring(actual) .. ">")
    end
end

function F.assertNotEquals(actual, unexpected, message)
    F.assertions = F.assertions + 1
    if actual == unexpected then
        fail((message or "assertNotEquals") .. ": did not expect <" .. tostring(unexpected) .. ">")
    end
end

function F.assertTrue(value, message)
    F.assertions = F.assertions + 1
    if not value then fail((message or "assertTrue") .. ": value was falsy") end
end

function F.assertFalse(value, message)
    F.assertions = F.assertions + 1
    if value then fail((message or "assertFalse") .. ": value was truthy") end
end

function F.assertNil(value, message)
    F.assertions = F.assertions + 1
    if value ~= nil then fail((message or "assertNil") .. ": expected nil, got <" .. tostring(value) .. ">") end
end

function F.assertNotNil(value, message)
    F.assertions = F.assertions + 1
    if value == nil then fail((message or "assertNotNil") .. ": value was nil") end
end

function F.assertContains(haystack, needle, message)
    F.assertions = F.assertions + 1
    if type(haystack) ~= "string" or not haystack:find(needle, 1, true) then
        fail((message or "assertContains") .. ": <" .. tostring(haystack) .. "> does not contain <" .. tostring(needle) .. ">")
    end
end

function F.assertMatches(value, pattern, message)
    F.assertions = F.assertions + 1
    if type(value) ~= "string" or not value:match(pattern) then
        fail((message or "assertMatches") .. ": <" .. tostring(value) .. "> does not match <" .. tostring(pattern) .. ">")
    end
end

function F.assertNear(actual, expected, tolerance, message)
    F.assertions = F.assertions + 1
    if type(actual) ~= "number" or math.abs(actual - expected) > (tolerance or 0.001) then
        fail((message or "assertNear") .. ": expected " .. tostring(expected) .. " +/- " .. tostring(tolerance)
            .. " but got " .. tostring(actual))
    end
end

function F.assertError(fn, message)
    F.assertions = F.assertions + 1
    local ok = pcall(fn)
    if ok then fail((message or "assertError") .. ": expected an error, none was raised") end
end

function F.readFile(path)
    local handle = assert(io.open(path, "rb"))
    local content = handle:read("*a")
    handle:close()
    return content
end

--- Parses the TOC and loads every listed Lua file into one namespace, like the client.
function F.LoadAddon(mock, root)
    root = root or "GuildEssentialsERROR"
    local tocPath = root .. "/GuildEssentialsERROR.toc"
    local toc = F.readFile(tocPath)
    local ns = {}
    local loaded = 0
    for line in toc:gmatch("[^\r\n]+") do
        local trimmed = line:match("^%s*(.-)%s*$")
        if trimmed ~= "" and trimmed:sub(1, 2) ~= "##" then
            local file = trimmed:gsub("\\", "/")
            local chunk, err = loadfile(root .. "/" .. file)
            if not chunk then
                error("could not load " .. file .. ": " .. tostring(err))
            end
            local ok, runErr = pcall(chunk, "GuildEssentialsERROR", ns)
            if not ok then
                error("error while running " .. file .. ": " .. tostring(runErr))
            end
            loaded = loaded + 1
        end
    end
    ns.__loadedFiles = loaded
    return ns
end

function F.NewAddon(options)
    options = options or {}
    local Mock = require("mock_wow")
    local mock = Mock.New()
    mock:Install()
    for _, addon in ipairs(options.addons or {}) do
        mock:AddAddon(addon[1], addon[2], addon[3])
    end
    local ns = F.LoadAddon(mock, options.root)
    GuildEssentialsERRORDB = nil
    mock:FireEvent("ADDON_LOADED", "GuildEssentialsERROR")
    return mock, ns
end

function F.run()
    local passed = 0
    for _, case in ipairs(F.tests) do
        local ok, err = pcall(case.fn)
        if ok then
            passed = passed + 1
            print(string.format("  ok   %s", case.name))
        else
            print(string.format("  FAIL %s\n       %s", case.name, tostring(err)))
        end
    end
    print(string.format("\n%d/%d tests passed, %d assertions, %d failures",
        passed, #F.tests, F.assertions, F.failures))
    return F.failures == 0 and (#F.tests > 0)
end

return F
