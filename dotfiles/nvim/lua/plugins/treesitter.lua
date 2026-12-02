-- lua/plugins/treesitter.lua — Neovim 0.12 原生 Treesitter 高亮、吸顶上下文与语法文本对象
-- 所有 31 门语法解析器已由 NixOS 预编译打包，零运行时编译、离线秒开

-- ── 1. 自动启用原生 Treesitter 高亮与智能缩进 ───
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("sv8_treesitter", { clear = true }),
  callback = function(ev)
    local buf = ev.buf
    -- 超大文件 (> 1MB) 跳过语法树解析，保证零卡顿
    local ok_stat, stats = pcall(vim.uv.fs_stat, vim.api.nvim_buf_get_name(buf))
    if ok_stat and stats and stats.size > 1024 * 1024 then
      return
    end

    -- 尝试挂载当前文件类型对应的预编译解析器
    local ok_ts = pcall(vim.treesitter.start, buf)
    if ok_ts then
      vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
  end,
})

-- ── 2. Treesitter-Context 顶部吸顶函数/代码块名（仅对代码生效，排除 Markdown 防 jk 滚动重绘卡顿） ──
require("treesitter-context").setup({
  enable = true,
  max_lines = 3,
  trim_scope = "outer",
  on_attach = function(buf)
    return not vim.tbl_contains({ "markdown", "text", "help" }, vim.bo[buf].filetype)
  end,
})

-- ── 3. Treesitter-Textobjects 代码语法文本对象（af/if 函数、ac/ic 类、aa/ia 参数） ──
local ok_to, ts_textobjects = pcall(require, "nvim-treesitter-textobjects")
if ok_to then
  ts_textobjects.setup({
    select = { lookahead = true },
    move = { set_jumps = true },
  })

  local ok_sel, select = pcall(require, "nvim-treesitter-textobjects.select")
  if ok_sel then
    local map = vim.keymap.set
    map({ "x", "o" }, "af", function() select.select_textobject("@function.outer", "textobjects") end, { desc = "选中整个函数" })
    map({ "x", "o" }, "if", function() select.select_textobject("@function.inner", "textobjects") end, { desc = "选中函数体内部" })
    map({ "x", "o" }, "ac", function() select.select_textobject("@class.outer", "textobjects") end, { desc = "选中整个类/结构体" })
    map({ "x", "o" }, "ic", function() select.select_textobject("@class.inner", "textobjects") end, { desc = "选中类/结构体内部" })
    map({ "x", "o" }, "aa", function() select.select_textobject("@parameter.outer", "textobjects") end, { desc = "选中整个参数" })
    map({ "x", "o" }, "ia", function() select.select_textobject("@parameter.inner", "textobjects") end, { desc = "选中参数内部" })
  end

  local ok_mov, move = pcall(require, "nvim-treesitter-textobjects.move")
  if ok_mov then
    local map = vim.keymap.set
    map({ "n", "x", "o" }, "]f", function() move.goto_next_start("@function.outer", "textobjects") end, { desc = "跳到下一个函数" })
    map({ "n", "x", "o" }, "[f", function() move.goto_previous_start("@function.outer", "textobjects") end, { desc = "跳到上一个函数" })
    map({ "n", "x", "o" }, "]c", function() move.goto_next_start("@class.outer", "textobjects") end, { desc = "跳到下一个类/结构体" })
    map({ "n", "x", "o" }, "[c", function() move.goto_previous_start("@class.outer", "textobjects") end, { desc = "跳到上一个类/结构体" })
  end
end
