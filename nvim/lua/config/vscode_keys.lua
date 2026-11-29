-- Cmd キーは nvim に届かないので、iTerm2 で Ctrl+Alt / Ctrl+Shift + F キーに変換して受け取る。
-- 対応表を変えるときは iterm2/vscode-keys.itermkeymap も合わせて変更する。

local M = {}

function M.setup()
  local map = vim.keymap.set

  map({ "n", "i", "x", "s" }, "<C-M-F12>", "<cmd>update<cr><esc>", { desc = "Cmd+S: 保存" })

  map("n", "<C-S-F5>", "u", { desc = "Cmd+Z: 元に戻す" })
  map("i", "<C-S-F5>", "<C-o>u", { desc = "Cmd+Z: 元に戻す" })
  map({ "x", "s" }, "<C-S-F5>", "<Esc>u", { desc = "Cmd+Z: 元に戻す" })
  map("n", "<C-S-F6>", "<C-r>", { desc = "Cmd+Shift+Z: やり直す" })
  map("i", "<C-S-F6>", "<C-o><C-r>", { desc = "Cmd+Shift+Z: やり直す" })
  map({ "x", "s" }, "<C-S-F6>", "<Esc><C-r>", { desc = "Cmd+Shift+Z: やり直す" })

  map("n", "<C-S-F7>", "gcc", { remap = true, desc = "Cmd+/: コメント切り替え" })
  map("i", "<C-S-F7>", "<C-o>gcc", { remap = true, desc = "Cmd+/: コメント切り替え" })
  map("x", "<C-S-F7>", "gc", { remap = true, desc = "Cmd+/: コメント切り替え" })
  map("s", "<C-S-F7>", "<C-g>gc", { remap = true, desc = "Cmd+/: コメント切り替え" })

  map("n", "<F12>", function()
    Snacks.picker.lsp_definitions()
  end, { desc = "F12: 定義へ移動" })
  for _, lhs in ipairs({ "<S-F12>", "<F24>" }) do
    map("n", lhs, function()
      Snacks.picker.lsp_references()
    end, { desc = "Shift+F12: 参照一覧" })
  end
end

return M
