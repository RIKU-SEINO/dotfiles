-- 保存の結果は右上の通知で出す（config/save_notice.lua）ので、下部の `"file" 2L, 12B` は表示しない。
-- 同じ形式の読み込みメッセージも非表示になる
return {
  {
    "folke/noice.nvim",
    opts = function(_, opts)
      opts.routes = opts.routes or {}
      table.insert(opts.routes, 1, {
        filter = { event = "msg_show", find = '^".*" .*%d+L, %d+B' },
        opts = { skip = true },
      })
    end,
  },
}
