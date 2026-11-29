local M = {}

---@param message string
---@param level integer?
local function notify(message, level)
  vim.notify(message, level or vim.log.levels.INFO, { id = "git_links" })
end

---@param dir string
---@param args string[]
---@param stdin string?
---@return string? stdout  失敗した場合は nil
local function git(dir, args, stdin)
  local command = { "git", "-C", dir }
  vim.list_extend(command, args)
  local result = vim.system(command, { text = true, stdin = stdin }):wait()
  if result.code ~= 0 then
    return nil
  end
  return result.stdout or ""
end

---@class GitFile
---@field dir string
---@field name string  dir から見たファイル名
---@field repo_path string  リポジトリの一番上から見たパス
---@field host string
---@field repo string  owner/name

-- URL に含まれる認証情報は捨てる
---@param remote string
---@return string? host
---@return string? repo
local function parse_remote(remote)
  remote = vim.trim(remote):gsub("%.git/?$", ""):gsub("/$", "")
  local host, repo
  if remote:match("^%a[%w+.-]*://") then
    local authority, path = remote:match("^%a[%w+.-]*://([^/]+)/(.+)$")
    if authority then
      host = authority:gsub("^.*@", ""):gsub(":%d+$", "")
      repo = path
    end
  else
    host, repo = remote:match("^[^@/]*@?([^:/]+):(.+)$")
  end
  if host and repo and repo:match("^[^/]+/[^/]+$") then
    return host, repo
  end
  return nil, nil
end

---@return GitFile?
local function current_file()
  local name = vim.api.nvim_buf_get_name(0)
  local path = vim.bo.buftype == "" and name ~= "" and vim.uv.fs_realpath(name) or nil
  if not path then
    notify("ファイルの本文にカーソルを置いてから実行してください", vim.log.levels.WARN)
    return nil
  end
  local dir, base = vim.fs.dirname(path), vim.fs.basename(path)
  local repo_path = git(dir, { "ls-files", "--full-name", "--error-unmatch", "--", base })
  if not repo_path then
    notify("Git で追跡していないファイルです", vim.log.levels.WARN)
    return nil
  end
  local host, repo = parse_remote(git(dir, { "remote", "get-url", "origin" }) or "")
  if not host or not repo then
    notify("origin の GitHub の URL を読み取れません", vim.log.levels.WARN)
    return nil
  end
  return { dir = dir, name = base, repo_path = vim.trim(repo_path), host = host, repo = repo }
end

---@param text string
---@param label string
local function copy(text, label)
  vim.fn.setreg("+", text)
  notify(label .. "をコピーしました\n" .. text)
end

---@param dir string
---@return string? ref  例: origin/main
local function default_branch(dir)
  local head = git(dir, { "symbolic-ref", "--quiet", "--short", "refs/remotes/origin/HEAD" })
  if head then
    return vim.trim(head)
  end
  for _, ref in ipairs({ "origin/main", "origin/master" }) do
    if git(dir, { "rev-parse", "--verify", "--quiet", ref }) then
      return ref
    end
  end
  return nil
end

-- いまの行番号を比較元の行番号に変換する。比較元にない行は nil。
---@param base string
---@param current string
---@param line integer
---@return integer?
local function line_in_base(base, current, line)
  local hunks = vim.text.diff(base, current, { result_type = "indices" })
  ---@cast hunks integer[][]
  local offset = 0
  for _, hunk in ipairs(hunks) do
    local base_count, new_start, new_count = hunk[2], hunk[3], hunk[4]
    -- 削除だけの差分では、new_start は削除位置の直前の行を指す
    local first_after = new_count == 0 and new_start + 1 or new_start + new_count
    if new_count > 0 and line >= new_start and line < first_after then
      return nil
    end
    if line >= first_after then
      offset = offset + base_count - new_count
    end
  end
  return line + offset
end

---@param path string
---@return string
local function encode_path(path)
  return (path:gsub("[^%w%-%._~/]", function(char)
    return ("%%%02X"):format(char:byte())
  end))
end

---@return integer first
---@return integer last
local function target_lines()
  local mode = vim.fn.mode()
  if not mode:match("^[vVsS\22\19]") then
    local line = vim.fn.line(".")
    return line, line
  end
  local anchor, cursor = vim.fn.getpos("v"), vim.fn.getpos(".")
  local from, to = anchor, cursor
  if cursor[2] < anchor[2] or (cursor[2] == anchor[2] and cursor[3] < anchor[3]) then
    from, to = cursor, anchor
  end
  local last = to[2]
  if last > from[2] and to[3] == 1 and mode ~= "V" and mode ~= "S" then
    last = last - 1
  end
  return from[2], last
end

---@return string
local function buffer_text()
  return table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n") .. "\n"
end

function M.copy_permalink()
  local first, last = target_lines()
  local file = current_file()
  if not file then
    return
  end
  local ref = default_branch(file.dir)
  local sha = ref and git(file.dir, { "rev-parse", ref })
  if not ref or not sha then
    notify("origin のデフォルトブランチが分かりません。git fetch を実行してください", vim.log.levels.WARN)
    return
  end
  sha = vim.trim(sha)
  local base = git(file.dir, { "show", sha .. ":" .. file.repo_path })
  if not base then
    notify(ref .. " には、このファイルがありません", vim.log.levels.WARN)
    return
  end

  local current = buffer_text()
  base = base:gsub("\r\n", "\n")
  local base_first, base_last = line_in_base(base, current, first), line_in_base(base, current, last)
  if not base_first or not base_last then
    notify(("この行は %s にありません（追加または変更した行です）"):format(ref), vim.log.levels.WARN)
    return
  end

  local anchor = base_first == base_last and ("#L%d"):format(base_first) or ("#L%d-L%d"):format(base_first, base_last)
  -- Markdown は整形表示だと行番号が使えないので、ソース表示にする
  local plain = file.repo_path:match("%.md$") and "?plain=1" or ""
  copy(
    ("https://%s/%s/blob/%s/%s%s%s"):format(file.host, file.repo, sha, encode_path(file.repo_path), plain, anchor),
    ref .. " の permalink "
  )
end

---@class PullRequest
---@field url string
---@field merged boolean

---@param on_found fun(url: string)
local function find_pull_request(on_found)
  local line = vim.fn.line(".")
  local file = current_file()
  if not file then
    return
  end
  if vim.fn.executable("gh") ~= 1 then
    notify("gh コマンドが見つかりません", vim.log.levels.ERROR)
    return
  end
  local range = ("%d,%d"):format(line, line)
  local blame = git(file.dir, { "blame", "--porcelain", "-L", range, "--contents", "-", "--", file.name }, buffer_text())
  local sha = blame and blame:match("^(%x+)")
  if not sha then
    notify("この行の履歴を取得できません", vim.log.levels.WARN)
    return
  end
  if sha:match("^0+$") then
    notify("この行は、まだコミットされていません", vim.log.levels.WARN)
    return
  end

  notify("PR を検索しています…")
  local command = {
    "gh",
    "api",
    "--hostname",
    file.host,
    ("repos/%s/commits/%s/pulls"):format(file.repo, sha),
    "--jq",
    "[.[] | {url: .html_url, merged: (.merged_at != null)}]",
  }
  vim.system(command, { text = true }, function(result)
    vim.schedule(function()
      if result.code ~= 0 then
        notify("PR を取得できません（未 push のコミットか、gh の認証を確認してください）\n" .. vim.trim(result.stderr or ""), vim.log.levels.WARN)
        return
      end
      local ok, pulls = pcall(vim.json.decode, result.stdout)
      if not ok or type(pulls) ~= "table" or #pulls == 0 then
        notify(("コミット %s に対応する PR が見つかりません"):format(sha:sub(1, 8)), vim.log.levels.WARN)
        return
      end
      ---@cast pulls PullRequest[]
      for _, pull in ipairs(pulls) do
        if pull.merged then
          on_found(pull.url)
          return
        end
      end
      on_found(pulls[1].url)
    end)
  end)
end

function M.copy_pull_request()
  find_pull_request(function(url)
    copy(url, "PR のリンク")
  end)
end

function M.open_pull_request()
  find_pull_request(function(url)
    vim.ui.open(url)
    notify("PR を開きました\n" .. url)
  end)
end

function M.setup()
  vim.keymap.set({ "n", "x" }, "<leader>gy", M.copy_permalink, { desc = "main の permalink をコピー" })
  vim.keymap.set("n", "<leader>go", M.copy_pull_request, { desc = "この行の PR のリンクをコピー" })
  vim.keymap.set("n", "<leader>gO", M.open_pull_request, { desc = "この行の PR を開く" })
end

return M
