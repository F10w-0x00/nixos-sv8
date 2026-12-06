-- lua/plugins/ui.lua — 仪表盘、状态栏、标签栏、快捷键提示与界面美化
local map = vim.keymap.set

-- ── 1. 文件类型图标 ─────────────────────────────
require("nvim-web-devicons").setup({ default = true })

-- ── 2. Snacks.nvim 现代基础套件（Dashboard / 缩进线 / 通知 / 终端 / LazyGit / Zen） ──
local snacks = require("snacks")
snacks.setup({
  bigfile = { enabled = true },
  quickfile = { enabled = true },
  bufdelete = { enabled = true },
  input = { enabled = true },
  notifier = {
    enabled = true,
    timeout = 3000,
    style = "compact",
  },
  indent = {
    enabled = true,
    animate = { enabled = false }, -- 零动画延迟，响应更跟手
    filter = function(buf)
      return vim.g.snacks_indent ~= false
        and vim.b[buf].snacks_indent ~= false
        and vim.bo[buf].buftype == ""
        and not vim.tbl_contains({ "markdown", "text", "help" }, vim.bo[buf].filetype)
    end,
  },
  words = {
    enabled = true,
    filter = function(buf)
      return vim.g.snacks_words ~= false
        and vim.b[buf].snacks_words ~= false
        and not vim.tbl_contains({ "markdown", "text", "help" }, vim.bo[buf].filetype)
    end,
  },
  lazygit = { enabled = true },
  terminal = {
    enabled = true,
    win = { style = "float", border = "rounded" },
  },
  zen = { enabled = true },
  dashboard = {
    enabled = true,
    preset = {
      header = [[
 ███╗   ██╗███████╗ ██████╗ ██╗   ██╗██╗███╗   ███╗
 ████╗  ██║██╔════╝██╔═══██╗██║   ██║██║████╗ ████║
 ██╔██╗ ██║█████╗  ██║   ██║██║   ██║██║██╔████╔██║
 ██║╚██╗██║██╔══╝  ██║   ██║╚██╗ ██╔╝██║██║╚██╔╝██║
 ██║ ╚████║███████╗╚██████╔╝ ╚████╔╝ ██║██║ ╚═╝ ██║
 ╚═╝  ╚═══╝╚══════╝ ╚═════╝   ╚═══╝  ╚═╝╚═╝     ╚═╝]],
      keys = {
        { icon = " ", key = "f", desc = "查找文件 (Find File)", action = ":Telescope find_files" },
        { icon = " ", key = "g", desc = "全局搜词 (Live Grep)", action = ":Telescope live_grep" },
        { icon = " ", key = "r", desc = "最近文件 (Recent Files)", action = ":Telescope oldfiles" },
        { icon = " ", key = "e", desc = "打开文件树 (Explorer)", action = ":Neotree toggle" },
        { icon = " ", key = "s", desc = "恢复上次会话 (Restore Session)", action = function() require("persistence").load() end },
        { icon = "󰊢 ", key = "l", desc = "LazyGit 版本管理", action = function() Snacks.lazygit() end },
        { icon = " ", key = "h", desc = "Neovim 新手使用指南 (NEOVIM.md)", action = ":edit ~/nixos-config/docs/NEOVIM.md" },
        { icon = " ", key = "q", desc = "退出 (Quit)", action = ":qa" },
      },
    },
    sections = {
      { section = "header" },
      { section = "keys", gap = 1, padding = 1 },
      { icon = " ", title = "最近打开的文件", section = "recent_files", indent = 2, padding = 1 },
    },
  },
})

-- Snacks 常用快捷键
map("n", "<leader>bd", function() Snacks.bufdelete() end, { desc = "关闭当前标签页（不破坏分屏）" })
map("n", "<leader>bo", function() Snacks.bufdelete.other() end, { desc = "关闭其他所有标签页" })
map("n", "<leader>gg", function() Snacks.lazygit() end, { desc = "打开 LazyGit 浮窗" })
map({ "n", "t" }, "<C-\\>", function() Snacks.terminal.toggle() end, { desc = "开关浮动终端" })
map("n", "<leader>tt", function() Snacks.terminal.toggle() end, { desc = "开关浮动终端" })
map("n", "<leader>un", function() Snacks.notifier.show_history() end, { desc = "查看历史通知" })
map("n", "<leader>uz", function() Snacks.zen() end, { desc = "切换 Zen 专注模式" })
map("n", "]]", function() Snacks.words.jump(vim.v.count1) end, { desc = "跳到下一个同名引用" })
map("n", "[[", function() Snacks.words.jump(-vim.v.count1) end, { desc = "跳到上一个同名引用" })

-- ── 3. 顶部标签页栏 (Bufferline) ────────────────
require("bufferline").setup({
  options = {
    diagnostics = "nvim_lsp",
    always_show_bufferline = false, -- 仅打开多个文件时显示，单文件更清爽
    close_command = function(n) Snacks.bufdelete(n) end,
    right_mouse_command = function(n) Snacks.bufdelete(n) end,
    offsets = {
      {
        filetype = "neo-tree",
        text = "File Explorer",
        highlight = "Directory",
        text_align = "left",
        separator = true,
      },
    },
    diagnostics_indicator = function(_, _, diag)
      local icons = { error = " ", warning = " " }
      local ret = (diag.error and icons.error .. diag.error .. " " or "")
        .. (diag.warning and icons.warning .. diag.warning or "")
      return vim.trim(ret)
    end,
  },
})

map("n", "<leader>bp", "<cmd>BufferLineTogglePin<CR>", { desc = "固定/取消固定当前标签页" })
map("n", "<leader>bP", "<cmd>BufferLineGroupClose ungrouped<CR>", { desc = "关闭所有未固定标签页" })

-- ── 4. 底部专业状态栏 (Lualine) ─────────────────
local function lsp_clients()
  local clients = vim.lsp.get_clients({ bufnr = 0 })
  if #clients == 0 then
    return ""
  end
  local names = {}
  for _, c in ipairs(clients) do
    table.insert(names, c.name)
  end
  return " " .. table.concat(names, ", ")
end

require("lualine").setup({
  options = {
    theme = "catppuccin-nvim",
    globalstatus = true,
    component_separators = { left = "│", right = "│" },
    section_separators = { left = "", right = "" },
    disabled_filetypes = { statusline = { "snacks_dashboard" } },
  },
  sections = {
    lualine_a = { { "mode", icon = "" } },
    lualine_b = { "branch", "diff" },
    lualine_c = {
      { "filetype", icon_only = true, separator = "", padding = { left = 1, right = 0 } },
      { "filename", path = 1, symbols = { modified = " ●", readonly = " ", unnamed = "[未命名]" } },
    },
    lualine_x = {
      { "diagnostics", symbols = { error = " ", warn = " ", info = " ", hint = "󰌵 " } },
      { lsp_clients, color = { fg = "#a6e3a1" } },
    },
    lualine_y = { "encoding", "progress" },
    lualine_z = { "location" },
  },
})

-- ── 5. Which-Key 实时快捷键提示菜单（初学者救星） ──
local wk = require("which-key")
wk.setup({
  preset = "modern",
  delay = 300,
  win = { border = "rounded" },
})

wk.add({
  { "<leader>b", group = "标签页 (Buffer)" },
  { "<leader>c", group = "代码与 LSP (Code)" },
  { "<leader>f", group = "查找与搜索 (Find)" },
  { "<leader>g", group = "Git 版本控制" },
  { "<leader>m", group = "Markdown 实时预览与渲染" },
  { "<leader>q", group = "会话与退出 (Session/Quit)" },
  { "<leader>t", group = "终端 (Terminal)" },
  { "<leader>u", group = "界面与开关 (UI Toggles)" },
  { "<leader>w", group = "窗口与分屏 (Window)" },
  { "<leader>x", group = "问题与诊断面板 (Trouble)" },
  { "[", group = "跳到上一个..." },
  { "]", group = "跳到下一个..." },
  { "g", group = "跳转与代码操作 (Goto)" },
})

-- ── 6. Markdown 双模式实时阅览（按 FileType / 快捷键延迟初始化以加速冷启动） ──
local rm_loaded = false
local function ensure_render_markdown()
  if rm_loaded then
    return
  end
  rm_loaded = true
  vim.g.loaded_render_markdown = nil
  vim.g.render_markdown_config = {
    preset = "obsidian",
    render_modes = true,
    -- ADR-11: 普通模式 jk 翻阅关闭 anti_conceal 杜绝行宽跳动；配合 concealcursor="nc" 仅插入模式展开源码
    anti_conceal = { enabled = false },
    win_options = {
      conceallevel = { default = 0, rendered = 2 },
      concealcursor = { default = "", rendered = "nc" },
    },
    heading = {
      enabled = true,
      sign = true,
      icons = { "󰲡 ", "󰲣 ", "󰲥 ", "󰲧 ", "󰲩 ", "󰲫 " },
      width = "full",
    },
    code = {
      enabled = true,
      style = "full",
      width = "block",
      left_pad = 2,
      right_pad = 2,
      border = "thin",
    },
    pipe_table = {
      enabled = true,
      preset = "round",
      style = "full",
    },
    checkbox = { enabled = true },
    bullet = { enabled = true },
    link = { enabled = true },
    completions = {
      blink = { enabled = true },
    },
  }
  vim.cmd.runtime("plugin/render-markdown.lua")
end

local lp_loaded = false
local function ensure_live_preview()
  if lp_loaded then
    return
  end
  lp_loaded = true
  local ok_lp, livepreview = pcall(require, "livepreview.config")
  if ok_lp then
    livepreview.set({
      port = 5500,
      browser = "default",
      dynamic_root = true,
      sync_scroll = true,
      picker = "telescope",
    })
  end
end

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("sv8_lazy_markdown", { clear = true }),
  pattern = { "markdown", "quarto", "rmd", "html" },
  once = true,
  callback = function()
    ensure_render_markdown()
    ensure_live_preview()
  end,
})

local function toggle_render_markdown()
  ensure_render_markdown()
  vim.cmd("RenderMarkdown toggle")
end

map("n", "<leader>mm", toggle_render_markdown, { desc = "开关终端内 Obsidian 实时渲染" })
map("n", "<leader>um", toggle_render_markdown, { desc = "切换 Markdown 美化渲染" })
map("n", "<leader>mp", function()
  ensure_live_preview()
  vim.cmd("LivePreview start")
end, { desc = "在 Chrome 中实时预览 Markdown (图片/公式/Mermaid)" })
map("n", "<leader>mP", function()
  ensure_live_preview()
  vim.cmd("LivePreview close")
end, { desc = "关闭 Markdown 浏览器预览服务" })

-- ── 7. 十六进制颜色实时色块预览（首份文件加载后延迟挂载，避免拖慢空启动） ──
vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
  group = vim.api.nvim_create_augroup("sv8_lazy_colorizer", { clear = true }),
  once = true,
  callback = function(ev)
    vim.schedule(function()
      local ok_colorizer, colorizer = pcall(require, "colorizer")
      if ok_colorizer then
        colorizer.setup({
          user_default_options = {
            names = false, -- 避免把普通英文单词如 Blue/Red 误高亮
          },
        })
        if vim.api.nvim_buf_is_valid(ev.buf) then
          pcall(colorizer.attach_to_buffer, ev.buf)
        end
      end
    end)
  end,
})
