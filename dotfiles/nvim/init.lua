-- dotfiles/nvim/init.lua — Neovim 声明式模块化配置入口
-- 架构：核心行为 (config/*) -> 主题与界面 -> 导航/语法/补全/LSP/编辑增强 (plugins/*)

-- 开启 Neovim 原生 Lua 字节码缓存，显著加速冷/热启动
if vim.loader then
  vim.loader.enable()
end

-- 必须在加载任何插件与键位前设定 Leader 键（业界现代标准：空格键）
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- 禁用传统内置 netrw 文件浏览器（由 Neo-tree + Oil 接管，避免目录打开冲突）
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

-- 延迟加载 render-markdown（在 plugins/ui.lua 按 FileType / 快捷键触发其官方 plugin/ 初始化）
vim.g.loaded_render_markdown = 1

-- 1. 基础编辑器选项、键位与自动命令
require("config.options")
require("config.keymaps")
require("config.autocmds")

-- 2. 插件配置（按依赖顺序加载：主题优先 -> UI -> 导航 -> 语法 -> 补全 -> LSP -> 编辑与 Git）
require("plugins.theme")
require("plugins.ui")
require("plugins.navigation")
require("plugins.treesitter")
require("plugins.completion")
require("plugins.lsp")
require("plugins.editing")
