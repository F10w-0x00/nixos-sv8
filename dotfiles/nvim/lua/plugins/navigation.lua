-- lua/plugins/navigation.lua — 文件树、极速搜索、全屏瞬移、代码大纲与会话
local map = vim.keymap.set

-- ── 1. Neo-tree 左侧文件树（VS Code 风格） ──────
require("neo-tree").setup({
  close_if_last_window = true,
  popup_border_style = "rounded",
  filesystem = {
    follow_current_file = { enabled = true },
    hijack_netrw_behavior = "open_default",
    use_libuv_file_watcher = true,
    filtered_items = {
      hide_dotfiles = false,
      hide_gitignored = true,
      hide_by_name = { ".git", "node_modules", "__pycache__", ".venv" },
    },
  },
  window = {
    width = 32,
    mappings = {
      ["<space>"] = "none", -- 不与 Leader 键冲突
      ["l"] = "open",
      ["h"] = "close_node",
    },
  },
})

map("n", "<leader>e", "<cmd>Neotree toggle<CR>", { desc = "开关左侧文件树 (Neo-tree)" })
map("n", "<leader>E", "<cmd>Neotree reveal<CR>", { desc = "在文件树中定位当前文件" })

-- ── 2. Oil.nvim 缓冲区式目录编辑（按 - 键呼出） ─
require("oil").setup({
  default_file_explorer = false, -- 保留 Neo-tree 为默认目录视图，按 - 按需呼出 Oil
  delete_to_trash = true,
  view_options = {
    show_hidden = true,
  },
  float = {
    border = "rounded",
  },
})
map("n", "-", "<cmd>Oil<CR>", { desc = "用 Oil 编辑当前目录" })

-- ── 3. Telescope 模糊搜索中枢 + FZF C 加速 ──────
local telescope = require("telescope")
local actions = require("telescope.actions")

telescope.setup({
  defaults = {
    prompt_prefix = "  ",
    selection_caret = "❯ ",
    path_display = { "truncate" },
    sorting_strategy = "ascending",
    layout_config = {
      horizontal = { prompt_position = "top", preview_width = 0.55 },
      width = 0.88,
      height = 0.82,
    },
    mappings = {
      i = {
        ["<C-j>"] = actions.move_selection_next,
        ["<C-k>"] = actions.move_selection_previous,
        ["<Esc>"] = actions.close,
      },
    },
  },
  pickers = {
    find_files = {
      hidden = true,
      find_command = { "fd", "--type", "f", "--strip-cwd-prefix", "--exclude", ".git" },
    },
  },
})

pcall(telescope.load_extension, "fzf")

local builtin = require("telescope.builtin")
map("n", "<leader><Space>", builtin.find_files, { desc = "快速查找文件" })
map("n", "<leader>ff", builtin.find_files, { desc = "查找文件 (fd)" })
map("n", "<leader>fg", builtin.live_grep, { desc = "全局搜索文本内容 (ripgrep)" })
map("n", "<leader>fw", builtin.grep_string, { desc = "全局搜索光标下单词" })
map("n", "<leader>fb", builtin.buffers, { desc = "切换已打开文件 (Buffers)" })
map("n", "<leader>fr", builtin.oldfiles, { desc = "最近打开的文件" })
map("n", "<leader>fh", builtin.help_tags, { desc = "搜索 Neovim 帮助文档" })
map("n", "<leader>fk", builtin.keymaps, { desc = "搜索全部快捷键" })
map("n", "<leader>fs", builtin.lsp_document_symbols, { desc = "搜索当前文件函数/类符号" })
map("n", "<leader>fd", builtin.diagnostics, { desc = "搜索全项目诊断错误" })
map("n", "<leader>fc", builtin.commands, { desc = "搜索可执行命令" })

-- ── 4. Flash.nvim 全屏 2 键极速跳转 ─────────────
local flash = require("flash")
flash.setup({})
map({ "n", "x", "o" }, "s", function() flash.jump() end, { desc = "Flash 极速跳转" })
map({ "n", "x", "o" }, "S", function() flash.treesitter() end, { desc = "Flash 按语法块选中" })

-- ── 5. Aerial 右侧代码大纲视图（按命令 / 快捷键延迟初始化） ──
local aerial_loaded = false
local function ensure_aerial()
  if aerial_loaded then
    return
  end
  aerial_loaded = true
  pcall(vim.api.nvim_del_user_command, "AerialToggle")
  require("aerial").setup({
    layout = {
      default_direction = "prefer_right",
      min_width = 28,
    },
    attach_mode = "global",
    show_guides = true,
  })
end

vim.api.nvim_create_user_command("AerialToggle", function(opts)
  ensure_aerial()
  local cmd = "AerialToggle" .. (opts.bang and "!" or "")
  if opts.args ~= "" then
    cmd = cmd .. " " .. opts.args
  end
  vim.cmd(cmd)
end, { bang = true, nargs = "*" })

map("n", "<leader>cs", function()
  ensure_aerial()
  vim.cmd("AerialToggle!")
end, { desc = "开关右侧代码大纲 (Outline)" })

-- ── 6. Persistence 工作区会话保存与恢复 ─────────
local persistence = require("persistence")
persistence.setup({})
map("n", "<leader>qs", function() persistence.load() end, { desc = "恢复当前目录上次会话" })
map("n", "<leader>ql", function() persistence.load({ last = true }) end, { desc = "恢复最近一次会话" })
map("n", "<leader>qd", function() persistence.stop() end, { desc = "本次退出不保存会话" })
