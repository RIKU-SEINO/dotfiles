-- 本文を / で検索したときのハイライトを、ファイルツリーには出さない。
-- 画面の作成中に設定すると snacks.nvim に上書きされるので、作成後の操作に合わせて設定する。

local M = {}

local HIDE_SEARCH = "Search:None,CurSearch:None,IncSearch:None"

local function apply()
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "snacks_picker_list" then
      local current = vim.wo[win].winhighlight
      -- 指定の順番は snacks.nvim が並べ替えるので、1項目で判定する
      if not ("," .. current .. ","):find(",Search:None,", 1, true) then
        vim.wo[win].winhighlight = current == "" and HIDE_SEARCH or (current .. "," .. HIDE_SEARCH)
      end
    end
  end
end

function M.setup()
  vim.api.nvim_create_autocmd({ "WinEnter", "CmdlineEnter" }, {
    group = vim.api.nvim_create_augroup("user_tree_highlight", { clear = true }),
    callback = apply,
  })
end

return M
