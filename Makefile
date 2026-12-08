NVIM ?= nvim
STYLUA ?= stylua

test:
	@$(NVIM) --headless --clean -u tests/minimal.lua 2>&1 | tail -20

sync:
	@python3 scripts/sync.py

fmt:
	@$(STYLUA) lua plugin tests

.PHONY: test sync fmt
