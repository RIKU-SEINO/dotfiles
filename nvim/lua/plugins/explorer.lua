-- ファイルツリーで表示場所を変えたら、作業ディレクトリ（検索の対象）も一緒に変える

---@param picker snacks.Picker
---@param dir string
local function open_dir(picker, dir)
  picker:set_cwd(dir)
  vim.cmd.tcd(vim.fn.fnameescape(dir))
  picker:find()
end

return {
  {
    "folke/snacks.nvim",
    opts = {
      picker = {
        sources = {
          explorer = {
            actions = {
              explorer_focus = function(picker)
                open_dir(picker, picker:dir())
              end,
              explorer_up = function(picker)
                open_dir(picker, vim.fs.dirname(picker:cwd()))
              end,
            },
          },
        },
      },
    },
  },
}
