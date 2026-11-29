require("config.vscode_keys").setup()
require("config.vscode_selection").setup()
require("config.smart_jump").setup()

vim.keymap.set("n", "<leader><Left>", "<cmd>BufferLineCyclePrev<cr>", { desc = "Prev Buffer" })
vim.keymap.set("n", "<leader><Right>", "<cmd>BufferLineCycleNext<cr>", { desc = "Next Buffer" })

-- Git で追跡していないファイルでは Space g h 系のキーが登録されず、後半のキーが編集操作になる。
-- それを防ぐ代わりの割り当て（追跡ファイルでは gitsigns 側が優先される）。
for _, key in ipairs({ "b", "B", "p", "r", "R", "s", "S", "u" }) do
  vim.keymap.set({ "n", "x" }, "<leader>gh" .. key, function()
    vim.notify(
      "このファイルでは使えません（Git で未追跡、または管理外）",
      vim.log.levels.WARN,
      { id = "gitsigns_unavailable" }
    )
  end, { desc = "Git の差分機能（このファイルでは使えません）" })
end

vim.keymap.set("n", "<leader>ghd", function()
  require("config.diff_view").toggle()
end, { desc = "左右の差分表示を開閉（HEAD と比較）" })
vim.keymap.set("n", "<leader>ghD", function()
  require("config.diff_view").toggle("HEAD~1")
end, { desc = "左右の差分表示を開閉（1つ前のコミットと比較）" })

vim.keymap.set("n", "<leader>ba", function()
  Snacks.bufdelete.all()
end, { desc = "Delete All Buffers" })
require("config.indent_selection").setup()
require("config.git_links").setup()
