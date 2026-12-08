-- rex-themes: every Rex theme variant as a Neovim colorscheme.
--
-- Highlights are rendered by RRethy/base16-nvim, which turns a base16 palette
-- into treesitter, LSP and plugin highlight groups.

local palettes = require("rex-themes.palettes")

local M = {}

M.palettes = palettes

-- Highlight groups that keep the editor background when `transparent` is on,
-- so Rex's own background shows through the pane instead of the theme's base00.
local TRANSPARENT_GROUPS = {
  "Normal",
  "NormalNC",
  "NormalFloat",
  "NormalSB",
  "SignColumn",
  "LineNr",
  "EndOfBuffer",
  "FoldColumn",
}

M.config = {
  -- Clear the editor background so Rex's background shows through.
  transparent = false,
  -- Theme applied by `setup()`; nil applies nothing.
  theme = nil,
}

--- Every variant name, sorted.
---@return string[]
function M.list()
  local names = vim.tbl_keys(palettes)
  table.sort(names)
  return names
end

--- "silver-point-light" -> "Silver Point Light"
function M.title(name)
  local entry = palettes[name]
  return entry and entry.title or name
end

--- Palettes filtered by `background`, e.g. `M.by_background("light")`.
function M.by_background(background)
  return vim.tbl_filter(function(name)
    return palettes[name].background == background
  end, M.list())
end

function M.is_loaded(name)
  return vim.g.colors_name == name or vim.g.colors_name == "rex-" .. name
end

local function apply_transparent()
  for _, group in ipairs(TRANSPARENT_GROUPS) do
    local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
    hl.bg = nil
    vim.api.nvim_set_hl(0, group, hl)
  end
end

-- base16 derives the cursor and selection from the palette; Rex has its own, so
-- take them straight from the theme to match what the panes around Neovim show.
local function apply_rex_accents(entry)
  local cursor = { fg = entry.cursorText, bg = entry.cursor }
  for _, group in ipairs({ "Cursor", "lCursor", "TermCursor", "TermCursorNC" }) do
    vim.api.nvim_set_hl(0, group, cursor)
  end

  for _, group in ipairs({ "Visual", "VisualNOS" }) do
    vim.api.nvim_set_hl(0, group, { fg = entry.selection.fg, bg = entry.selection.bg })
  end
end

--- Activate a variant.
---@param name string variant slug, e.g. "juniper-smoke"
---@param colors_name string? override `vim.g.colors_name` (used by the rex/<name> aliases)
function M.load(name, colors_name)
  local entry = palettes[name]
  if not entry then
    vim.notify(("rex-themes: unknown theme %q. Try :RexTheme"):format(name), vim.log.levels.ERROR)
    return
  end

  vim.o.background = entry.background
  vim.o.termguicolors = true

  require("base16-colorscheme").setup(entry.colors)
  apply_rex_accents(entry)

  vim.g.colors_name = colors_name or ("rex-" .. name)

  if M.config.transparent then
    apply_transparent()
  end
end

--- Pick a variant with `vim.ui.select`.
function M.pick()
  local names = M.list()
  vim.ui.select(names, {
    prompt = "Rex theme",
    format_item = function(name)
      return ("%s (%s)"):format(M.title(name), palettes[name].background)
    end,
  }, function(choice)
    if choice then
      M.load(choice)
    end
  end)
end

---@param opts { transparent?: boolean, theme?: string, default?: string }?
function M.setup(opts)
  M.config = vim.tbl_extend("force", M.config, opts or {})

  local theme = M.config.theme or M.config.default
  if theme then
    M.load(theme)
  end

  -- Keep the background clear across a colorscheme switch back to Rex.
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("rex-themes", { clear = true }),
    pattern = { "rex-*", "rex/*" },
    callback = function()
      if M.config.transparent then
        apply_transparent()
      end
    end,
  })

  return M
end

return M
