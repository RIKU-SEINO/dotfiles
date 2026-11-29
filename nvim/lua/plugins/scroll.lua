-- 対象は定義ジャンプなどの移動（マウスホイールはプラグインの仕様で対象外）
return {
  {
    "folke/snacks.nvim",
    opts = {
      animate = { fps = 120 }, -- 1秒あたりのコマ数
      scroll = {
        enabled = true,
        animate = {
          duration = { step = 10, total = 200 }, -- total: 最大時間（ミリ秒）
          easing = "linear", -- 一定の速さで動かす
        },
        animate_repeat = {
          delay = 100,
          duration = { step = 5, total = 40 },
          easing = "linear",
        },
      },
    },
  },
}
