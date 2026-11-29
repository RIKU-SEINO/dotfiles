-- 検索の対象を、ファイルツリーの表示場所（作業ディレクトリ）にそろえる（plugins/explorer.lua）
vim.g.root_spec = { "cwd" }

vim.opt.keymodel = { "startsel", "stopsel" } -- Shift+矢印で選択開始、矢印のみで解除
vim.opt.selectmode = { "mouse", "key" } -- マウスや Shift で選択して入力すると置き換わる
vim.opt.selection = "exclusive" -- 文字と文字の間を境目にして選択する
vim.opt.whichwrap = "b,s,<,>,[,]" -- 行頭・行末の左右矢印で前後の行へ移る
vim.opt.relativenumber = false

vim.opt.mousescroll = "ver:4,hor:6"

vim.g.lazyvim_ruby_formatter = "none"
vim.g.lazyvim_prettier_needs_config = true

-- cjk: 日本語を綴り間違いにしない
vim.opt.spelllang = { "en", "cjk" }
