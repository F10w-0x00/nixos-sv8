-- lua/config/autocmds.lua — 提升日常丝滑度的自动事件处理
local augroup = function(name)
  return vim.api.nvim_create_augroup("user_" .. name, { clear = true })
end

-- 1. 复制 (yank) 时短暂高亮选中区域，给出清晰视觉反馈
vim.api.nvim_create_autocmd("TextYankPost", {
  group = augroup("highlight_yank"),
  callback = function()
    vim.hl.on_yank({ timeout = 180 })
  end,
})

-- 2. 重新打开文件时自动恢复上次光标位置（排除 git 提交信息等临时文件）
vim.api.nvim_create_autocmd("BufReadPost", {
  group = augroup("last_loc"),
  callback = function(event)
    local exclude = { "gitcommit", "gitrebase" }
    local buf = event.buf
    if vim.tbl_contains(exclude, vim.bo[buf].filetype) then
      return
    end
    local mark = vim.api.nvim_buf_get_mark(buf, '"')
    local lcount = vim.api.nvim_buf_line_count(buf)
    if mark[1] > 0 and mark[1] <= lcount then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- 3. 辅助窗口（帮助文档、Quickfix、健康检查、通知等）直接按 q 一键关闭
vim.api.nvim_create_autocmd("FileType", {
  group = augroup("close_with_q"),
  pattern = {
    "help",
    "qf",
    "checkhealth",
    "man",
    "lspinfo",
    "notify",
    "startuptime",
    "gitsigns-blame",
  },
  callback = function(event)
    vim.bo[event.buf].buflisted = false
    vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = event.buf, silent = true, desc = "关闭辅助窗口" })
  end,
})

-- 4. 终端窗口尺寸变化时自动均衡调整分屏比例
vim.api.nvim_create_autocmd("VimResized", {
  group = augroup("resize_splits"),
  callback = function()
    local current_tab = vim.fn.tabpagenr()
    vim.cmd("tabdo wincmd =")
    vim.cmd("tabnext " .. current_tab)
  end,
})

-- 5. 切回窗口或停止输入时检查文件是否在外部被修改
vim.api.nvim_create_autocmd({ "FocusGained", "TermClose", "TermLeave" }, {
  group = augroup("checktime"),
  callback = function()
    if vim.o.buftype ~= "nofile" then
      vim.cmd("checktime")
    end
  end,
})

-- 6. 保存新文件时若父目录不存在，自动创建目录（告别 E212 报错）
vim.api.nvim_create_autocmd("BufWritePre", {
  group = augroup("auto_create_dir"),
  callback = function(event)
    if event.match:match("^%w%w+:[\\/][\\/]") then
      return
    end
    local file = vim.uv.fs_realpath(event.match) or event.match
    vim.fn.mkdir(vim.fn.fnamemodify(file, ":p:h"), "p")
  end,
})

-- 7. 针对 4 空格惯例语言（Python / C / C++ / Rust / Java）自动切换缩进宽度
vim.api.nvim_create_autocmd("FileType", {
  group = augroup("indent_4"),
  pattern = { "python", "c", "cpp", "rust", "java" },
  callback = function()
    vim.opt_local.shiftwidth = 4
    vim.opt_local.tabstop = 4
    vim.opt_local.softtabstop = 4
  end,
})

-- Go 语言官方规范使用真实 Tab (宽度 4)
vim.api.nvim_create_autocmd("FileType", {
  group = augroup("indent_go"),
  pattern = { "go" },
  callback = function()
    vim.opt_local.expandtab = false
    vim.opt_local.shiftwidth = 4
    vim.opt_local.tabstop = 4
    vim.opt_local.softtabstop = 4
  end,
})

-- 8. Markdown / 纯文本文件自动开启软折行；Markdown 关闭 Treesitter 动态折叠计算以保证 jk 极速滚动
vim.api.nvim_create_autocmd("FileType", {
  group = augroup("wrap_text"),
  pattern = { "markdown", "text", "gitcommit" },
  callback = function(event)
    vim.opt_local.wrap = true
    if vim.bo[event.buf].filetype == "markdown" then
      vim.opt_local.conceallevel = 2
      vim.opt_local.concealcursor = "nc"
      vim.opt_local.foldmethod = "manual"
    end
  end,
})

-- 9. Fcitx5 智能中英联动：离开插入/命令行模式自动切回英文防 Normal 快捷键失灵，重进插入模式按需恢复中文
if vim.fn.executable("fcitx5-remote") == 1 and vim.env.DISPLAY then
  local ime_group = augroup("fcitx5_auto_switch")
  local ime_was_active = false

  vim.api.nvim_create_autocmd("InsertLeave", {
    group = ime_group,
    callback = function()
      vim.system({ "fcitx5-remote" }, { text = true }, function(res)
        if res.code == 0 and vim.trim(res.stdout or "") == "2" then
          ime_was_active = true
          vim.system({ "fcitx5-remote", "-c" })
        else
          ime_was_active = false
        end
      end)
    end,
  })

  vim.api.nvim_create_autocmd("InsertEnter", {
    group = ime_group,
    callback = function()
      if ime_was_active then
        ime_was_active = false
        vim.system({ "fcitx5-remote", "-o" })
      end
    end,
  })

  vim.api.nvim_create_autocmd("CmdlineLeave", {
    group = ime_group,
    callback = function()
      vim.system({ "fcitx5-remote", "-c" })
    end,
  })
end
