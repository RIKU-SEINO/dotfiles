-- プロジェクトのツールに合わせ、想定外の整形差分を出さないための調整
return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        -- ruby-lsp は Mason ではなく、Ruby のバージョンごとに `gem install ruby-lsp` で入れる
        ruby_lsp = { mason = false },
        gopls = { settings = { gopls = { gofumpt = false } } },
        vtsls = {
          settings = {
            typescript = { format = { enable = false } },
            javascript = { format = { enable = false } },
          },
        },
      },
    },
  },
  {
    "stevearc/conform.nvim",
    opts = function(_, opts)
      opts.formatters_by_ft.ruby = {}
      -- gofumpt は gofmt より厳しいので使わない
      opts.formatters_by_ft.go = { "goimports" }
      opts.formatters_by_ft.markdown = { "prettier" }
      opts.formatters_by_ft["markdown.mdx"] = { "prettier" }
    end,
  },
}
