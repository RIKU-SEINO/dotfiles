-- mo に --bind は指定しないこと（外部に公開すると、認証なしでファイルを読まれる）。

local M = {}

---@param message string
---@param level integer?
local function notify(message, level)
  vim.notify(message, level or vim.log.levels.INFO, { id = "mo_preview" })
end

---@param args string[]
---@param on_success fun(stdout: string)
local function run(args, on_success)
  if vim.fn.executable("mo") ~= 1 then
    notify("mo が見つかりません", vim.log.levels.ERROR)
    return
  end
  local command = { "mo" }
  ---@type string[]
  local extra = vim.g.mo_extra_args or {} -- テスト用（ポートの変更など）
  vim.list_extend(command, extra)
  vim.list_extend(command, args)
  -- stdin を指定しないこと。mo は標準入力がパイプだとファイル指定を受け付けない。
  vim.system(command, { text = true }, function(result)
    vim.schedule(function()
      if result.code == 0 then
        on_success(result.stdout or "")
      else
        notify("mo の実行に失敗しました\n" .. vim.trim(result.stderr or ""), vim.log.levels.ERROR)
      end
    end)
  end)
end

---@class MoFileEntry
---@field url string そのファイルを表示する URL
---@field path string

---@class MoServeOutput
---@field files MoFileEntry[]

---@param stdout string
---@param path string
---@return string?
local function find_url(stdout, path)
  local ok, decoded = pcall(vim.json.decode, stdout)
  if not ok or type(decoded) ~= "table" or type(decoded.files) ~= "table" then
    return nil
  end
  ---@cast decoded MoServeOutput
  local target = vim.uv.fs_realpath(path) or path
  for _, file in ipairs(decoded.files) do
    if (vim.uv.fs_realpath(file.path) or file.path) == target then
      return file.url
    end
  end
  return nil
end

function M.open()
  local path = vim.api.nvim_buf_get_name(0)
  if vim.bo.filetype ~= "markdown" then
    notify("Markdown ファイルではないため、プレビューできません", vim.log.levels.WARN)
    return
  end
  if path == "" or vim.fn.filereadable(path) ~= 1 then
    notify("ファイルを保存してから実行してください", vim.log.levels.WARN)
    return
  end
  local unsaved = vim.bo.modified
  -- mo の --open は一覧のトップページを開くので使わない。ファイル専用の URL を自分で開く。
  run({ "--no-open", "--json", path }, function(stdout)
    local url = find_url(stdout, path)
    if not url then
      notify("プレビューの URL を取得できませんでした", vim.log.levels.ERROR)
      return
    end
    local _, err = vim.ui.open(url)
    if err then
      notify("ブラウザを開けませんでした: " .. url, vim.log.levels.ERROR)
      return
    end
    notify(unsaved and "プレビューを開きました（未保存の変更は、保存すると反映されます）" or "プレビューを開きました")
  end)
end

function M.shutdown()
  run({ "--shutdown" }, function()
    notify("プレビューを終了しました")
  end)
end

function M.setup()
  -- Markdown 以外でも割り当てる（未割り当てだと、後ろのキーが編集操作になる）
  vim.keymap.set("n", "<leader>mp", M.open, { desc = "Markdown プレビュー（mo）" })
  vim.keymap.set("n", "<leader>mP", M.shutdown, { desc = "Markdown プレビューを終了" })
end

return M
