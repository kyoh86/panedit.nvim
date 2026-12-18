# panedit.nvim

Neovim pane layout editor - inspired by paredit for window layouts.

## Features

- **Core API**: Get and apply window layouts programmatically
- **Editor Mode**: Interactive mode for editing window layouts with keyboard shortcuts
- **Save/Load**: Serialize layouts to JSON and restore them

## Installation

```lua
-- lazy.nvim
{
  "kyoh86/panedit.nvim",
  config = function()
    require("panedit").setup()
  end,
}
```

## Usage

### Editor Mode

Enter editor mode with `<C-w><C-w>` (configurable). The selected pane is covered
by a focused, translucent window that receives the editor keys. Press `u` to
select the parent split, then press `[` or `]` repeatedly to move its divider.
Leaving editor mode returns focus to the selected pane.

**Keybindings:**

| Key | Action |
|-----|--------|
| `u` | Select parent subtree |
| `1` / `2` | Select child[1] / child[2] |
| `o` | Select sibling subtree |
| `.` | Select focused leaf |
| `f` | Flip selected subtree children |
| `r` | Rotate selected subtree axis |
| `t` | Toggle selected subtree axis |
| `[` / `]` | Grow child[1] / child[2] |
| `v` / `s` | Split leaf vertically / horizontally |
| `<Esc>` / `q` / `<C-c>` | Leave mode |

### Core API

```lua
local panedit = require("panedit.core")

-- Get current layout
local layout = panedit.get()

-- Apply layout
panedit.apply(layout)

-- Save layout to current buffer
panedit.dump()

-- Load layout from current buffer
panedit.load()
```

## Configuration

```lua
require("panedit").setup({
  enter_key = "<C-w><C-w>",
  resize_step = 5,
})
```

## License

MIT