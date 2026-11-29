local M = {}

-- 次の行の行頭で終わる選択は、その行を含めない
---@return integer first
---@return integer last
local function selected_lines()
  local anchor, cursor = vim.fn.getpos("v"), vim.fn.getpos(".")
  local from, to = anchor, cursor
  if cursor[2] < anchor[2] or (cursor[2] == anchor[2] and cursor[3] < anchor[3]) then
    from, to = cursor, anchor
  end
  local first, last = from[2], to[2]
  if last > first and to[3] == 1 and vim.fn.mode() ~= "V" and vim.fn.mode() ~= "S" then
    last = last - 1
  end
  return first, last
end

---@param operator ">"|"<"
local function shift(operator)
  local first, last = selected_lines()
  vim.cmd(("silent %d,%d%s"):format(first, last, operator))
end

function M.setup()
  vim.keymap.set("x", "<Tab>", function()
    shift(">")
  end, { desc = "選択行の字下げを増やす" })

  vim.keymap.set("s", "<Tab>", function()
    if vim.snippet.active({ direction = 1 }) then
      vim.snippet.jump(1)
    else
      shift(">")
    end
  end, { desc = "選択行の字下げを増やす" })

  vim.keymap.set("x", "<S-Tab>", function()
    shift("<")
  end, { desc = "選択行の字下げを減らす" })

  vim.keymap.set("s", "<S-Tab>", function()
    if vim.snippet.active({ direction = -1 }) then
      vim.snippet.jump(-1)
    else
      shift("<")
    end
  end, { desc = "選択行の字下げを減らす" })
end

return M
