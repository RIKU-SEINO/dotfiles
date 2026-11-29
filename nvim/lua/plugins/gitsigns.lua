-- LazyVim の Space g h d / g h D（gitsigns の diffthis）を、config/diff_view.lua に差し替える
return {
  {
    "lewis6991/gitsigns.nvim",
    opts = function(_, opts)
      opts.current_line_blame = true
      opts.current_line_blame_opts = { delay = 500, virt_text_pos = "eol" }
      opts.current_line_blame_formatter = "    <author>, <author_time:%Y-%m-%d> • <summary>"

      local original = opts.on_attach
      opts.on_attach = function(buffer)
        if original then
          original(buffer)
        end
        vim.keymap.set("n", "<leader>ghd", function()
          require("config.diff_view").toggle()
        end, { buffer = buffer, desc = "左右の差分表示を開閉（HEAD と比較）" })
        vim.keymap.set("n", "<leader>ghD", function()
          require("config.diff_view").toggle("HEAD~1")
        end, { buffer = buffer, desc = "左右の差分表示を開閉（1つ前のコミットと比較）" })
      end
    end,
  },
}
