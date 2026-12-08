# rex-themes

Every [Rex][rex] theme variant, as a Neovim
colorscheme. 41 variants: 27 dark, 14 light.

![all 41 variants, rendered by Neovim](assets/rex-themes.jpg)

The palettes are the base16 slots Rex itself renders with, so a Rex pane and
Neovim agree on every color. Highlight groups (including treesitter, LSP,
diagnostics and common plugin integrations) are rendered by
[RRethy/base16-nvim](https://github.com/RRethy/base16-nvim).

## Install

Requires Neovim 0.9+ and `vim.o.termguicolors = true`.

With [lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{
  "rawnly/rex-themes",
  priority = 1000,
  dependencies = { "RRethy/base16-nvim" },
  opts = { transparent = true, theme = "juniper-smoke" },
}
```

With vim-plug:

```vim
Plug 'RRethy/base16-nvim'
Plug 'rawnly/rex-themes'
```

## Use

```vim
:colorscheme rex-juniper-smoke
```

The `rex/<variant>` spelling from older configs still works:

```vim
:colorscheme rex/juniper-smoke
```

From Lua, or interactively:

```lua
require("rex-themes").load("neon-arcade")
vim.keymap.set("n", "<leader>ut", function() require("rex-themes").pick() end)
```

`:RexTheme` picks a variant through `vim.ui.select` (so `telescope-ui-select`
or `fzf-lua` can drive it); `:RexTheme neon-arcade` switches directly, with
completion.

## Options

`setup()` must run before `:colorscheme`, since both options are read at load
time.

```lua
require("rex-themes").setup({
  -- variant to apply right away
  theme = "juniper-smoke",
  -- clear the editor background so Rex's background shows through the pane
  transparent = false,
})
```

## API

| Call | Returns |
| --- | --- |
| `require("rex-themes").list()` | every variant name, sorted |
| `require("rex-themes").title(name)` | `"silver-point-light"` → `"Silver Point Light"` |
| `require("rex-themes").by_background("light")` | variants with that background |
| `require("rex-themes").load(name)` | activate a variant |
| `require("rex-themes").pick()` | `vim.ui.select` over all variants |
| `require("rex-themes").palettes` | palettes and terminal colors, keyed by variant |

Each palette entry carries the base16 slots Neovim renders with, plus Rex's own
terminal colors, so a statusline or a terminal config can use the same values:

```lua
local rex = require("rex-themes").palettes["juniper-smoke"]
rex.colors.base0D   -- base16 blue
rex.ansi            -- 16 ANSI slots, in Rex's order
rex.selection       -- { fg = ..., bg = ... }
rex.cursor          -- Rex's cursor color, applied to Cursor/TermCursor
rex.cursorText      -- the text color under the cursor
rex.background      -- "dark" | "light"
```

## Variants

<details>
<summary>All 41, dark and light</summary>

| Dark | Light |
| --- | --- |
| `rex-abyssal-trench` | `rex-alpine-milk` |
| `rex-basalt-shore` | `rex-buttercream-diner` |
| `rex-cathode-amber` | `rex-coastal-linen` |
| `rex-charcoal-atelier` | `rex-glacier-mint` |
| `rex-cinder-peak` | `rex-ivory-gallery` |
| `rex-cobalt-foundry` | `rex-lavender-postcard` |
| `rex-ember-hollow` | `rex-merino-light` |
| `rex-heliotrope-haze` | `rex-newsprint-fog` |
| `rex-ink-meridian` | `rex-orchard-breeze` |
| `rex-juniper-smoke` | `rex-peach-veranda` |
| `rex-merino-dark` | `rex-porcelain-morning` |
| `rex-midnight-tundra` | `rex-silver-point-light` |
| `rex-misty-forest` | `rex-sunlit-parchment` |
| `rex-moss-cathedral` | `rex-terracotta-noon` |
| `rex-neon-arcade` | |
| `rex-nocturne-rose` | |
| `rex-oxblood-library` | |
| `rex-petrol-lagoon` | |
| `rex-phosphor-archive` | |
| `rex-polar-aurora` | |
| `rex-roasted-umber` | |
| `rex-saffron-nightfall` | |
| `rex-silver-point-dark` | |
| `rex-sonoran-dusk` | |
| `rex-static-noir` | |
| `rex-velvet-dusk` | |
| `rex-whitby-bay` | |

</details>

## Development

Nothing here is hand-written. `data/rex-themes.json` is a slim snapshot of Rex's
own `themes.json`, and `scripts/sync.py` derives every palette, colorscheme file
and the variant list in the help file from it:

```sh
mise run sync      # regenerate everything from data/rex-themes.json
mise run snapshot  # re-snapshot from Rex.app's themes.json first, then regenerate
mise run test      # load all 41 variants in a headless Neovim and check the groups
mise run fmt       # stylua over the hand-written Lua (generated files are excluded)
mise run check     # what CI runs
```

`python3 scripts/sync.py --themes-json /path/to/themes.json` snapshots from
somewhere other than the installed Rex.app.

The full themes.json ships inside the app at
`/Applications/Rex.app/Contents/Resources/SuperUI_SuperDesignTokens.bundle/Contents/Resources/themes.json`.
`mise run test` needs `RRethy/base16-nvim` installed (or `BASE16_NVIM` set to its
path).

## Credits

Palettes: [Rex][rex]. Highlight definitions:
[RRethy/base16-nvim](https://github.com/RRethy/base16-nvim) (MIT), by Chris
Kempson's base16 scheme.

## License

MIT

[rex]: https://www.superlogical.com/rex
