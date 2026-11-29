-- iTerm2 側の変換（iterm2/vscode-keys.itermkeymap）
--   Cmd+←→       -> Home / End
--   Cmd+↑↓       -> Ctrl+Home / Ctrl+End
--   上記 + Shift -> Shift を付けた同じキー
--   Cmd+Delete   -> Ctrl+U
--   Cmd+A / X / C -> Ctrl+Shift+F8 / F9 / F10

local M = {}

local function notify_copied()
  vim.notify("コピーしました", vim.log.levels.INFO, { id = "copied", timeout = 1000 })
end

-- yank は使わない（入力中のドラッグではモードが戻り、後続のキーが文字入力される）
local function copy_selection()
  local visual_types = { v = "v", V = "V", ["\22"] = "\22", s = "v", S = "V", ["\19"] = "\22" }
  local mode = visual_types[vim.fn.mode()]
  if not mode then
    return
  end
  local lines = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = mode })
  vim.fn.setreg("+", lines, mode)
  notify_copied()
end

local function setup_mouse_copy()
  for _, lhs in ipairs({ "<LeftRelease>", "<2-LeftRelease>", "<3-LeftRelease>", "<4-LeftRelease>" }) do
    vim.keymap.set({ "x", "s" }, lhs, function()
      vim.schedule(copy_selection)
    end, { desc = "マウス選択を自動コピー" })
  end
end

-- nvim 標準の ← → は解除後にさらに1文字動くので、VS Code と同じく選択範囲の端で止める
---@param side "start"|"end"
local function collapse_selection(side)
  local anchor, cursor = vim.fn.getpos("v"), vim.fn.getpos(".")
  local first, last = anchor, cursor
  if cursor[2] < anchor[2] or (cursor[2] == anchor[2] and cursor[3] < anchor[3]) then
    first, last = cursor, anchor
  end
  local target = side == "start" and first or last
  local line, column = target[2], target[3] - 1

  vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "n", false)
  vim.schedule(function()
    local length = #vim.fn.getline(line)
    vim.api.nvim_win_set_cursor(0, { line, math.min(column, length) })
  end)
end

local function setup_collapse()
  vim.keymap.set("s", "<Left>", function()
    collapse_selection("start")
  end, { desc = "選択を解除して前の端へ" })
  vim.keymap.set("s", "<Right>", function()
    collapse_selection("end")
  end, { desc = "選択を解除して後ろの端へ" })
end

-- 選択は2種類ある。Shift+矢印やマウスは Select モード（入力で置き換わる）、
-- v / V で始めた場合は Visual モード。割り当ては両方に必要。
-- Select モードでは <C-g> で Visual モードにしてから命令を実行する。
---@param lhs string
---@param command string Visual モードで実行するキー
---@param opts vim.keymap.set.Opts
local function map_selection(lhs, command, opts)
  vim.keymap.set("x", lhs, command, opts)
  vim.keymap.set("s", lhs, "<C-g>" .. command, opts)
end

local function copy_line()
  vim.fn.setreg("+", { vim.api.nvim_get_current_line() }, "V")
  notify_copied()
end

local function setup_selection()
  local map = vim.keymap.set

  map("n", "<C-S-F8>", "ggVG<C-g>", { desc = "Cmd+A: 全選択" })
  map({ "i", "x", "s" }, "<C-S-F8>", "<Esc>ggVG<C-g>", { desc = "Cmd+A: 全選択" })

  -- nvim 標準の Ctrl+Home / End は列が変わらないので、続けて行頭・行末まで動かす
  for _, pair in ipairs({
    { "<C-Home>", "<Home>" },
    { "<C-End>", "<End>" },
    { "<C-S-Home>", "<S-Home>" },
    { "<C-S-End>", "<S-End>" },
  }) do
    local opts = { desc = "Cmd+↑↓: ファイルの先頭・末尾まで" }
    local keys = pair[1] .. pair[2]
    -- 割り当て経由で選択を始めると Visual モードになるので、<C-g> で Select モードにする
    local starts_selection = pair[1]:find("S%-") ~= nil
    map({ "n", "i" }, pair[1], starts_selection and (keys .. "<C-g>") or keys, opts)
    map({ "x", "s" }, pair[1], keys, opts)
  end

  map({ "x", "s" }, "<C-S-F10>", copy_selection, { desc = "Cmd+C: コピー" })
  map({ "n", "i" }, "<C-S-F10>", copy_line, { desc = "Cmd+C: 行をコピー" })

  map("n", "<C-S-F9>", '"+dd', { desc = "Cmd+X: 行を切り取り" })
  map("i", "<C-S-F9>", '<C-o>"+dd', { desc = "Cmd+X: 行を切り取り" })
  map_selection("<C-S-F9>", '"+d', { desc = "Cmd+X: 切り取り" })

  map_selection("<BS>", '"_d', { desc = "選択範囲を削除" })
  map_selection("<Del>", '"_d', { desc = "選択範囲を削除" })

  map("n", "<C-u>", '"_d0', { desc = "Cmd+Delete: 行頭まで削除" })
  map_selection("<C-u>", '"_d', { desc = "Cmd+Delete: 選択範囲を削除" })
end

-- Select モードの置き換えは消した文字がクリップボードに入るので、<C-r>_ で捨て先を指定する。
-- （<C-g>"_c は、入力中に選択した場合に Esc で戻れなくなる）
-- 日本語など ASCII 以外の文字は割り当てできないため、対象外。
local function setup_type_over_selection()
  local special = { [" "] = "<Space>", ["<"] = "<lt>", ["|"] = "<Bar>", ["\\"] = "<Bslash>" }
  for code = 32, 126 do
    local char = string.char(code)
    local key = special[char] or char
    vim.keymap.set("s", key, "<C-r>_" .. key, { desc = "選択範囲を置き換え" })
  end
  vim.keymap.set("s", "<CR>", "<C-r>_<CR>", { desc = "選択範囲を改行に置き換え" })
end

local function setup_paste_over_selection()
  local original_paste = vim.paste
  local replace_keys = { v = '"zP', V = '"zP', ["\22"] = '"zP', s = '<C-g>"zP', S = '<C-g>"zP', ["\19"] = '<C-g>"zP' }

  ---@type { keys: string, lines: string[] }?
  local pending = nil

  ---@param lines string[]
  ---@param phase -1|1|2|3
  ---@return boolean
  vim.paste = function(lines, phase)
    if phase == -1 or phase == 1 then
      local keys = replace_keys[vim.fn.mode()]
      pending = keys and { keys = keys, lines = { "" } } or nil
    end
    if not pending then
      return original_paste(lines, phase)
    end

    pending.lines[#pending.lines] = pending.lines[#pending.lines] .. (lines[1] or "")
    vim.list_extend(pending.lines, lines, 2)

    if phase == -1 or phase == 3 then
      vim.fn.setreg("z", pending.lines, "c")
      vim.api.nvim_feedkeys(vim.keycode(pending.keys), "n", false)
      pending = nil
    end
    return true
  end
end

local function setup_yank_notice()
  vim.api.nvim_create_autocmd("TextYankPost", {
    group = vim.api.nvim_create_augroup("user_copied_notice", { clear = true }),
    callback = function()
      if vim.v.event.operator == "y" then
        vim.schedule(notify_copied)
      end
    end,
  })
end

function M.setup()
  setup_yank_notice()
  setup_mouse_copy()
  setup_selection()
  setup_collapse()
  setup_type_over_selection()
  setup_paste_over_selection()
end

return M
