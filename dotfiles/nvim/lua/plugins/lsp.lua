-- lua/plugins/lsp.lua — Neovim 0.12 原生 LSP 语言服务器配置与 Trouble 诊断面板
local map = vim.keymap.set

-- ── 1. LazyDev：编辑 Neovim Lua 配置时提供完整 vim.* 类型提示 ──
require("lazydev").setup({
  library = {
    { path = "${3rd}/luv/library", words = { "vim%.uv" } },
  },
})

-- ── 2. 现代化诊断样式（图标 + 浮窗圆角边框 + 严重度排序） ──
vim.diagnostic.config({
  underline = true,
  update_in_insert = false,
  severity_sort = true,
  virtual_text = {
    spacing = 2,
    source = "if_many",
    prefix = "●",
  },
  float = {
    border = "rounded",
    source = "if_many",
  },
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = " ",
      [vim.diagnostic.severity.WARN] = " ",
      [vim.diagnostic.severity.HINT] = "󰌵 ",
      [vim.diagnostic.severity.INFO] = " ",
    },
  },
})

-- ── 3. LSP 挂载时的统一快捷键 ───────────────────
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("user_lsp_attach", { clear = true }),
  callback = function(event)
    local buf = event.buf
    local bmap = function(mode, lhs, rhs, desc)
      map(mode, lhs, rhs, { buffer = buf, desc = desc })
    end

    local tb = require("telescope.builtin")
    bmap("n", "gd", tb.lsp_definitions, "跳转到定义 (Definition)")
    bmap("n", "gD", vim.lsp.buf.declaration, "跳转到声明 (Declaration)")
    bmap("n", "gr", tb.lsp_references, "查看所有引用 (References)")
    bmap("n", "gI", tb.lsp_implementations, "跳转到实现 (Implementation)")
    bmap("n", "gy", tb.lsp_type_definitions, "跳转到类型定义 (Type Def)")
    bmap("n", "K", function()
      vim.lsp.buf.hover({ border = "rounded" })
    end, "悬浮查看函数/类型文档")
    bmap("n", "<leader>cr", vim.lsp.buf.rename, "智能重命名符号 (Rename)")
    bmap({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, "代码修复与重构操作 (Code Action)")
    bmap("n", "<leader>ci", "<cmd>checkhealth vim.lsp<CR>", "检查当前 LSP 服务状态")
  end,
})

-- ── 4. 注入 Blink.cmp 补全能力至全部 LSP 服务器 ─
local capabilities = require("blink.cmp").get_lsp_capabilities()
vim.lsp.config("*", {
  capabilities = capabilities,
})

-- ── 5. 各语言专属参数微调（默认配置已由 nvim-lspconfig 提供） ──
vim.lsp.config("clangd", {
  cmd = {
    "clangd",
    "--background-index",
    "--clang-tidy",
    "--header-insertion=iwyu",
    "--completion-style=detailed",
    "--function-arg-placeholders=true",
  },
})

vim.lsp.config("rust_analyzer", {
  settings = {
    ["rust-analyzer"] = {
      check = { command = "clippy" },
      cargo = { allFeatures = true },
      inlayHints = {
        bindingModeHints = { enable = false },
        chainingHints = { enable = true },
        parameterHints = { enable = true },
        typeHints = { enable = true },
      },
    },
  },
})

vim.lsp.config("basedpyright", {
  settings = {
    basedpyright = {
      analysis = {
        typeCheckingMode = "standard",
        autoSearchPaths = true,
        useLibraryCodeForTypes = true,
      },
    },
  },
})

-- Ruff 专注 Python 极速检查与自动修复，Hover 文档交由 basedpyright 避免重复弹窗
vim.lsp.config("ruff", {
  on_attach = function(client)
    client.server_capabilities.hoverProvider = false
  end,
})

vim.lsp.config("nil_ls", {
  settings = {
    ["nil"] = {
      formatting = { command = { "nixfmt" } },
    },
  },
})

vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      telemetry = { enable = false },
      hint = { enable = true },
      workspace = { checkThirdParty = false },
    },
  },
})

vim.lsp.config("gopls", {
  settings = {
    gopls = {
      gofumpt = true,
      staticcheck = true,
      completeUnimported = true,
      usePlaceholders = true,
      analyses = {
        unusedparams = true,
        shadow = true,
      },
      hints = {
        assignVariableTypes = true,
        compositeLiteralFields = true,
        constantValues = true,
        functionTypeParameters = true,
        parameterNames = true,
        rangeVariableTypes = true,
      },
    },
  },
})

vim.lsp.config("ts_ls", {
  settings = {
    typescript = {
      inlayHints = {
        includeInlayParameterNameHints = "all",
        includeInlayFunctionParameterTypeHints = true,
        includeInlayVariableTypeHints = true,
        includeInlayFunctionLikeReturnTypeHints = true,
      },
    },
    javascript = {
      inlayHints = {
        includeInlayParameterNameHints = "all",
        includeInlayFunctionParameterTypeHints = true,
        includeInlayVariableTypeHints = true,
      },
    },
  },
})

-- Markdown-Oxide (Obsidian 风格 PKM LSP)：开启文件监听动态注册以实时索引双链与标题
vim.lsp.config("markdown_oxide", {
  capabilities = vim.tbl_deep_extend("force", capabilities, {
    workspace = {
      didChangeWatchedFiles = { dynamicRegistration = true },
    },
  }),
})

-- ── 6. 统一激活全部声明式内置 LSP 服务器 (19 门语言/格式) ──
vim.lsp.enable({
  "clangd",         -- C / C++
  "rust_analyzer",  -- Rust
  "basedpyright",   -- Python 类型检查与跳转
  "ruff",           -- Python 极速 Linter 与自动修复
  "gopls",          -- Go
  "jdtls",          -- Java (Eclipse JDT.LS)
  "ts_ls",          -- TypeScript / JavaScript
  "nil_ls",         -- Nix (NixOS 配置专用)
  "lua_ls",         -- Lua (Neovim 配置专用)
  "bashls",         -- Bash / Shell (集成 ShellCheck)
  "neocmake",       -- CMake
  "dockerls",       -- Dockerfile
  "sqls",           -- SQL
  "markdown_oxide", -- Markdown (Obsidian 双链/标题跳转/反向链接)
  "jsonls",         -- JSON / JSONC
  "yamlls",         -- YAML
  "taplo",          -- TOML (Alacritty / Cargo / pyproject)
  "html",           -- HTML
  "cssls",          -- CSS
})

-- ── 7. Trouble.nvim 底部问题与诊断面板（按命令 / 快捷键延迟初始化） ──
local trouble_loaded = false
local function ensure_trouble()
  if trouble_loaded then
    return
  end
  trouble_loaded = true
  pcall(vim.api.nvim_del_user_command, "Trouble")
  require("trouble").setup({
    focus = true,
  })
end

vim.api.nvim_create_user_command("Trouble", function(opts)
  ensure_trouble()
  vim.cmd("Trouble" .. (opts.args ~= "" and (" " .. opts.args) or ""))
end, { nargs = "*" })

map("n", "<leader>xx", "<cmd>Trouble diagnostics toggle<CR>", { desc = "开关全项目问题诊断面板" })
map("n", "<leader>xX", "<cmd>Trouble diagnostics toggle filter.buf=0<CR>", { desc = "仅查看当前文件诊断" })
map("n", "<leader>xq", "<cmd>Trouble qflist toggle<CR>", { desc = "开关 Quickfix 列表" })
map("n", "<leader>xl", "<cmd>Trouble loclist toggle<CR>", { desc = "开关 Location 列表" })
