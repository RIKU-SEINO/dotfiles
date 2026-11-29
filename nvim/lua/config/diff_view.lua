-- gitsigns の diffthis は画面が崩れやすく、比較元を保存するとステージ内容が書き換わるため自作。
-- 「比較中」はファイルごとに覚え、そのファイルに戻ると比較も戻る。

local M = {}

---@class DiffViewState  画面に表示中の比較（同時に1つ）
---@field file_buf integer
---@field file_win integer
---@field base_buf integer
---@field base_win integer

---@type DiffViewState?
local view = nil

---@type table<integer, string>  比較中のファイル -> 比較元のコミット
local enabled = {}

local busy = false

---@param message string
local function notify(message)
  vim.notify(message, vim.log.levels.INFO, { id = "diff_view" })
end

---@param win integer
local function diff_off(win)
  if vim.api.nvim_win_is_valid(win) and vim.wo[win].diff then
    vim.api.nvim_win_call(win, function()
      vim.cmd.diffoff()
    end)
  end
end

---@param fn fun()
local function without_watching(fn)
  local previous = busy
  busy = true
  local ok, err = pcall(fn)
  busy = previous
  if not ok then
    error(err, 0)
  end
end

---@param file_buf integer
---@param rev string
---@return string[]? lines
---@return string? reason
local function read_base(file_buf, rev)
  local name = vim.api.nvim_buf_get_name(file_buf)
  local path = name ~= "" and vim.uv.fs_realpath(name) or nil
  if vim.bo[file_buf].buftype ~= "" or not path then
    return nil, "ファイルを開いて、本文にカーソルを置いてから実行してください"
  end

  local result = vim
    .system({ "git", "-C", vim.fs.dirname(path), "show", rev .. ":./" .. vim.fs.basename(path) }, { text = true })
    :wait()
  if result.code ~= 0 then
    return nil, "比較元がありません（未コミットの新しいファイル、または Git の管理外）"
  end

  local lines = vim.split((result.stdout or ""):gsub("\r\n", "\n"), "\n")
  if lines[#lines] == "" then
    table.remove(lines)
  end
  local current = vim.api.nvim_buf_get_lines(file_buf, 0, -1, false)
  if vim.deep_equal(lines, current) or (#lines == 0 and vim.deep_equal(current, { "" })) then
    return nil, "変更はありません（比較元: " .. rev .. "）"
  end
  return lines, nil
end

-- 表示だけを片付ける（「比較中」の記録は残す）
local function hide()
  local current = view
  if not current then
    return
  end
  view = nil
  without_watching(function()
    local file_alive = vim.api.nvim_win_is_valid(current.file_win)
    local base_alive = vim.api.nvim_win_is_valid(current.base_win)
    if file_alive then
      diff_off(current.file_win)
    end
    if base_alive then
      diff_off(current.base_win)
      if file_alive then
        if vim.api.nvim_get_current_win() == current.base_win then
          vim.api.nvim_set_current_win(current.file_win)
        end
        vim.api.nvim_win_close(current.base_win, true)
      elseif vim.api.nvim_buf_is_valid(current.file_buf) then
        vim.api.nvim_win_set_buf(current.base_win, current.file_buf)
        diff_off(current.base_win)
      end
    end
    if vim.api.nvim_buf_is_valid(current.base_buf) and #vim.fn.win_findbuf(current.base_buf) == 0 then
      vim.api.nvim_buf_delete(current.base_buf, { force = true })
    end
  end)
end

---@param file_win integer
---@param file_buf integer
---@param rev string
---@param lines string[]
local function show(file_win, file_buf, rev, lines)
  hide()
  without_watching(function()
    local base_buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(base_buf, 0, -1, false, lines)
    vim.bo[base_buf].buftype = "nofile"
    vim.bo[base_buf].bufhidden = "hide"
    vim.bo[base_buf].swapfile = false
    vim.bo[base_buf].filetype = vim.bo[file_buf].filetype
    vim.bo[base_buf].modifiable = false
    vim.bo[base_buf].readonly = true
    local name = vim.fs.basename(vim.api.nvim_buf_get_name(file_buf))
    vim.api.nvim_buf_set_name(base_buf, ("比較元(%s):%s"):format(rev, name))

    local previous = vim.api.nvim_get_current_win()
    vim.api.nvim_set_current_win(file_win)
    vim.cmd("leftabove vsplit")
    local base_win = vim.api.nvim_get_current_win()
    vim.api.nvim_win_set_buf(base_win, base_buf)
    vim.cmd.diffthis()
    vim.api.nvim_set_current_win(file_win)
    vim.cmd.diffthis()
    if vim.api.nvim_win_is_valid(previous) then
      vim.api.nvim_set_current_win(previous)
    end

    view = { file_buf = file_buf, file_win = file_win, base_buf = base_buf, base_win = base_win }

    vim.keymap.set("n", "<leader>bd", function()
      M.toggle()
    end, { buffer = base_buf, desc = "差分表示を閉じる" })
  end)
end

local function sync()
  if view then
    local file_alive = vim.api.nvim_win_is_valid(view.file_win)
    local base_alive = vim.api.nvim_win_is_valid(view.base_win)
    if not file_alive or not base_alive then
      enabled[view.file_buf] = nil
      hide()
    else
      local file_shown = vim.api.nvim_win_get_buf(view.file_win)
      local base_shown = vim.api.nvim_win_get_buf(view.base_win)
      if base_shown ~= view.base_buf then
        local file_win = view.file_win
        without_watching(function()
          vim.api.nvim_win_set_buf(view.base_win, view.base_buf)
        end)
        hide()
        without_watching(function()
          vim.api.nvim_win_set_buf(file_win, base_shown)
          vim.api.nvim_set_current_win(file_win)
        end)
      elseif file_shown ~= view.file_buf then
        hide()
      end
    end
  end

  local win = vim.api.nvim_get_current_win()
  if vim.api.nvim_win_get_config(win).relative ~= "" then
    return
  end
  local buf = vim.api.nvim_win_get_buf(win)
  if vim.bo[buf].buftype ~= "" or (view and view.file_buf == buf) then
    return
  end

  local rev = enabled[buf]
  if not rev then
    if vim.b[buf].diff_view_used then
      diff_off(win)
    end
    return
  end

  local lines, reason = read_base(buf, rev)
  if not lines then
    enabled[buf] = nil
    diff_off(win)
    notify(reason or "比較を終了しました")
    return
  end
  show(win, buf, rev, lines)
end

local function watch()
  local group = vim.api.nvim_create_augroup("user_diff_view", { clear = true })
  local scheduled = false
  vim.api.nvim_create_autocmd({ "BufEnter", "BufWinEnter", "WinEnter", "WinClosed" }, {
    group = group,
    callback = function()
      if busy or scheduled then
        return
      end
      scheduled = true
      vim.schedule(function()
        scheduled = false
        sync()
      end)
    end,
  })
  vim.api.nvim_create_autocmd({ "BufDelete", "BufWipeout" }, {
    group = group,
    callback = function(event)
      enabled[event.buf] = nil
    end,
  })
end

---@param rev string?
function M.toggle(rev)
  local win = vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_win_get_buf(win)
  if view and (buf == view.base_buf or buf == view.file_buf) then
    local file_win = view.file_win
    enabled[view.file_buf] = nil
    hide()
    if vim.api.nvim_win_is_valid(file_win) then
      vim.api.nvim_set_current_win(file_win)
    end
    return
  end

  rev = rev or "HEAD"
  local lines, reason = read_base(buf, rev)
  if not lines then
    notify(reason or "比較できません")
    return
  end
  watch()
  enabled[buf] = rev
  vim.b[buf].diff_view_used = true
  show(win, buf, rev, lines)
end

return M
