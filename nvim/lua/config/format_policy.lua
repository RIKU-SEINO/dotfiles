-- 想定外の差分を防ぐため、保存時の自動整形はプロジェクトに整形の設定がある場合だけ行う。

local M = {}

---@class FormatMarker
---@field files string[] 見つかれば整形の設定ありとみなすファイル名
---@field contains? { file: string, pattern: string } 中身で判定するファイル

local prettier_files = {
  ".prettierrc",
  ".prettierrc.json",
  ".prettierrc.json5",
  ".prettierrc.yaml",
  ".prettierrc.yml",
  ".prettierrc.toml",
  ".prettierrc.js",
  ".prettierrc.cjs",
  ".prettierrc.mjs",
  ".prettierrc.ts",
  "prettier.config.js",
  "prettier.config.cjs",
  "prettier.config.mjs",
  "prettier.config.ts",
}

---@type FormatMarker
local prettier = {
  files = prettier_files,
  contains = { file = "package.json", pattern = '"prettier"%s*:' },
}

---@type FormatMarker
local script = {
  files = vim.list_extend({
    ".eslintrc",
    ".eslintrc.json",
    ".eslintrc.js",
    ".eslintrc.cjs",
    ".eslintrc.yml",
    ".eslintrc.yaml",
    "eslint.config.js",
    "eslint.config.mjs",
    "eslint.config.cjs",
    "eslint.config.ts",
  }, prettier_files),
  contains = prettier.contains,
}

---@type table<string, FormatMarker>
local markers = {
  javascript = script,
  javascriptreact = script,
  typescript = script,
  typescriptreact = script,
  css = prettier,
  scss = prettier,
  less = prettier,
  html = prettier,
  graphql = prettier,
  json = prettier,
  jsonc = prettier,
  yaml = prettier,
  markdown = prettier,
  ["markdown.mdx"] = prettier,
  go = { files = { "go.mod", "go.work" } },
  ruby = { files = { ".rubocop.yml", ".standard.yml" } },
  python = {
    files = { "ruff.toml", ".ruff.toml" },
    contains = { file = "pyproject.toml", pattern = "%[tool%.ruff" },
  },
  lua = { files = { "stylua.toml", ".stylua.toml" } },
}

---@param names string|string[]
---@param dir string
---@return string[]
local function find_upward(names, dir)
  return vim.fs.find(names, { upward = true, path = dir, limit = math.huge, stop = vim.fs.dirname(vim.env.HOME) })
end

---@param bufnr integer
---@return boolean
local function has_format_config(bufnr)
  local marker = markers[vim.bo[bufnr].filetype]
  local path = vim.api.nvim_buf_get_name(bufnr)
  if not marker or path == "" then
    return false
  end

  local dir = vim.fs.dirname(path)
  if #find_upward(marker.files, dir) > 0 then
    return true
  end

  if marker.contains then
    for _, found in ipairs(find_upward(marker.contains.file, dir)) do
      if table.concat(vim.fn.readfile(found), "\n"):find(marker.contains.pattern) then
        return true
      end
    end
  end
  return false
end

function M.setup()
  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("user_format_policy", { clear = true }),
    callback = function(event)
      if vim.bo[event.buf].buftype == "" then
        vim.b[event.buf].autoformat = has_format_config(event.buf)
      end
    end,
  })
end

return M
