-- :RexTheme [name]  switch to a Rex theme
-- :RexTheme         pick one with vim.ui.select

if vim.g.loaded_rex_themes then
  return
end
vim.g.loaded_rex_themes = true

local function complete(arg)
  return vim.tbl_filter(function(name)
    return vim.startswith(name, arg)
  end, require("rex-themes").list())
end

vim.api.nvim_create_user_command("RexTheme", function(opts)
  local themes = require("rex-themes")
  if opts.args == "" then
    themes.pick()
  else
    themes.load(opts.args)
  end
end, {
  nargs = "?",
  desc = "Switch to a Rex theme (no argument: pick one)",
  complete = complete,
})
