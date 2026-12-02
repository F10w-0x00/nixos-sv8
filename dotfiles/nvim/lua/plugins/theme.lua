-- lua/plugins/theme.lua — 全局 Catppuccin Mocha 主题（与 Alacritty / Starship / VS Code 统一）
require("catppuccin").setup({
  flavour = "mocha",
  transparent_background = false,
  term_colors = true,
  styles = {
    comments = { "italic" },
    conditionals = { "italic" },
    keywords = { "italic" },
  },
  auto_integrations = false, -- 已显式声明全部集成，省去启动期遍历扫描开销
  integrations = {
    aerial = true,
    blink_cmp = true,
    diffview = true,
    flash = true,
    gitsigns = true,
    lsp_trouble = true,
    neotree = true,
    render_markdown = true,
    snacks = true,
    telescope = { enabled = true },
    treesitter = true,
    treesitter_context = true,
    which_key = true,
    native_lsp = {
      enabled = true,
      underlines = {
        errors = { "undercurl" },
        hints = { "undercurl" },
        warnings = { "undercurl" },
        information = { "undercurl" },
      },
    },
  },
})

vim.cmd.colorscheme("catppuccin-mocha")
