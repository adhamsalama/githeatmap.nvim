local M = {}

-- Format a single change entry
local function format_change(change)
  return string.format("  - %s | %s | %s", change.date, change.author, change.message)
end

-- Display change statistics as a notification
function M.show_changes(result, days)
  local config = require("githeatmap.config").get()

  if result.change_count == 0 then
    local msg
    if result.total_lines then
      msg = string.format(
        "No changes found in the last %d days for lines %d-%d",
        days,
        result.line_number,
        result.line_number + result.total_lines - 1
      )
    else
      msg = string.format("No changes found in the last %d days for line %d", days, result.line_number)
    end
    vim.notify(msg, config.notify_level)
    return
  end

  -- Build the notification message
  local lines = {}

  -- Header
  if result.total_lines and result.total_lines > 1 then
    table.insert(
      lines,
      string.format(
        "Line %d changed %d times in the last %d days (max among %d lines):",
        result.line_number,
        result.change_count,
        days,
        result.total_lines
      )
    )
  else
    table.insert(
      lines,
      string.format("Line %d changed %d times in the last %d days:", result.line_number, result.change_count, days)
    )
  end

  table.insert(lines, "")

  -- List all changes with full details
  for _, change in ipairs(result.changes) do
    table.insert(lines, format_change(change))
  end

  local message = table.concat(lines, "\n")
  vim.notify(message, config.notify_level)
end

-- Display error message
function M.show_error(error_msg)
  vim.notify("GitHeatmap Error: " .. error_msg, vim.log.levels.ERROR)
end

return M
