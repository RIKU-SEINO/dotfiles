-- 変更がなくても、Space g s（変更ファイル）と Space g d（差分）の画面を開く
return {
  {
    "folke/snacks.nvim",
    opts = {
      picker = {
        sources = {
          git_status = { show_empty = true },
          git_diff = { show_empty = true },
        },
      },
    },
  },
}
