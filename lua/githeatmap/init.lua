local M = {}

local config = require("githeatmap.config")
local git = require("githeatmap.git")
local ui = require("githeatmap.ui")

-- Setup function for LazyVim integration
function M.setup(opts)
  config.setup(opts)
end

-- Main function to show git heatmap for selected lines
function M.show_heatmap(line_start, line_end)
  -- Get current buffer's file path
  local filepath = vim.fn.expand("%:p")

  -- Check if file exists
  if filepath == "" or vim.fn.filereadable(filepath) ~= 1 then
    ui.show_error("No file in current buffer")
    return
  end

  -- Get relative path for git
  local cwd = vim.fn.getcwd()
  local relative_path = vim.fn.fnamemodify(filepath, ":.")

  -- Get configuration
  local opts = config.get()
  local days = opts.days or 7

  -- Get line changes from git
  local result, err = git.get_line_changes(relative_path, line_start, line_end, days)

  if err then
    ui.show_error(err)
    return
  end

  -- Display results
  ui.show_changes(result, days)
end

return M
