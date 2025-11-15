-- Prevent loading plugin twice
if vim.g.loaded_githeatmap then
  return
end
vim.g.loaded_githeatmap = 1

-- Create the GitHeatmap command
vim.api.nvim_create_user_command("GitHeatmap", function(opts)
  local githeatmap = require("githeatmap")

  -- Get line range
  local line_start = opts.line1
  local line_end = opts.line2

  -- Show heatmap for the selected range
  githeatmap.show_heatmap(line_start, line_end)
end, {
  range = true,
  desc = "Show git change statistics for selected line(s)",
})
