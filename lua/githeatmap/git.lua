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
-- Returns stats for all lines in the range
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
      single_line = true,
      line_number = line_start,
      change_count = #changes,
      changes = changes,
    }, nil
  end

  -- For multiple lines, get stats for each line
  local line_stats = {}
  local all_commits = {} -- Track unique commits (hash -> commit data)
  local author_changes = {} -- Track changes per author

  for line = line_start, line_end do
    local changes, err = get_single_line_changes(filepath, line, days)
    if err then
      return nil, err
    end

    table.insert(line_stats, {
      line_number = line,
      change_count = #changes,
      changes = changes,
    })

    -- Collect unique commits and author stats
    for _, change in ipairs(changes) do
      -- Track unique commits by hash
      if not all_commits[change.hash] then
        all_commits[change.hash] = change
      end

      -- Extract author name (without email)
      local author = change.author:match("^(.-)%s*<") or change.author
      author_changes[author] = (author_changes[author] or 0) + 1
    end
  end

  -- Calculate block-level stats
  local config = require("githeatmap.config").get()
  local count_method = config.count_method or "sum"

  local total_changes = 0
  if count_method == "unique_commits" then
    -- Count unique commits
    for _ in pairs(all_commits) do
      total_changes = total_changes + 1
    end
  else
    -- Sum all line changes (default)
    for _, line_stat in ipairs(line_stats) do
      total_changes = total_changes + line_stat.change_count
    end
  end

  -- Find latest change date
  local latest_date = nil
  for _, commit in pairs(all_commits) do
    if not latest_date or commit.date > latest_date then
      latest_date = commit.date
    end
  end

  -- Convert author_changes to sorted array
  local authors = {}
  for author, count in pairs(author_changes) do
    table.insert(authors, { name = author, changes = count })
  end
  table.sort(authors, function(a, b)
    if a.changes ~= b.changes then
      return a.changes > b.changes
    end
    return a.name < b.name
  end)

  return {
    single_line = false,
    line_start = line_start,
    line_end = line_end,
    line_stats = line_stats,
    -- Block-level summary
    total_changes = total_changes,
    latest_date = latest_date,
    authors = authors,
    count_method = count_method,
  }, nil
end

return M
