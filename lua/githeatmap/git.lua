local M = {}

-- Parse git log output for a single line
-- Returns list of changes with {date, author, message, hash}
local function parse_git_log(output)
  local changes = {}
  local lines = vim.split(output, "\n")

  local i = 1
  while i <= #lines do
    local line = lines[i]
    -- Look for commit hash line (starts with "commit ")
    if line:match("^commit ") then
      local hash = line:match("^commit (%w+)")
      local author = ""
      local date = ""
      local message = ""

      -- Parse commit details
      i = i + 1
      while i <= #lines and not lines[i]:match("^commit ") do
        if lines[i]:match("^Author: ") then
          author = lines[i]:match("^Author: (.+)")
        elseif lines[i]:match("^Date: ") then
          date = lines[i]:match("^Date: (.+)")
        elseif lines[i]:match("^%s+%S") then
          -- Commit message (indented)
          local msg_line = lines[i]:match("^%s+(.+)")
          if msg_line and message == "" then
            message = msg_line
          end
        elseif lines[i]:match("^diff ") then
          -- End of commit message, start of diff
          break
        end
        i = i + 1
      end

      if hash and author ~= "" then
        table.insert(changes, {
          hash = hash,
          author = author,
          date = date,
          message = message,
        })
      end
    else
      i = i + 1
    end
  end

  return changes
end

-- Get changes for a single line
local function get_single_line_changes(filepath, line_number, days)
  local since_date = string.format("--since='%d days ago'", days)
  local line_range = string.format("-L %d,%d:%s", line_number, line_number, filepath)

  local cmd = string.format("git log %s %s 2>&1", since_date, line_range)
  local output = vim.fn.system(cmd)

  if vim.v.shell_error ~= 0 then
    return nil, output
  end

  local changes = parse_git_log(output)
  return changes, nil
end

-- Get changes for a range of lines
-- Returns the line with maximum changes and its change details
function M.get_line_changes(filepath, line_start, line_end, days)
  -- Check if file is in a git repository
  local check_cmd = string.format("git ls-files --error-unmatch %s 2>&1", filepath)
  local check_output = vim.fn.system(check_cmd)
  if vim.v.shell_error ~= 0 then
    return nil, "File is not tracked by git"
  end

  -- If single line, just get changes for that line
  if line_start == line_end then
    local changes, err = get_single_line_changes(filepath, line_start, days)
    if err then
      return nil, err
    end
    return {
      line_number = line_start,
      change_count = #changes,
      changes = changes,
    }, nil
  end

  -- For multiple lines, find the line with maximum changes
  local max_changes = nil
  local max_line = line_start

  for line = line_start, line_end do
    local changes, err = get_single_line_changes(filepath, line, days)
    if err then
      return nil, err
    end

    if not max_changes or #changes > #max_changes then
      max_changes = changes
      max_line = line
    end
  end

  return {
    line_number = max_line,
    change_count = max_changes and #max_changes or 0,
    changes = max_changes or {},
    total_lines = line_end - line_start + 1,
  }, nil
end

return M
