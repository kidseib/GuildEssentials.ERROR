# GuildEssentials.ERROR build helpers.
# Requires Lua 5.1 (lua5.1 + luac5.1) and Python 3.8+.

LUA  ?= $(shell command -v lua5.1 2>/dev/null || echo tools/bin/lua)
LUAC ?= $(shell command -v luac5.1 2>/dev/null || echo tools/bin/luac)
PY   ?= python3

.PHONY: all lint test package icon clean

all: lint test package

lint:
	$(PY) tools/check_addon.py

test:
	$(LUA) tests/run.lua

package:
	$(PY) tools/package.py

icon:
	$(PY) tools/make_icon.py

clean:
	rm -rf dist
