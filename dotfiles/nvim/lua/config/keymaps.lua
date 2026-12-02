-- lua/config/keymaps.lua — 符合人体工学与直觉的基础键位映射
local map = vim.keymap.set

-- ── 1. 基础流畅移动（折行状态下也能逐视觉行上下移动） ──
map({ "n", "x" }, "j", "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true, desc = "向下移动" })
map({ "n", "x" }, "k", "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true, desc = "向上移动" })

-- 翻页与搜索跳转后自动将光标居中，眼睛不再到处找光标
map("n", "<C-d>", "<C-d>zz", { desc = "向下半页并居中" })
map("n", "<C-u>", "<C-u>zz", { desc = "向上半页并居中" })
map("n", "n", "nzzzv", { desc = "下一个搜索匹配并居中" })
map("n", "N", "Nzzzv", { desc = "上一个搜索匹配并居中" })

-- ── 2. Esc 清除搜索高亮 & 快速退出插入模式 ──────
map({ "i", "n" }, "<Esc>", "<cmd>noh<CR><Esc>", { desc = "清除搜索高亮并返回普通模式" })

-- ── 3. 保存与退出（兼容主流编辑器习惯 Ctrl+S） ──
map({ "i", "x", "n", "s" }, "<C-s>", "<cmd>w<CR><Esc>", { desc = "保存当前文件" })
map("n", "<leader>qq", "<cmd>qa<CR>", { desc = "退出 Neovim" })

-- ── 4. 分屏窗口导航与管理 ───────────────────────
map("n", "<C-h>", "<C-w>h", { desc = "切换到左侧窗口" })
map("n", "<C-j>", "<C-w>j", { desc = "切换到下方窗口" })
map("n", "<C-k>", "<C-w>k", { desc = "切换到上方窗口" })
map("n", "<C-l>", "<C-w>l", { desc = "切换到右侧窗口" })

-- Ctrl + 方向键微调窗口宽高
map("n", "<C-Up>", "<cmd>resize +2<CR>", { desc = "增加窗口高度" })
map("n", "<C-Down>", "<cmd>resize -2<CR>", { desc = "减小窗口高度" })
map("n", "<C-Left>", "<cmd>vertical resize -4<CR>", { desc = "减小窗口宽度" })
map("n", "<C-Right>", "<cmd>vertical resize +4<CR>", { desc = "增加窗口宽度" })

map("n", "<leader>wv", "<C-w>v", { desc = "左右竖向分屏" })
map("n", "<leader>ws", "<C-w>s", { desc = "上下横向分屏" })
map("n", "<leader>wc", "<C-w>c", { desc = "关闭当前窗口" })
map("n", "<leader>wo", "<C-w>o", { desc = "仅保留当前窗口" })
map("n", "<leader>w=", "<C-w>=", { desc = "所有窗口等宽均分" })

-- ── 5. 顶部标签页 (Buffer) 快速切换 ─────────────
map("n", "<S-h>", "<cmd>bprevious<CR>", { desc = "切换到上一个标签页" })
map("n", "<S-l>", "<cmd>bnext<CR>", { desc = "切换到下一个标签页" })
map("n", "[b", "<cmd>bprevious<CR>", { desc = "上一个标签页" })
map("n", "]b", "<cmd>bnext<CR>", { desc = "下一个标签页" })

-- ── 6. 专业编辑手感增强 ─────────────────────────
-- Alt+j / Alt+k 像 VS Code 一样上下整行搬移代码
map("n", "<A-j>", "<cmd>execute 'move .+' . v:count1<CR>==", { desc = "当前行下移" })
map("n", "<A-k>", "<cmd>execute 'move .-' . (v:count1 + 1)<CR>==", { desc = "当前行上移" })
map("i", "<A-j>", "<Esc><cmd>m .+1<CR>==gi", { desc = "当前行下移" })
map("i", "<A-k>", "<Esc><cmd>m .-2<CR>==gi", { desc = "当前行上移" })
map("v", "<A-j>", ":<C-u>execute \"'<,'>move '>+\" . v:count1<CR>gv=gv", { desc = "选中块下移" })
map("v", "<A-k>", ":<C-u>execute \"'<,'>move '<-\" . (v:count1 + 1)<CR>gv=gv", { desc = "选中块上移" })

-- 可视模式缩进后保持选中状态，方便连续多次缩进
map("v", "<", "<gv", { desc = "向左缩进并保持选中" })
map("v", ">", ">gv", { desc = "向右缩进并保持选中" })

-- 可视模式覆盖粘贴时不污染剪贴板（防止原复制内容被覆盖掉）
map("x", "p", '"_dP', { desc = "覆盖粘贴（保留原剪贴板内容）" })

-- ── 7. 诊断信息快速跳转与浮窗查看 ───────────────
map("n", "<leader>cd", vim.diagnostic.open_float, { desc = "浮窗查看当前行诊断详情" })
map("n", "]d", function()
  vim.diagnostic.jump({ count = 1, float = true })
end, { desc = "跳到下一个诊断" })
map("n", "[d", function()
  vim.diagnostic.jump({ count = -1, float = true })
end, { desc = "跳到上一个诊断" })
map("n", "]e", function()
  vim.diagnostic.jump({ count = 1, severity = vim.diagnostic.severity.ERROR, float = true })
end, { desc = "跳到下一个错误 (Error)" })
map("n", "[e", function()
  vim.diagnostic.jump({ count = -1, severity = vim.diagnostic.severity.ERROR, float = true })
end, { desc = "跳到上一个错误 (Error)" })

-- ── 8. 常用开关 (UI Toggles) ────────────────────
map("n", "<leader>uw", function()
  vim.wo.wrap = not vim.wo.wrap
  vim.notify("自动折行 (wrap): " .. (vim.wo.wrap and "开启" or "关闭"), vim.log.levels.INFO)
end, { desc = "切换自动折行" })

map("n", "<leader>uf", function()
  vim.g.autoformat = not vim.g.autoformat
  vim.notify("保存时自动格式化: " .. (vim.g.autoformat and "开启" or "关闭"), vim.log.levels.INFO)
end, { desc = "切换保存时自动格式化" })

map("n", "<leader>uh", function()
  local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = 0 })
  vim.lsp.inlay_hint.enable(not enabled, { bufnr = 0 })
  vim.notify("LSP 内联类型提示: " .. (not enabled and "开启" or "关闭"), vim.log.levels.INFO)
end, { desc = "切换内联类型提示 (Inlay Hints)" })

-- ── 9. 内置终端模式快捷退出 ─────────────────────
map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "终端切回普通模式" })
map("t", "<C-h>", "<cmd>wincmd h<CR>", { desc = "终端切到左窗口" })
map("t", "<C-j>", "<cmd>wincmd j<CR>", { desc = "终端切到下窗口" })
map("t", "<C-k>", "<cmd>wincmd k<CR>", { desc = "终端切到上窗口" })
map("t", "<C-l>", "<cmd>wincmd l<CR>", { desc = "终端切到右窗口" })
