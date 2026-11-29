-- LazyVim の g d はファイルごとに設定されるため、ここで差し替える
return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        ["*"] = {
          keys = {
            {
              "gd",
              function()
                require("config.smart_jump").jump()
              end,
              desc = "定義へ移動 / 参照一覧",
              has = "definition",
            },
          },
        },
      },
    },
  },
}
