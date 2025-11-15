local M = {}

-- Store the current floating window and buffer
local float_win = nil
local float_buf = nil

-- Close the floating window if it exists
local function close_float()
  if float_win and vim.api.nvim_win_is_valid(float_win) then
    vim.api.nvim_win_close(float_win, true)
  end
  float_win = nil
  float_buf = nil
end

-- Create a floating window with the given content
local function create_float(lines)
  -- Close any existing floating window
  close_float()

  -- Create a scratch buffer
  float_buf = vim.api.nvim_create_buf(false, true)

  -- Set buffer content
  vim.api.nvim_buf_set_lines(float_buf, 0, -1, false, lines)

  -- Set buffer options
  vim.api.nvim_buf_set_option(float_buf, "modifiable", false)
  vim.api.nvim_buf_set_option(float_buf, "bufhidden", "wipe")
  vim.api.nvim_buf_set_option(float_buf, "filetype", "markdown")

  -- Calculate window size
  local width = 0
  for _, line in ipairs(lines) do
    width = math.max(width, vim.fn.strdisplaywidth(line))
  end
  local height = #lines

  -- Get editor dimensions
  local ui = vim.api.nvim_list_uis()[1]
  local max_width = math.floor(ui.width * 0.8)
  local max_height = math.floor(ui.height * 0.8)

  -- Constrain dimensions
  width = math.min(width + 4, max_width)
  height = math.min(height, max_height)

  -- Calculate centered position
  local row = math.floor((ui.height - height) / 2)
  local col = math.floor((ui.width - width) / 2)

  -- Window options
  local opts = {
    relative = "editor",
    width = width,
    height = height,
    row = row,
    col = col,
    style = "minimal",
    border = "rounded",
    focusable = true,
  }

  -- Create the floating window
  float_win = vim.api.nvim_open_win(float_buf, true, opts)

  -- Set window options
  vim.api.nvim_win_set_option(float_win, "wrap", true)
  vim.api.nvim_win_set_option(float_win, "cursorline", true)

  -- Add keymaps to close the window
  local close_keys = { "q", "<Esc>", "<CR>" }
  for _, key in ipairs(close_keys) do
    vim.api.nvim_buf_set_keymap(float_buf, "n", key, "", {
      noremap = true,
      silent = true,
      callback = close_float,
    })
  end

  -- Auto-close on leaving the buffer
  vim.api.nvim_create_autocmd({ "BufLeave", "BufWinLeave" }, {
    buffer = float_buf,
    once = true,
    callback = close_float,
  })
end

-- Parse date to a simpler format
local function format_date(date_str)
  -- Convert "Mon Nov 10 19:07:53 2025 +0200" to "Nov 10, 2025"
  local month, day, year = date_str:match("(%a+)%s+(%d+)%s+%d+:%d+:%d+%s+(%d+)")
  if month and day and year then
    return string.format("%s %s, %s", month, day, year)
  end
  return date_str
end

-- Extract author name (without email)
local function extract_author_name(author_str)
  -- Extract name from "Name <email>" format
  local name = author_str:match("^(.-)%s*<")
  return name or author_str
end

-- Display change statistics in a floating window (markdown format)
function M.show_changes(result, days)
  if result.change_count == 0 then
    local lines = { "# GitHeatmap", "" }
    if result.total_lines then
      table.insert(
        lines,
        string.format(
          "No changes found in the last **%d days** for lines %d-%d",
          days,
          result.line_number,
          result.line_number + result.total_lines - 1
        )
      )
    else
      table.insert(
        lines,
        string.format("No changes found in the last **%d days** for line %d", days, result.line_number)
      )
    end
    table.insert(lines, "")
    table.insert(lines, "_Press q, Esc, or Enter to close_")

    create_float(lines)
    return
  end

  -- Build markdown content
  local lines = { "# GitHeatmap", "" }

  -- Header
  if result.total_lines and result.total_lines > 1 then
    table.insert(
      lines,
      string.format(
        "**Line %d**: %d changes in %d days _(max of %d lines)_",
        result.line_number,
        result.change_count,
        days,
        result.total_lines
      )
    )
  else
    table.insert(
      lines,
      string.format("**Line %d**: %d changes in %d days", result.line_number, result.change_count, days)
    )
  end

  table.insert(lines, "")
  table.insert(lines, "## Changes")
  table.insert(lines, "")

  -- List all changes as markdown list
  for _, change in ipairs(result.changes) do
    local date = format_date(change.date)
    local author = extract_author_name(change.author)

    table.insert(lines, string.format("- **%s** by *%s*", date, author))
    table.insert(lines, string.format("  %s", change.message))
  end

  table.insert(lines, "")
  table.insert(lines, "---")
  table.insert(lines, "_Press q, Esc, or Enter to close_")

  -- Create the floating window
  create_float(lines)
end

-- Display error message in a floating window
function M.show_error(error_msg)
  local lines = {
    "# GitHeatmap Error",
    "",
    error_msg,
    "",
    "---",
    "_Press q, Esc, or Enter to close_",
  }
  create_float(lines)
end

return M
