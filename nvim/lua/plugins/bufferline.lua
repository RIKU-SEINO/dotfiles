-- 自動で作られる空の [No Name] か（入力があれば false）
---@param bufnr integer
---@return boolean
local function is_empty_no_name(bufnr)
  if vim.api.nvim_buf_get_name(bufnr) ~= "" or vim.bo[bufnr].buftype ~= "" or vim.bo[bufnr].modified then
    return false
  end
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, 2, false)
  return #lines <= 1 and (lines[1] or "") == ""
end

return {
  {
    "akinsho/bufferline.nvim",
    opts = {
      options = {
        always_show_bufferline = true,
        custom_filter = function(bufnr)
          return not is_empty_no_name(bufnr)
        end,
      },
    },
  },
}
