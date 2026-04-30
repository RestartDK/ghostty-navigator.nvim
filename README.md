# ghostty-navigator.nvim

Neovim-first pane navigation for Ghostty native splits.

![ghostty-navigator.nvim demo](assets/ghostty-navigator.gif)

This plugin mimics the important part of `vim-tmux-navigator`, but for Ghostty panes on macOS:

1. `Ctrl-h/j/k/l` first tries to move between Neovim windows.
2. If Neovim is already at the edge, it asks Ghostty to move to the adjacent native split using AppleScript.
3. Outside Neovim, Ghostty can keep using the same `Ctrl-h/j/k/l` bindings for native pane navigation.

## Requirements

- macOS
- Ghostty `1.3.0+`
- Neovim
- Ghostty AppleScript support

This uses Ghostty's AppleScript command:

```applescript
perform action "goto_split:left" on focused terminal of selected tab of front window
```

## Neovim installation

With `lazy.nvim`, for a local checkout:

```lua
{
  dir = "~/Projects/ghostty-navigator.nvim",
  name = "ghostty-navigator.nvim",
  lazy = false,
  init = function()
    if vim.env.TERM_PROGRAM == "ghostty" or vim.env.TERM == "xterm-ghostty" or vim.env.GHOSTTY_RESOURCES_DIR then
      vim.g.tmux_navigator_no_mappings = 1
    end
  end,
  config = function()
    require("ghostty-navigator").setup()
  end,
}
```

Default mappings:

| Key | Neovim first | Ghostty fallback |
| --- | --- | --- |
| `Ctrl-h` | `wincmd h` | `goto_split:left` |
| `Ctrl-j` | `wincmd j` | `goto_split:down` |
| `Ctrl-k` | `wincmd k` | `goto_split:up` |
| `Ctrl-l` | `wincmd l` | `goto_split:right` |

## Ghostty config

Ghostty receives keypresses before Neovim. To let Neovim receive `Ctrl-h/j/k/l` while Neovim is running, define a Ghostty key table that sends the raw control characters through to the terminal.

Add this to `~/.config/ghostty/config`:

```ini
# Normal Ghostty pane navigation outside Neovim.
keybind = ctrl+h=goto_split:left
keybind = ctrl+j=goto_split:down
keybind = ctrl+k=goto_split:up
keybind = ctrl+l=goto_split:right

# Neovim mode. The plugin activates this table through AppleScript.
# These bindings send raw Ctrl-h/j/k/l to Neovim instead of running Ghostty actions.
keybind = nvim/
keybind = nvim/ctrl+h=text:\x08
keybind = nvim/ctrl+j=text:\x0a
keybind = nvim/ctrl+k=text:\x0b
keybind = nvim/ctrl+l=text:\x0c
```

Then reload Ghostty config.

## Important overlay note

Ghostty currently shows a visual overlay when a key table is active. This plugin relies on a persistent `nvim` key table, so the overlay may be visible while Neovim is running.

There is currently no Ghostty config option to hide that overlay. A discussion exists upstream:

<https://github.com/ghostty-org/ghostty/discussions/11091>

## Configuration

```lua
require("ghostty-navigator").setup({
  key_table = "nvim",
  auto_activate = true,
  disable_tmux_navigator = true,
  create_mappings = true,
  activation_delay_ms = 100,
})
```

If you want to load the plugin without activating the Ghostty key table, use:

```lua
require("ghostty-navigator").setup({
  auto_activate = false,
})
```
