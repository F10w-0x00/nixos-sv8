# Neovim 专业开发环境新手全指南 (NEOVIM)

本文档面向 **Neovim 零基础或刚上手的初学者**，详细介绍本机（CF-SV8 / NixOS）已经为你配置好的**声明式专业 Neovim IDE** 的核心理念、基础操作、全部快捷键、语言支持、7 天上手路线以及自定义排障方法。

> [!TIP]
> **给新手的定心丸：你完全不需要死记硬背所有快捷键！**
> 1. 在普通模式下按下 **`Space`（空格键）** 停顿 0.3 秒，屏幕底部会自动弹出中文分组的 **Which-Key 实时快捷键菜单**，想做什么直接看提示按即可。
> 2. 忘记某个功能怎么按？随时按 **`Space` → `f` → `k`** 搜索全部快捷键，或直接输入 `nvim` 在欢迎界面按 **`h`** 随时打开本文档（内置 Markdown 实时美化渲染）。
> 3. 本配置已开启**完整鼠标支持**（滚轮、点击定位、点击顶部标签页、拖拽分屏边框）与**系统剪贴板无缝打通**，你可以平滑从 VS Code 过渡，边用边熟。

## 目录索引

- [一、 这套 Neovim 已经为你装好了什么](#一-这套-neovim-已经为你装好了什么)
- [二、 第一天必会：4 大模式与防困救命键](#二-第一天必会4-大模式与防困救命键)
- [三、 Vim 灵魂心法：移动、组合键与文本对象](#三-vim-灵魂心法移动组合键与文本对象)
- [四、 现代 IDE 核心功能与快捷键大全](#四-现代-ide-核心功能与快捷键大全)
  - [1. 启动仪表盘与文件浏览 (Neo-tree & Oil)](#1-启动仪表盘与文件浏览-neo-tree--oil)
  - [2. 极速模糊搜索 (Telescope)](#2-极速模糊搜索-telescope)
  - [3. 标签页 (Buffer) 与分屏窗口 (Window)](#3-标签页-buffer-与分屏窗口-window)
  - [4. 智能补全与代码片段 (Blink.cmp)](#4-智能补全与代码片段-blinkcmp)
  - [5. LSP 代码理解、跳转与重构](#5-lsp-代码理解跳转与重构)
  - [6. 错误诊断面板与自动格式化 (Trouble & Conform)](#6-错误诊断面板与自动格式化-trouble--conform)
  - [7. Git 版本控制全家桶 (Gitsigns / Diffview / LazyGit)](#7-git-版本控制全家桶-gitsigns--diffview--lazygit)
  - [8. 内置终端、会话恢复与界面开关](#8-内置终端会话恢复与界面开关)
  - [9. 像 Obsidian 一样实时阅览 Markdown（双模式）](#9-像-obsidian-一样实时阅览-markdown双模式)
- [五、 预装全栈语言支持清单（开箱即用）](#五-预装全栈语言支持清单开箱即用)
- [六、 新手 7 天零痛苦上手路线与实战演练](#六-新手-7-天零痛苦上手路线与实战演练)
- [七、 配置文件地图、个性化修改与排障自检](#七-配置文件地图个性化修改与排障自检)

---

## 一、 这套 Neovim 已经为你装好了什么

与传统教程需要手动折腾 `lazy.nvim`、`mason.nvim`（在 NixOS 上常因动态链接库缺失报错）不同，本机 Neovim 通过 [modules/neovim.nix](../modules/neovim.nix) 采用 **100% NixOS 声明式预构建**：

- **零网络下载 / 零 Mason 报错**：全部插件、38 门 Treesitter 语法解析器、19 个主流语言服务器 (LSP) 与格式化器均随 `rebuild` 预编译进系统，断网秒开，换新机（`hosts/template`）也能一键复现。
- **全局视觉统一**：与 Alacritty、Starship、VS Code 统一的 **Catppuccin Mocha** 配色 + **JetBrainsMono Nerd Font** 图标。
- **现代 IDE 全部能力**：启动仪表盘、左侧文件树、顶部标签栏、底部 LSP 状态栏、吸顶函数名、Rust 极速补全、保存自动格式化、行内 Git 标记、LazyGit 浮窗、Markdown 美化渲染。
- **保留原生 `vim`**：全局默认 `EDITOR=nvim`，同时保留轻量原生 `vim` 作为系统救援编辑器，互不干扰。

---

## 二、 第一天必会：4 大模式与防困救命键

Neovim 与普通编辑器最大的区别是**分模式操作**——大多数时候你的键盘用来“操控代码”，只在需要打字时才切到“输入文字”模式。

```text
                按 i / a / o / s
  ┌───────────┐ ───────────────▶ ┌───────────┐
  │ 普通模式  │                  │ 插入模式  │  (像普通记事本一样打字)
  │ (Normal)  │ ◀─────────────── │ (Insert)  │
  └───────────┘      按 Esc      └───────────┘
     │     │
  v/V/C-v  │  按 : (冒号)
     ▼     ▼
┌────────┐ ┌───────────┐
│可视模式│ │ 命令行模式│  (输入 :w 保存、:q 退出、:%s 替换等)
│(Visual)│ │ (Command) │
└────────┘ └───────────┘
  (按 Esc 随时回到普通模式)
```

> [!IMPORTANT]
> **新手黄金法则**：无论你在哪、屏幕看起来出了什么状况，**先连按两下 `Esc`**，左下角状态栏变成蓝色 `NORMAL`（普通模式），你就回到了绝对安全的状态！

### 1. 进入插入模式的 6 个常用姿势（在普通模式下按）

| 按键 | 英文助记 | 效果 |
| :--- | :--- | :--- |
| **`i`** | **i**nsert | 在光标**前面**开始打字（最常用） |
| **`a`** | **a**ppend | 在光标**后面**开始打字 |
| **`I`** | 大写 I | 跳到本行**第一个非空字符**并开始打字 |
| **`A`** | 大写 A | 跳到本行**末尾**并开始打字（补分号神器） |
| **`o`** | **o**pen below | 在当前行**下方**新开一行并开始打字 |
| **`O`** | **O**pen above | 在当前行**上方**新开一行并开始打字 |

### 2. 保存、退出与撤销（防困救命键）

| 操作 | 按键 / 命令 | 说明 |
| :--- | :--- | :--- |
| **保存当前文件** | **`Ctrl + s`** 或 `:w` + 回车 | 本配置已映射 `Ctrl+s`，普通/插入模式都能直接保存并触发自动格式化 |
| **退出当前窗口** | `:q` + 回车 | 未修改文件直接退出；有修改会贴心弹窗询问是否保存 |
| **保存并退出** | `:wq` 或 **`ZZ`**（大写） | 最快捷的保存退出 |
| **放弃修改强制退出** | `:q!` + 回车 | 改乱了不想保存时的安全出口 |
| **退出整个 Neovim** | **`Space` → `q` → `q`** 或 `:qa` | 一次性退出所有分屏与标签 |
| **撤销 (Undo)** | **`u`** | 本配置开启了**持久化撤销**：关掉文件明天重开依然能按 `u` 撤销！ |
| **重做 (Redo)** | **`Ctrl + r`** | 撤销过头了按它恢复 |
| **关闭帮助/预览/诊断小窗** | **`q`** | 帮助文档、诊断、Quickfix、Git Blame 等辅助窗口直接按 `q` 秒关 |
| **清除搜索黄色高亮** | **`Esc`** | 搜完词满屏高亮？普通模式按一下 `Esc` 立刻清爽 |

---

## 三、 Vim 灵魂心法：移动、组合键与文本对象

### 1. 光标移动（从基础到极速瞬移）

| 场景 | 按键 | 说明 |
| :--- | :--- | :--- |
| **上下左右** | `h` `j` `k` `l`（或方向键） | `h` 左、`j` 下（长得像向下钩）、`k` 上、`l` 右；新手初期用方向键完全没问题 |
| **按单词跳转** | `w` / `b` / `e` | `w` 下个词首、`b` 上个词首、`e` 词尾（比狂按左右快十倍） |
| **行首 / 行尾** | `0` / `^` / `$` | `0` 绝对行首、`^` 首个非空字符、`$` 行尾 |
| **文件顶 / 底** | `gg` / `G` | `gg` 第一行、`G` 最后一行、`50G` 跳到第 50 行 |
| **搭配相对行号跳行** | `数字 + j/k` | 例：看左侧相对行号是 `8`，敲 `8j` 一步精准落到下面第 8 行 |
| **半页滚动（自动居中）** | `Ctrl + d` / `Ctrl + u` | 向下 / 向上翻半页，光标自动锁定在屏幕正中央 |
| **括号配对跳转** | `%` | 光标在 `(`、`[`、`{` 上按 `%` 瞬间跳到匹配的另一半括号 |
| **页内搜索** | `/关键词` + 回车 | 按 `n` 跳下一个匹配，`N` 跳上一个；光标放单词上按 `*` 直接搜该词 |
| **全屏 2 键极速瞬移** | **`s`** (Flash.nvim) | **必学神技！** 按 `s` 后输入目标处任意 2 个字母，屏幕上会标出高亮跳转字母，按对应字母瞬间飞过去 |
| **函数 / 类间跳转** | **`]f` / `[f`**、**`]c` / `[c`** | 跳到下/上一个函数、下/上一个类或结构体（由 Treesitter 驱动） |
| **返回上次跳转前的位置** | **`Ctrl + o`** / **`Ctrl + i`** | 跳完定义 `gd` 想退回来？按 `Ctrl+o`（older）秒回原位，`Ctrl+i` 前进 |

### 2. Vim 语法公式：`[动词] + [范围]`（学会这个就入门了！）

不要把 Vim 命令当成几百个孤立按键，它们其实像英语句子一样自由组合：

- **常用动词 (Operator)**：
  - **`d`** (`delete`)：删除（同时放入剪贴板，相当于剪切）
  - **`c`** (`change`)：删除并**立刻进入插入模式**（修改内容最常用！）
  - **`y`** (`yank`)：复制（本配置已直通系统剪贴板，外面直接 `Ctrl+V`）
  - **`v`** (`visual`)：高亮选中
  - **`gc`** (`comment`)：注释 / 取消注释（Neovim 0.12 原生内置！）
- **常用范围 (Text Object)**：`i` = **inside（不含边界）**，`a` = **around（包含边界）**
  - `w`：一个单词（word）
  - `"` / `'` / `` ` ``：引号内的内容
  - `(` / `[` / `{`：小 / 中 / 大括号里的内容
  - `p`：一个段落
  - **`f`**（Treesitter 增强）：**整个函数！**
  - **`c`**（Treesitter 增强）：**整个类 / 结构体！**
  - **`a`**（Treesitter 增强）：**函数的某个参数！**

**高频实战组合示例（直接照着练）：**

| 按键组合 | 含义拆解 | 实际效果 |
| :--- | :--- | :--- |
| **`dd`** / **`yy`** / **`cc`** | 动词连按两次 = 操作整行 | 删除整行 / 复制整行 / 清空整行并开始输入 |
| **`p`** / **`P`** | paste | 在当前行下方 / 上方粘贴（选中文字后按 `p` 覆盖粘贴，且本配置保护原剪贴板不被覆盖） |
| **`ci"`** | change inside `"` | 清空双引号里的全部内容并直接打新字（光标只需在引号同一行即可！） |
| **`di(`** / **`da(`** | delete inside/around `(` | 清空括号内参数 / 连括号一起删掉 |
| **`yiw`** | yank inside word | 无论光标在单词哪个字母上，完整复制整个单词 |
| **`daf`** / **`yif`** | delete around / yank inside function | **删掉整个函数** / **复制整个函数体内部** |
| **`cia`** | change inside argument | 一键替换当前函数的这个参数 |
| **`gcc`** | comment line | 注释 / 取消注释当前行（可视模式选中多行按 `gc` 批量注释） |
| **`Alt + j`** / **`Alt + k`** | 整行搬移 | 像 VS Code 一样把当前行（或可视选中的多行）上下移动并自动对齐缩进 |
| **`.`**（英文句号） | 重复上次修改 | 刚做完一次 `ciw` 改词或 `dd` 删行，移到别处按 `.` 立刻复刻！ |
| **`ysiw"`** / **`cs"'`** / **`ds"`** | `nvim-surround` 包裹编辑 | 给当前单词套上双引号 / 把双引号改成单引号 / 剥掉外层双引号 |
| **`>`** / **`<`**（可视模式） | 缩进 | 选中多行后按 `>` 右缩进、`<` 左缩进（本配置保持选中状态，可连续多按几次） |

---

## 四、 现代 IDE 核心功能与快捷键大全

> [!NOTE]
> 下文所有 **`<leader>` 均代表空格键 `Space`**。例如 `<leader>ff` 就是依次轻按：`Space` → `f` → `f`（无需同时按住）。

### 1. 启动仪表盘与文件浏览 (Neo-tree & Oil)

直接敲 `nvim`（不带文件名）会打开 **Snacks Dashboard** 欢迎页，直接按单键即可行动：
- `f` 查找文件 · `g` 全局搜词 · `r` 最近文件 · `e` 文件树 · `s` 恢复上次会话 · `l` LazyGit · `h` 打开本指南 · `q` 退出。

| 快捷键 | 功能 | 说明 |
| :--- | :--- | :--- |
| **`Space + e`** | 开关左侧文件树 (Neo-tree) | 类似 VS Code 资源管理器，自动跟随当前打开文件 |
| **`Space + E`** | 在文件树中定位当前文件 | 找当前文件在项目哪个目录时很方便 |
| **`-`**（减号） | 打开 **Oil.nvim** 目录编辑器 | 把整个文件夹当普通文本一样编辑（批量改名、建文件、删文件，`:w` 保存即生效，删除进回收站） |

**Neo-tree 文件树窗口内的常用单键：**
- `Enter` / `l`：打开文件或展开文件夹 · `h`：折叠文件夹
- `a`：新建文件（名字末尾加 `/` 则新建文件夹） · `r`：重命名 · `d`：删除
- `c`：复制 · `m`：移动 · `y`：复制相对路径 · `H`：显示/隐藏 `.` 隐藏文件 · `?`：查看全部树内快捷键

### 2. 极速模糊搜索 (Telescope)

底层采用系统预装的 `fd`、`ripgrep` 与 C 语言 `fzf-native` 加速，几万个文件毫秒出结果：

| 快捷键 | 功能 | 使用场景 |
| :--- | :--- | :--- |
| **`Space + Space`** 或 **`Space + f f`** | 按文件名模糊查找 | 项目里找文件（支持忽略大小写与跳跃拼写，如敲 `sv8` 秒找 `hosts/sv8/sv8.nix`） |
| **`Space + f g`** | 全局全文搜索 (Live Grep) | 在整个项目所有文件里搜某段代码或关键词 |
| **`Space + f w`** | 搜索光标下的单词 | 光标停在某变量/函数名上，一键全项目搜它出现的地方 |
| **`Space + f b`** | 切换已打开的文件 (Buffers) | 打开十几个文件时快速切过去 |
| **`Space + f r`** | 最近打开的文件 (Recent) | 快速找回昨天编辑过的文件 |
| **`Space + f s`** | 搜索当前文件符号 (Symbols) | 快速定位当前文件里的某个函数、类或变量 |
| **`Space + f t`** | 搜索全项目 `TODO` / `FIXME` | 列出所有待办与警告注释 |
| **`Space + f d`** | 搜索全项目错误/警告 | 模糊筛选所有 LSP 诊断条目 |
| **`Space + f k`** | **搜索全部快捷键** | **忘键位救星**：直接输入中文或英文关键词搜快捷键 |
| **`Space + f h`** | 搜索 Neovim 官方帮助文档 | 查内置命令与选项文档 |

*(在 Telescope 弹窗内：直接打字筛选，`Ctrl+j` / `Ctrl+k` 或上下方向键切换条目，`Enter` 打开，`Esc` 关闭。)*

### 3. 标签页 (Buffer) 与分屏窗口 (Window)

| 快捷键 | 功能 | 说明 |
| :--- | :--- | :--- |
| **`Shift + h`** / **`Shift + l`** | 左 / 右切换顶部标签页 | 就像浏览器或 VS Code 的标签页切换（也可直接用鼠标点击顶部标签） |
| **`Space + b d`** | 无损关闭当前标签页 | **不会破坏你排好的左右分屏布局**（比原生 `:bd` 好用太多） |
| **`Space + b o`** | 关闭其他所有标签页 | 只保留当前正在看的文件 |
| **`Space + b p`** | 固定 / 取消固定当前标签页 | 固定重要参考文件，配合 `Space + b P` 一键清理所有未固定标签 |
| **`Space + w v`** / **`Space + w s`** | 左右竖分屏 / 上下横分屏 | 对照阅读两份代码（如 `.h` 与 `.c`、源码与测试） |
| **`Ctrl + h / j / k / l`** | 在分屏窗口间切换焦点 | 左 / 下 / 上 / 右无缝穿梭（对文件树、代码大纲、内置终端同样有效） |
| **`Ctrl + 方向键`** | 微调当前窗口宽高 | 也可直接用鼠标拖动分屏边界线 |
| **`Space + w c`** / **`w o`** / **`w =`** | 关当前窗口 / 仅留当前 / 均分尺寸 | 快速整理分屏布局 |

### 4. 智能补全与代码片段 (Blink.cmp)

采用 Rust 引擎 `blink.cmp` + `friendly-snippets` 常用代码片段库，输入代码时自动弹出补全菜单与右侧文档预览：

| 按键（插入模式下） | 效果 |
| :--- | :--- |
| **`↑` / `↓`** 或 **`Ctrl + p` / `Ctrl + n`** | 上下选择候选补全项 |
| **`Enter`** | 确认插入当前选中的补全项 |
| **`Tab` / `Shift + Tab`** | 在代码片段（如 `for`、`def`、`fn`）的多个参数占位符之间前后跳转 |
| **`Ctrl + Space`** | 手动呼出补全菜单或开关右侧文档详情 |
| **`Ctrl + e`** | 取消/隐藏当前补全弹窗 |
| **`Ctrl + b` / `Ctrl + f`** | 上下滚动补全右侧的长文档预览 |

*(输入函数括号 `(` 时还会自动在上方弹出**函数参数签名提示**，高亮显示你当前正在填第几个参数。)*

### 5. LSP 代码理解、跳转与重构

当打开支持的语言文件时，底部状态栏右侧会出现绿色 ` <服务器名>`（例如 ` basedpyright, ruff`、` clangd`、` nil_ls`），此时以下专业 IDE 能力自动生效：

| 快捷键 | 功能 | 说明 |
| :--- | :--- | :--- |
| **`gd`** | 跳转到定义 (Definition) | 看函数/变量在哪定义（跳完按 `Ctrl+o` 返回原处） |
| **`gD`** | 跳转到声明 (Declaration) | C/C++ 中跳转到头文件声明 |
| **`gr`** | 查看所有引用 (References) | 用 Telescope 列出项目里所有调用这个符号的地方 |
| **`gI`** | 跳转到实现 (Implementation) | 查看接口 / Trait 的具体实现 |
| **`gy`** | 跳转到类型定义 (Type Def) | 直接跳到该变量对应的结构体 / 类定义 |
| **`K`**（大写） | 悬浮查看文档 (Hover) | 弹出圆角浮窗显示函数签名、参数类型与注释说明（再按一次 `K` 可把光标移进浮窗里滚动阅读） |
| **`Space + c r`** | **全局智能重命名 (Rename)** | 弹出居中输入框，一键安全重命名整个项目中所有对该变量/函数的引用 |
| **`Space + c a`** | **代码修复操作 (Code Action)** | 自动补 `import`、自动修复 lint 警告、提取变量等（类似 VS Code 小灯泡） |
| **`Space + c s`** | 开关右侧代码大纲 (Aerial) | 列出当前文件所有函数/结构体/标题层级，回车秒跳 |
| **`]]` / `[[`** | 同名变量引用间跳转 | 光标停在某变量上时自动高亮全文所有出现处，按 `]]`/`[[` 快速跳转 |
| **`Space + u h`** | 开关内联类型提示 (Inlay Hints) | 在代码行内浅色显示推断出的变量类型与参数名（Rust / Lua / Python 特别好用） |
| **`Space + c i`** | 检查当前 LSP 健康状态 | 打开 `:checkhealth vim.lsp` 排查语言服务器状态 |

### 6. 错误诊断面板与自动格式化 (Trouble & Conform)

| 快捷键 | 功能 | 说明 |
| :--- | :--- | :--- |
| **`Space + x x`** | 开关全项目问题面板 (Trouble) | VS Code 同款底部 Problems 面板，集中列出所有 Error / Warning，回车直达出错行 |
| **`Space + x X`** | 仅查看当前文件错误/警告 | 聚焦修复手头这一份文件 |
| **`Space + x t`** | 打开全项目 TODO/FIXME 面板 | 在底部 Trouble 面板统一查看待办项 |
| **`]d` / `[d`** | 跳到下/上一个诊断 | 配合 `]e` / `[e` 只在严重 Error 之间跳转 |
| **`Space + c d`** | 浮窗查看当前行完整报错 | 行尾错误信息太长被截断时按它看完整报错 |
| **`Space + c f`** | 立即格式化当前文件（或选中代码） | 自动调用该语言对应的专业格式化器（`ruff` / `clang-format` / `rustfmt` / `nixfmt` 等） |
| **`Space + u f`** | 开关“保存时自动格式化” | 默认**开启**；改别人老旧代码不想大面积改动格式时可临时关掉 |

### 7. Git 版本控制全家桶 (Gitsigns / Diffview / LazyGit)

行号左侧会实时显示竖条标记（绿=新增、蓝=修改、红=删除），光标停留 0.6 秒后行尾会自动浮现该行最后修改人与提交信息（Git Blame）。

| 快捷键 | 功能 | 说明 |
| :--- | :--- | :--- |
| **`Space + g g`** | **打开 LazyGit 浮窗** | **强烈推荐新手！** 图形化终端 Git 界面：按 `Space` 暂存文件、`c` 填信息提交、`P` 推送、`p` 拉取、`?` 看帮助、`q` 退出 |
| **`Space + g d`** | 打开并排 Diff 对比视图 (Diffview) | 类似 VS Code 左右分栏对比所有未提交修改；按 **`Space + g q`** 关闭 |
| **`Space + g h`** | 查看当前文件 Git 历史 | 逐条浏览本文件的历史提交与每次改动内容 |
| **`]h` / `[h`** | 跳到下/上一个 Git 改动块 | 快速巡检你刚才改过的所有位置 |
| **`Space + g p`** | 浮窗预览当前改动块 | 不切页面直接看这几行改之前长什么样 |
| **`Space + g s`** | 暂存 (Stage) 当前改动块 | 只提交文件里的部分修改 |
| **`Space + g r`** | 撤销 (Reset) 当前改动块 | 改坏了这一小块？一键恢复到 Git 里的干净版本 |
| **`Space + g b`** | 查看当前行完整 Git Blame | 弹窗展示完整的 Commit Hash 与提交说明 |

### 8. 内置终端、会话恢复与界面开关

| 快捷键 | 功能 | 说明 |
| :--- | :--- | :--- |
| **`Ctrl + \`** 或 **`Space + t t`** | 开关浮动终端 | 随时在编辑器内运行编译、测试、Python 脚本；再按一次隐藏（进程不会杀掉） |
| **`Esc` `Esc`**（终端模式下） | 终端切回普通模式 | 方便在终端输出里用 `k`/`j` 往上翻历史或复制报错信息 |
| **`Space + q s`** | 恢复当前目录上次会话 | 下次进项目一键还原昨天打开的所有标签页与分屏 |
| **`Space + q l`** | 恢复最近一次会话 | 回到上次最后工作的项目现场 |
| **`Space + u z`** | 切换 **Zen 专注模式** | 隐藏侧栏与多余边框、居中排版，沉浸写文档或读代码 |
| **`Space + u w`** | 切换自动折行 (Wrap) | 遇到超长单行日志/文本时一键开启折行（Markdown 默认自动开启） |
| **`Space + u m`** | 切换 Markdown 美化渲染 | 在美化排版与纯源码视图间切换 |
| **`Space + u n`** | 查看历史通知消息 | 没看清右上角闪过的提示？按它回看完整通知记录 |

### 9. 像 Obsidian 一样实时阅览 Markdown（双模式）

本配置为你准备了**两套互补的 Markdown 实时阅览方案**，日常纯文字/表格/代码笔记在终端内秒看，遇到图片/公式/流程图一键开浏览器实时同步：

#### 模式 A（默认开启）：终端内 Obsidian Live Preview 实时渲染
由 **`render-markdown.nvim`（Obsidian 预设 + `conceallevel=2`）** 与 **`markdown-oxide`（Obsidian 兼容 Rust LSP）** 共同驱动：
- **打开 `.md` 自动隐藏原始符号**：`**加粗**`、`*斜体*`、`` `行内代码` ``、`[文字](路径)` 的星号/反引号/链接路径自动隐藏，直接呈现实心排版；标题变成带背景色带与图标的标题栏，表格渲染成圆角框线 (`╭─┬─╮`)，`> [!TIP]` / `> [!NOTE]` / `> [!WARNING]` 渲染为彩色提示卡片，`- [ ]` / `- [x]` 显示真实复选框。
- **丝滑阅览 + 编辑自动展开源码**：普通模式用 `j`/`k` 翻阅时整页保持稳定渲染、**零行高抖动、零卡顿**（已针对 Markdown 专门关闭 `treesitter-context` / `snacks.indent` / 动态折叠重算）；按 `i`/`a`/`o` 进入插入模式时，**当前编辑行会自动展开原始 Markdown 符号**方便修改，按 `Esc` 立刻恢复 Obsidian 排版！
- **Obsidian 双链与跨文档跳转**：输入 `[!` 或 `- [` 自动弹出 Callout/复选框补全；光标放到 `[docs/APP.md](APP.md)` 或 `[[笔记名]]` 上按 **`gd`** 直接跳转，按 **`gr`** 查看所有反向链接！
- **沉浸阅读小技巧**：在 `.md` 里按 **`Space + u z`** 开启 Zen 专注模式，立刻得到居中、无干扰的 Obsidian 全屏阅读视图。

#### 模式 B（一键呼出）：Chrome 浏览器实时同步预览
由 **`live-preview.nvim`** 驱动，专门弥补终端无法直接显示**本地图片、Mermaid 流程图、KaTeX 数学公式**的局限：

| 快捷键 | 功能 | 说明 |
| :--- | :--- | :--- |
| **`Space + m m`**（或 `Space + u m`） | 开关终端内 Obsidian 实时渲染 | 随时在「Obsidian 渲染视图」和「原始 Markdown 源码」间切换 |
| **`Space + m p`** | **启动 Chrome 实时同步预览** | 自动拉起本地预览服务并用 Chrome 打开，**Neovim 中边打字 Chrome 毫秒级同步刷新与滚动** |
| **`Space + m P`** | 关闭浏览器预览服务 | 看完文档后释放本地 5500 端口 |

---

## 五、 预装全栈语言支持清单（开箱即用）

以下 **19 个语言服务器**、SDK 与格式化工具已全部写入 [modules/neovim.nix](../modules/neovim.nix) 与 [modules/base.nix](../modules/base.nix)，无需任何额外安装步骤：

| 语言 / 文件类型 | LSP 语言服务器 | 自动格式化器 | 使用提示 |
| :--- | :--- | :--- | :--- |
| **C / C++** | `clangd` (`clang-tools`) | `clang-format` | 使用 CMake 项目时加 `-DCMAKE_EXPORT_COMPILE_COMMANDS=ON` 生成 `compile_commands.json`，即可获得精准跨文件跳转 |
| **Rust** | `rust-analyzer` | `rustfmt` | 保存时自动运行 `clippy` 静态检查，支持丰富内联类型提示 (`Space + u h`) |
| **Python** | `basedpyright` + `ruff` | `ruff` (整理 import + 格式化) | 与 [docs/PYTHON.md](PYTHON.md) 的 `uv` 虚拟环境无缝衔接，自动识别项目 `.venv` |
| **Go** | `gopls`（配套 `go` SDK） | `gofumpt` | 已开启 `staticcheck`、自动补全未导入包、Go 官方真实 Tab 缩进规范与全量内联提示 |
| **Java** | `jdtls` (`jdt-language-server` + `jdk25`) | `jdtls` 内置格式化 | 自动识别 Maven (`pom.xml`) / Gradle (`build.gradle`) 项目，缓存自动落盘至 `~/.cache/nvim/jdtls` 兼容 NixOS 只读目录 |
| **TypeScript / JavaScript** | `ts_ls` (`typescript-language-server`) | `prettier` | 完整支持 `.ts` / `.tsx` / `.js` / `.jsx` 类型推断、跳转与内联参数/返回类型提示 |
| **Nix** | `nil` (`nil_ls`) | `nixfmt` | 编辑 `~/nixos-config` 时直接享受语法检查、自动补全与官方风格格式化 |
| **Lua** | `lua-language-server` + `lazydev.nvim` | `stylua` | 修改 `dotfiles/nvim/` 配置时完整补全 `vim.*` 与插件 API |
| **Bash / Shell** | `bash-language-server` + `shellcheck` | `shfmt` | 编辑 `scripts/dwm/*.sh` 时实时标出 ShellCheck 潜在坑点 |
| **Markdown** | `markdown-oxide` (Obsidian 风格 PKM) | `prettier` | 终端内 `render-markdown` Obsidian 实时渲染 + `Space+mp` Chrome 实时预览 + 双链/标题跳转 |
| **CMake** | `neocmakelsp` (`neocmake`) | LSP 回退 | 编写 `CMakeLists.txt` 时提供指令补全、跳转与语法检查 |
| **Dockerfile** | `dockerfile-language-server` (`dockerls`) | LSP 回退 | 编写 `Dockerfile` 时提供指令文档、最佳实践诊断与补全 |
| **SQL** | `sqls` | LSP 回退 | SQL 语法高亮、补全与结构校验 |
| **TOML** | `taplo` | `taplo` | 编辑 `alacritty.toml`、`Cargo.toml`、`pyproject.toml` 享受补全与校验 |
| **JSON / YAML** | `jsonls` / `yamlls` | `prettier` | 编辑 `settings.json`、`config.jsonc` 等配置文件自动高亮与格式化 |
| **HTML / CSS** | `html` / `cssls` | `prettier` | 完整 Treesitter 语法高亮与 Prettier 格式化 |

**预编译 38 门 Treesitter 语法清单**：`bash`, `c`, `cmake`, `comment`, `cpp`, `css`, `diff`, `dockerfile`, `git_config`, `gitcommit`, `gitignore`, `go`, `gomod`, `gosum`, `gowork`, `html`, `java`, `javadoc`, `javascript`, `json`, `lua`, `luadoc`, `make`, `markdown`, `markdown_inline`, `nix`, `python`, `query`, `regex`, `rust`, `sql`, `toml`, `tsx`, `typescript`, `vim`, `vimdoc`, `xml`, `yaml`。

---

## 六、 新手 7 天零痛苦上手路线与实战演练

千万不要试图第一天就把整份手册背完！按下面 3 个阶段循序渐进，一周就能顺手到回不去：

### 第 1~2 天：把它当成“终端里的极速 VS Code”
只记这 **6 个操作**就足以完成 100% 的日常编辑：
1. `i` 开始打字，`Esc` 停止打字
2. 方向键或鼠标移动光标，**`Ctrl + s`** 保存，**`u`** 撤销
3. **`Space + e`** 开关左侧文件树，**`Space + Space`** 找文件
4. **`Shift + h` / `Shift + l`** 切换顶部标签页，**`Space + b d`** 关标签
5. 弹出补全时用方向键选中、按 **`Enter`** 确认
6. 忘了什么键？按 **`Space`** 等 0.3 秒看底部中文菜单！

### 第 3~4 天：体验“手指不离开主键区”的爽感
每天挑 2 个融进肌肉记忆：
- 用 `w` / `b` 按词跳、用 **`s`**（Flash）两键直飞屏幕任意位置
- 用 `dd` 删行、`yy` 复制行、`p` 粘贴、`gcc` 注释、`Alt+j/k` 搬移代码行
- 练习 3 个最爽文本对象：**`ci"`**（改引号内）、**`ci(`**（改括号内）、**`ciw`**（改整个单词）

### 第 5~7 天：开启专业工程师全套工作流
- 阅读源码：**`gd`** 跳定义 → **`Ctrl + o`** 返回 → **`K`** 查文档 → **`gr`** 查引用 → **`Space + c s`** 看代码大纲
- 改代码与重构：**`Space + c r`** 全局重命名、**`Space + c a`** 一键修复、**`Space + x x`** 看错误面板、**`daf` / `yif`** 整函数操作
- Git 提交与测试：**`Ctrl + \`** 呼出浮动终端跑测试 → **`Space + g d`** 审阅修改 → **`Space + g g`** 打开 LazyGit 一键提交推送！

### 实战演练：用 Neovim 改一处本机 NixOS 配置
1. 终端进入仓库：`cd ~/nixos-config && nvim`
2. 欢迎页按 **`f`**，敲 `terminal` 回车，秒开 `modules/terminal.nix`
3. 滚动浏览，底部看到 ` nil_ls` 就绪；按 **`/`** 输入 `alias` 回车定位别名区
4. 按 **`o`** 新开一行添加别名，按 **`Esc`**，按 **`Ctrl + s`** 保存（`nixfmt` 自动整理格式）
5. 按 **`Space + g d`** 检查 diff 确认无误，按 **`Space + g q`** 关掉对比，按 **`Space + q q`** 退出，终端执行 `rebuild` 生效！

---

## 七、 配置文件地图、个性化修改与排障自检

### 1. 模块化配置结构

所有 Neovim 配置都已声明式纳入仓库管理（修改后执行 `rebuild` 生效；如新建文件记得先 `git add`）：

| 文件路径 | 职责说明 |
| :--- | :--- |
| [modules/neovim.nix](../modules/neovim.nix) | NixOS 声明式入口：插件列表、38 门 Treesitter 语法、19 个全栈 LSP/格式化器与 `LazyGit` |
| [dotfiles/nvim/init.lua](../dotfiles/nvim/init.lua) | Lua 总入口：定义 `<Space>` 为 Leader 并按序加载各子模块 |
| [dotfiles/nvim/lua/config/options.lua](../dotfiles/nvim/lua/config/options.lua) | 基础行为（行号、剪贴板、持久化撤销、缩进、折叠、自动格式化默认开关） |
| [dotfiles/nvim/lua/config/keymaps.lua](../dotfiles/nvim/lua/config/keymaps.lua) | 基础人体工学键位（窗口移动、标签切换、行搬移、诊断跳转、UI 开关） |
| [dotfiles/nvim/lua/config/autocmds.lua](../dotfiles/nvim/lua/config/autocmds.lua) | 自动事件（复制高亮、恢复上次光标、按 `q` 关辅助窗、4 空格语言自动切换） |
| [dotfiles/nvim/lua/plugins/theme.lua](../dotfiles/nvim/lua/plugins/theme.lua) | Catppuccin Mocha 配色与各插件深度视觉集成 |
| [dotfiles/nvim/lua/plugins/ui.lua](../dotfiles/nvim/lua/plugins/ui.lua) | Dashboard、Bufferline、Lualine、Snacks、Which-Key、Markdown 渲染、颜色预览 |
| [dotfiles/nvim/lua/plugins/navigation.lua](../dotfiles/nvim/lua/plugins/navigation.lua) | Neo-tree、Oil、Telescope + FZF、Flash 瞬移、Aerial 大纲、Persistence 会话 |
| [dotfiles/nvim/lua/plugins/treesitter.lua](../dotfiles/nvim/lua/plugins/treesitter.lua) | 原生 Treesitter 挂载、顶部吸顶函数名 (`treesitter-context`) 与代码文本对象 (`af/if`) |
| [dotfiles/nvim/lua/plugins/completion.lua](../dotfiles/nvim/lua/plugins/completion.lua) | Blink.cmp Rust 补全引擎、代码片段与函数签名提示 |
| [dotfiles/nvim/lua/plugins/lsp.lua](../dotfiles/nvim/lua/plugins/lsp.lua) | Neovim 0.12 原生 `vim.lsp.config`/`enable`、诊断样式、LazyDev 与 Trouble 面板 |
| [dotfiles/nvim/lua/plugins/editing.lua](../dotfiles/nvim/lua/plugins/editing.lua) | Conform 自动格式化、Gitsigns、Diffview、自动配对括号、Surround 与 TODO 高亮 |

### 2. 常见自检命令（在 Neovim 普通模式下输入冒号执行）

| 命令 | 用途 |
| :--- | :--- |
| `:checkhealth vim.lsp` | 查看当前缓冲区已挂载的 LSP 服务器与工作目录 |
| `:ConformInfo` | 查看当前文件匹配到哪些格式化器及二进制路径 |
| `:InspectTree` | 打开当前文件的 Treesitter 实时语法树 |
| `:messages` 或 `Space + u n` | 查看最近的提示或报错日志 |
| `:Tutor` | 启动 Neovim 官方自带的 30 分钟互动闯关教程（非常推荐新手通关一次！） |

### 3. 常见问题 FAQ

- **Q：如何关闭保存时自动格式化？**
  - 临时关闭：按 **`Space + u f`**；永久默认关闭：把 [dotfiles/nvim/lua/config/options.lua](../dotfiles/nvim/lua/config/options.lua) 末尾的 `vim.g.autoformat = true` 改为 `false` 后 `rebuild`。
- **Q：想把相对行号改回纯绝对行号？**
  - 把 [dotfiles/nvim/lua/config/options.lua](../dotfiles/nvim/lua/config/options.lua) 中的 `opt.relativenumber = true` 改为 `false` 后 `rebuild`。
- **Q：为什么不装 Mason？以后想加 Zig / PHP 等小众语言怎么加？**
  - NixOS 非标准 FHS 目录结构会导致 Mason 下载的二进制频繁报 `No such file or directory`。添加新语言只需三步：① 在 [modules/neovim.nix](../modules/neovim.nix) 加上对应 Treesitter 语法和 Nixpkgs LSP 包（如 `zls`）；② 在 [dotfiles/nvim/lua/plugins/lsp.lua](../dotfiles/nvim/lua/plugins/lsp.lua) 的 `vim.lsp.enable` 列表里加上 `"zls"`；③ `rebuild` 即刻生效。
- **Q：Neovim 里的 `Ctrl + s` 会不会锁死终端？**
  - 不会。Neovim 运行时会接管终端原始输入模式，在编辑器内按 `Ctrl + s` 会安全保存文件；仅在退出 Neovim 回到纯 Bash 终端时若误按 `Ctrl + s` 导致冻结，按 `Ctrl + q` 即可解锁（详见 [docs/SHORTCUTS.md](SHORTCUTS.md)）。
