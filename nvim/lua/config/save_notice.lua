local M = {}

function M.setup()
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = vim.api.nvim_create_augroup("user_save_notice", { clear = true }),
    callback = function(event)
      if vim.bo[event.buf].buftype == "" then
        vim.notify("保存しました", vim.log.levels.INFO, { id = "saved", timeout = 1000 })
      end
    end,
  })
end

return M
