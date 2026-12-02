-- lua/plugins/completion.lua — Blink.cmp 极速 Rust 智能补全 + 代码片段 + 函数签名提示
require("blink.cmp").setup({
  -- 采用对初学者最友好的 Enter 确认方案：
  -- 上下方向键或 Ctrl+n/p 选择，回车确认补全，Tab 仅负责代码片段占位跳转与缩进，Ctrl+Space 手动呼出
  keymap = {
    preset = "enter",
    ["<C-y>"] = { "select_and_accept" },
  },

  appearance = {
    nerd_font_variant = "mono",
  },

  completion = {
    documentation = {
      auto_show = true,
      auto_show_delay_ms = 200,
      window = { border = "rounded" },
    },
    menu = {
      border = "rounded",
      draw = {
        treesitter = { "lsp" },
      },
    },
    ghost_text = { enabled = false },
  },

  -- 输入函数括号时自动浮窗提示参数列表与当前参数高亮
  signature = {
    enabled = true,
    window = { border = "rounded" },
  },

  sources = {
    default = { "lazydev", "lsp", "path", "snippets", "buffer" },
    providers = {
      lazydev = {
        name = "LazyDev",
        module = "lazydev.integrations.blink",
        score_offset = 100, -- 编辑 Neovim Lua 配置时优先补全 vim.* API
      },
    },
  },

  -- Nixpkgs 已预编译原生 Rust 模糊匹配二进制，零运行时网络下载
  fuzzy = {
    implementation = "prefer_rust_with_warning",
  },
})
