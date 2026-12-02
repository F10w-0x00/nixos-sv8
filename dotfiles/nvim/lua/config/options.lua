-- lua/config/options.lua — 现代化编辑器核心基础设置
local opt = vim.opt

-- ── 显示与行号 ──────────────────────────────────
opt.number = true          -- 显示当前行绝对行号
opt.relativenumber = true  -- 其余行显示相对行号（方便 5j / 10k 精准跳转）
opt.cursorline = true      -- 高亮光标所在行
opt.signcolumn = "yes"     -- 始终预留左侧诊断/Git 标记列，避免画面左右跳动
opt.termguicolors = true   -- 开启 24-bit 真彩色（配合 Alacritty Catppuccin Mocha）
opt.showmode = false       -- 模式已由底部 Lualine 精美显示，隐藏原生重复提示
opt.laststatus = 3         -- 全局单一底部状态栏（多窗口分屏时更清爽）
opt.cmdheight = 1          -- 命令行高度
opt.pumheight = 12         -- 补全弹窗最大条目数
opt.scrolloff = 8          -- 上下滚动时光标距边缘保持至少 8 行视野
opt.sidescrolloff = 8      -- 左右滚动边距
opt.wrap = false           -- 默认不自动折行（可用 <leader>uw 一键切换）
opt.linebreak = true       -- 开启折行时按完整单词断开
opt.fillchars = { eob = " " } -- 隐藏文件末尾多余的 ~ 波浪号

-- ── 缩进与制表符 ────────────────────────────────
opt.expandtab = true       -- Tab 转为空格
opt.shiftwidth = 2         -- 默认缩进 2 空格（Python/C/Rust 在 autocmds 中自动切为 4）
opt.tabstop = 2            -- Tab 显示宽度
opt.softtabstop = 2
opt.smartindent = true     -- 自动智能缩进
opt.shiftround = true      -- 缩进对齐到 shiftwidth 的整数倍

-- ── 搜索体验 ────────────────────────────────────
opt.ignorecase = true      -- 搜索默认忽略大小写
opt.smartcase = true       -- 搜索词含大写字母时自动区分大小写
opt.hlsearch = true        -- 高亮匹配项（普通模式按 Esc 一键清除）
opt.incsearch = true       -- 输入时实时预览匹配位置
opt.inccommand = "split"   -- 替换 (%s/old/new/g) 时实时分屏预览所有改动

-- ── 系统集成与交互 ──────────────────────────────
opt.clipboard = "unnamedplus" -- 无缝打通系统剪贴板 (xclip)：y 复制外部可直接 Ctrl+V
opt.mouse = "a"               -- 允许鼠标滚动、点击定位与拖拽调整分屏大小（对初学者友好）
opt.confirm = true            -- 未保存退出时弹出确认提示而非直接报错阻止
opt.splitright = true         -- 竖向分屏默认开在右侧
opt.splitbelow = true         -- 横向分屏默认开在下方

-- ── 撤销历史、性能与文件监控 ────────────────────
opt.undofile = true        -- 持久化撤销历史：关掉文件重新打开依然能 u 撤销！
opt.undolevels = 10000
opt.swapfile = false       -- 禁用恼人的 .swp 交换文件
opt.backup = false
opt.autoread = true        -- 外部程序（如 git/claude）修改文件后自动重载
opt.updatetime = 200       -- 加快诊断与 Git 标记刷新速度（默认 4000ms 太慢）
opt.timeoutlen = 300       -- 快捷键组合等待时间（300ms 后弹出 Which-Key 提示）

-- ── 代码折叠（基于 Treesitter，默认全部展开） ───
opt.foldmethod = "expr"
opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
opt.foldlevel = 99         -- 打开文件时不自动折叠代码
opt.foldlevelstart = 99
opt.foldenable = true

-- ── 不可见空白字符微弱提示 ──────────────────────
opt.list = true
opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }

-- ── 全局保存时自动格式化开关（默认开启，可 <leader>uf 切换） ──
vim.g.autoformat = true
