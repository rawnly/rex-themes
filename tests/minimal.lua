-- Minimal init for the test suite: no user config, only the plugin and base16-nvim.
local here = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h")
vim.cmd("luafile " .. here .. "/run.lua")
