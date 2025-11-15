# githeatmap.nvim

A Neovim plugin that shows how many times a line of code was changed in git history within a configurable time window.

## Features

- Track git changes for specific lines of code
- Configurable time window (default: 7 days)
- Shows full details: dates, authors, and commit messages
- Works with visual selection
- For multiple lines, shows the line with maximum changes
- LazyVim compatible

## Installation

### Using [lazy.nvim](https://github.com/folke/lazy.nvim)

```lua
{
  "yourusername/githeatmap.nvim",
  cmd = "GitHeatmap",
  opts = {
    days = 7,  -- Number of days to look back (default: 7)
  },
}
```

### Manual installation

1. Clone this repository into your Neovim plugin directory
2. Add to your init.lua:

```lua
require("githeatmap").setup({
  days = 7,  -- optional, default is 7
})
```

## Usage

### Basic Usage

1. Select a line or range of lines in visual mode
2. Run the command: `:'<,'>GitHeatmap`

Or for the current line:
```vim
:GitHeatmap
```

### Visual Mode

```vim
" Select lines with V or v
V
" Run the command
:'<,'>GitHeatmap
```

### Behavior

- **Single line**: Shows git change statistics for that specific line
- **Multiple lines**: Analyzes all selected lines and shows statistics for the line with the most changes

### Example Output

```
Line 42 changed 7 times in the last 7 days:

  - Mon Jan 13 10:23:45 2025 | Alice <alice@example.com> | Fix authentication bug
  - Sun Jan 12 15:30:12 2025 | Bob <bob@example.com> | Update error handling
  - Sat Jan 11 09:15:33 2025 | Alice <alice@example.com> | Refactor login logic
  ...
```

## Configuration

```lua
require("githeatmap").setup({
  -- Number of days to look back in git history
  days = 7,

  -- Notification level (vim.log.levels.INFO, WARN, ERROR, etc.)
  notify_level = vim.log.levels.INFO,
})
```

## Requirements

- Neovim >= 0.8
- Git must be installed and accessible in PATH
- File must be tracked by git

## How it Works

The plugin uses `git log -L` to track changes to specific line ranges over time, filtering by the configured time window. For multiple lines, it analyzes each line separately and displays statistics for the line with the most changes.

## License

MIT
