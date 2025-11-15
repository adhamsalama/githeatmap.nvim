local M = {}

-- Default configuration
M.defaults = {
  -- Number of days to look back in git history
  days = 7,
  -- Notification level (vim.log.levels)
  notify_level = vim.log.levels.INFO,
}

-- Current configuration
M.options = {}

-- Setup function to merge user config with defaults
function M.setup(opts)
  M.options = vim.tbl_deep_extend("force", M.defaults, opts or {})
end

-- Get current configuration
function M.get()
  return M.options
end

return M
