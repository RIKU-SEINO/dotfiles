-- g d / Ctrl+クリック: 使っている場所では定義へ移動し、定義の上では参照を一覧する

local M = {}

local DEFINITION = "textDocument/definition"

---@param location lsp.Location|lsp.LocationLink
---@param bufnr integer
---@param position lsp.Position
---@return boolean
local function is_at_cursor(location, bufnr, position)
  local uri = location.uri or location.targetUri
  local range = location.range or location.targetSelectionRange
  if vim.uri_to_bufnr(uri) ~= bufnr then
    return false
  end
  return range.start.line == position.line
    and range.start.character <= position.character
    and position.character <= range["end"].character
end

function M.jump()
  local bufnr = vim.api.nvim_get_current_buf()
  local win = vim.api.nvim_get_current_win()
  local cursor = vim.api.nvim_win_get_cursor(win)

  if #vim.lsp.get_clients({ bufnr = bufnr, method = DEFINITION }) == 0 then
    vim.notify("このファイルでは定義ジャンプを使えません（言語サーバーがありません）", vim.log.levels.WARN)
    return
  end

  ---@type table<integer, lsp.Position>
  local positions = {}

  vim.lsp.buf_request_all(bufnr, DEFINITION, function(client)
    local params = vim.lsp.util.make_position_params(win, client.offset_encoding)
    positions[client.id] = params.position
    return params
  end, function(results)
    if vim.api.nvim_get_current_buf() ~= bufnr or not vim.deep_equal(vim.api.nvim_win_get_cursor(0), cursor) then
      return
    end

    local found = false
    for client_id, response in pairs(results) do
      local result = response.result
      if result then
        local locations = vim.islist(result) and result or { result }
        for _, location in ipairs(locations) do
          found = true
          if is_at_cursor(location, bufnr, positions[client_id]) then
            Snacks.picker.lsp_references()
            return
          end
        end
      end
    end

    if found then
      Snacks.picker.lsp_definitions()
    else
      -- 定義の上では定義を返さない言語サーバーがあるので、参照を表示する
      Snacks.picker.lsp_references()
    end
  end)
end

function M.setup()
  vim.keymap.set({ "n", "i", "x", "s" }, "<C-LeftMouse>", function()
    local mouse = vim.fn.getmousepos()
    if mouse.winid == 0 or mouse.line == 0 then
      return
    end
    vim.cmd.stopinsert()
    if vim.fn.mode():match("^[vVsS\22\19]") then
      vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
    end
    vim.api.nvim_set_current_win(mouse.winid)
    vim.api.nvim_win_set_cursor(mouse.winid, { mouse.line, mouse.column - 1 })
    vim.schedule(M.jump)
  end, { desc = "Ctrl+クリック: 定義へ移動 / 参照一覧" })

  vim.keymap.set({ "n", "i", "x", "s" }, "<C-LeftRelease>", "<Nop>")
  vim.keymap.set({ "n", "i", "x", "s" }, "<C-LeftDrag>", "<Nop>")
end

return M
