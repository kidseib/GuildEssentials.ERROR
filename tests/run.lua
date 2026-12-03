-- Test entry point: lua tests/run.lua
package.path = "tests/?.lua;" .. package.path

local F = require("framework")

require("test_util")
require("test_registry")
require("test_detect")
require("test_store")
require("test_comms")
require("test_audit")
require("test_guild")
require("test_ui")
require("test_edge_cases")

local ok = F.run()
os.exit(ok and 0 or 1)
