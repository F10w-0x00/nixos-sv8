-- lua/plugins/editing.lua — 自动格式化、Git 行内对比与专业编辑增强
local map = vim.keymap.set

-- ── 1. Conform.nvim 异步代码格式化（默认保存自动格式化，可 <leader>uf 切换） ──
local conform = require("conform")
conform.setup({
  formatters_by_ft = {
    c = { "clang-format" },
    cpp = { "clang-format" },
    rust = { "rustfmt" },
    go = { "gofumpt" },
    python = { "ruff_organize_imports", "ruff_format" },
    nix = { "nixfmt" },
    lua = { "stylua" },
    sh = { "shfmt" },
    bash = { "shfmt" },
    toml = { "taplo" },
    json = { "prettier" },
    jsonc = { "prettier" },
    yaml = { "prettier" },
    markdown = { "prettier" },
    html = { "prettier" },
    css = { "prettier" },
    javascript = { "prettier" },
    typescript = { "prettier" },
  },
  format_on_save = function()
    if not vim.g.autoformat then
      return nil
    end
    return { timeout_ms = 2000, lsp_format = "fallback" }
  end,
})

map({ "n", "v" }, "<leader>cf", function()
  conform.format({ async = true, lsp_format = "fallback" })
end, { desc = "立即格式化当前代码" })

-- ── 2. Gitsigns 行内 Git 增删改标记与单块操作 ───
require("gitsigns").setup({
  signs = {
    add = { text = "▎" },
    change = { text = "▎" },
    delete = { text = "" },
    topdelete = { text = "" },
    changedelete = { text = "▎" },
  },
  current_line_blame = true,
  current_line_blame_opts = {
    delay = 600,
    virt_text_pos = "eol",
  },
  on_attach = function(bufnr)
    local gs = require("gitsigns")
    local bmap = function(mode, lhs, rhs, desc)
      map(mode, lhs, rhs, { buffer = bufnr, desc = desc })
    end

    bmap("n", "]h", function() gs.nav_hunk("next") end, "跳到下一个 Git 改动块")
    bmap("n", "[h", function() gs.nav_hunk("prev") end, "跳到上一个 Git 改动块")
    bmap("n", "<leader>gp", gs.preview_hunk, "浮窗预览当前 Git 改动块")
    bmap("n", "<leader>gs", gs.stage_hunk, "暂存 (Stage) 当前改动块")
    bmap("n", "<leader>gr", gs.reset_hunk, "撤销 (Reset) 当前改动块")
    bmap("n", "<leader>gS", gs.stage_buffer, "暂存整个当前文件")
    bmap("n", "<leader>gb", function() gs.blame_line({ full = true }) end, "查看当前行详细 Git Blame")
  end,
})

-- ── 3. Diffview.nvim 专业并排 Git Diff 与历史视图 ─
require("diffview").setup({})
map("n", "<leader>gd", "<cmd>DiffviewOpen<CR>", { desc = "打开 Git 并排 Diff 视图" })
map("n", "<leader>gq", "<cmd>DiffviewClose<CR>", { desc = "关闭 Git Diff 视图" })
map("n", "<leader>gh", "<cmd>DiffviewFileHistory %<CR>", { desc = "查看当前文件 Git 历史" })

-- ── 4. 括号自动配对与包裹符号编辑 ───────────────
require("nvim-autopairs").setup({
  check_ts = true, -- 结合 Treesitter，避免在字符串/注释里误补括号
})

require("nvim-surround").setup({})

-- ── 5. TODO / FIXME / NOTE 高亮与全项目检索 ─────
require("todo-comments").setup({})
map("n", "<leader>ft", "<cmd>TodoTelescope<CR>", { desc = "搜索全项目 TODO / FIXME" })
map("n", "<leader>xt", "<cmd>Trouble todo toggle<CR>", { desc = "在 Trouble 面板查看 TODO 列表" })
map("n", "]t", function() require("todo-comments").jump_next() end, { desc = "跳到下一个 TODO 注释" })
map("n", "[t", function() require("todo-comments").jump_prev() end, { desc = "跳到上一个 TODO 注释" })
