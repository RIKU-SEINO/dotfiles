local SELECTION_BG = "#364c91" -- 配色の標準は #2d3f76
local SAME_WORD_BG = "#465079" -- 配色の標準は #3b4261

return {
  {
    "folke/tokyonight.nvim",
    opts = {
      on_highlights = function(highlights)
        highlights.Visual = { bg = SELECTION_BG }
        highlights.VisualNOS = { bg = SELECTION_BG }
        highlights.LspReferenceText = { bg = SAME_WORD_BG }
        highlights.LspReferenceRead = { bg = SAME_WORD_BG }
        highlights.LspReferenceWrite = { bg = SAME_WORD_BG }
      end,
    },
  },
}
