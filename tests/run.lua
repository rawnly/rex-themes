-- Test suite: loads every variant in a real Neovim and checks the rendered
-- highlight groups against the source palette. Run with `make test`.
--
--   nvim --headless --clean -u tests/minimal.lua
--
-- base16-nvim is found in ~/.local/share/nvim/lazy/base16-nvim, or at $BASE16_NVIM.

local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")

local base16 = vim.env.BASE16_NVIM or vim.fn.expand("~/.local/share/nvim/lazy/base16-nvim")
if vim.fn.isdirectory(base16) == 0 then
  io.stderr:write("base16-nvim not found; set BASE16_NVIM or install RRethy/base16-nvim\n")
  vim.cmd("cq")
end
vim.opt.runtimepath:append(base16)
vim.opt.runtimepath:prepend(root)
vim.cmd("runtime! plugin/*.lua")

local themes = require("rex-themes")
local failures = 0

local function check(label, ok, detail)
  if ok then
    return
  end
  failures = failures + 1
  io.stderr:write(("FAIL %s%s\n"):format(label, detail and (": " .. detail) or ""))
end

local function hex(value)
  return value and ("%06x"):format(value) or "none"
end

local variants = themes.list()
check("variant count", #variants == 41, "got " .. #variants)

for _, name in ipairs(variants) do
  local entry = themes.palettes[name]
  local ok, err = pcall(vim.cmd, "colorscheme rex-" .. name)
  check(name .. " loads", ok, err)
  if ok then
    local normal = vim.api.nvim_get_hl(0, { name = "Normal" })
    check(
      name .. " Normal bg is base00",
      hex(normal.bg) == entry.colors.base00:sub(2),
      ("%s vs %s"):format(hex(normal.bg), entry.colors.base00)
    )
    local comment = vim.api.nvim_get_hl(0, { name = "Comment" })
    check(
      name .. " Comment fg is base03",
      hex(comment.fg) == entry.colors.base03:sub(2),
      ("%s vs %s"):format(hex(comment.fg), entry.colors.base03)
    )
    local cursor = vim.api.nvim_get_hl(0, { name = "Cursor" })
    check(
      name .. " Cursor bg is Rex cursor",
      hex(cursor.bg) == entry.cursor:sub(2),
      ("%s vs %s"):format(hex(cursor.bg), entry.cursor)
    )
    check(
      name .. " Cursor fg is Rex cursorText",
      hex(cursor.fg) == entry.cursorText:sub(2),
      ("%s vs %s"):format(hex(cursor.fg), entry.cursorText)
    )
    local visual = vim.api.nvim_get_hl(0, { name = "Visual" })
    check(
      name .. " Visual bg is Rex selection",
      hex(visual.bg) == entry.selection.bg:sub(2),
      ("%s vs %s"):format(hex(visual.bg), entry.selection.bg)
    )
    check(name .. " ansi count", #entry.ansi == 16, tostring(#entry.ansi))
    check(name .. " colors_name", vim.g.colors_name == "rex-" .. name, tostring(vim.g.colors_name))
    check(name .. " background", vim.o.background == entry.background, vim.o.background)
  end
end

-- the rex/<variant> spelling keeps working
local ok, err = pcall(vim.cmd, "colorscheme rex/juniper-smoke")
check("alias rex/juniper-smoke", ok, err)
check("alias colors_name", vim.g.colors_name == "rex/juniper-smoke", tostring(vim.g.colors_name))

-- transparency clears the editor background
themes.setup({ transparent = true })
themes.load("juniper-smoke")
for _, group in ipairs({ "Normal", "NormalNC", "NormalFloat", "SignColumn", "LineNr", "EndOfBuffer", "FoldColumn" }) do
  check("transparent " .. group, vim.api.nvim_get_hl(0, { name = group }).bg == nil, "bg set")
end
check("transparent keeps fg", vim.api.nvim_get_hl(0, { name = "Normal" }).fg ~= nil)

-- an unknown variant notifies instead of throwing
local notified = {}
local notify = vim.notify
vim.notify = function(msg)
  notified[#notified + 1] = msg
end
themes.load("not-a-theme")
vim.notify = notify
check("unknown theme notifies", #notified == 1)

-- the user command and its completion
check(":RexTheme exists", vim.fn.exists(":RexTheme") == 2)
vim.cmd("RexTheme neon-arcade")
check(":RexTheme neon-arcade", vim.g.colors_name == "rex-neon-arcade", tostring(vim.g.colors_name))
local completions = vim.fn.getcompletion("RexTheme silver", "cmdline")
check("completion", #completions == 2, vim.inspect(completions))

print(("%d variants, %d failures"):format(#variants, failures))
vim.cmd(failures == 0 and "qa!" or "cq")
