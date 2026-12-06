# NixOS Fcitx5 中文输入法使用与调优手册 (IME)

本文档为本机（NixOS + X11 + DWM）**Fcitx5 + 官方拼音 + `zhwiki` 离线词库 + Catppuccin Mocha Blue** 的日常使用、进阶输入技巧、图形微调、Neovim 自动切英联动与排障速查手册。

## 目录索引

- [一、 架构总览与默认行为](#一-架构总览与默认行为)
- [二、 日常快捷键与进阶打字技巧](#二-日常快捷键与进阶打字技巧)
- [三、 图形化个性微调 (`fcitx5-configtool`)](#三-图形化个性微调-fcitx5-configtool)
- [四、 Neovim 无痛中英自动联动](#四-neovim-无痛中英自动联动)
- [五、 全应用栈适配与配置优先级](#五-全应用栈适配与配置优先级)
- [六、 常见问题排查与扩展进阶](#六-常见问题排查与扩展进阶)

---

## 一、 架构总览与默认行为

系统通过 NixOS 原生模块 `i18n.inputMethod` 声明式装配（配置见 [modules/fonts.nix](../modules/fonts.nix) 与 [modules/desktop-dwm.nix](../modules/desktop-dwm.nix)）：

| 组件 | 职责说明 |
| :--- | :--- |
| **Fcitx5 + GTK/Qt5/Qt6 前端** | 由上游 `fcitx5-with-addons` 自动集成，同时支持 GTK2/3/4、Qt5/Qt6、Electron、XIM 与 SDL2 |
| **`fcitx5-chinese-addons`** | 官方中文输入引擎（全拼、双拼、五笔、简繁切换、标点配对、拆字反查、云拼音接口） |
| **`fcitx5-pinyin-zhwiki`** | 内置 4 份离线大词库：`zhwiki`、`zhwikisource`、`zhwiktionary`、`web-slang` |
| **`catppuccin-fcitx5`** | 圆角 `catppuccin-mocha-blue` 暗色皮肤，与 Alacritty / Dunst (`#89b4fa`) 保持视觉一致 |
| **`fcitx5-configtool`** | 图形化配置面板（`Super + p` → `fcitx5-configtool`），改热键/词库/字体无需手写 INI |

### 开箱即用的 5 项默认策略
1. **`Ctrl + Space` 切中英**：DWM 已占用 `Super + Space` 切换平铺布局，因此输入法统一使用 `Ctrl + Space`，与 DWM 和 Neovim 零冲突。
2. **默认英文起步、各窗口独立状态**（`ActiveByDefault=False`、`ShareInputState=No`）：新开终端/浏览器默认英文；你在 AyuGram 里切到中文聊天后，切回 Alacritty / Neovim 仍自动保持英文。
3. **横向 7 候选 + 行内预编辑 + 144 DPI 自适应**：`PerScreenDPI=True` 配合 `startx` 在 `xrdb -merge` 后拉起 `fcitx5`，本机 144 DPI 屏与外接 96 DPI 屏均自动缩放清晰。
4. **默认纯离线**：`CloudPinyinEnabled=False`，零网络延迟、零打字隐私外泄（需要云拼音可在 GUI 随时开启）。
5. **个人自造词持久化**：你的打字习惯与自造词自动保存在 `~/.local/share/fcitx5/pinyin`，`rebuild` 或重装不会丢配置结构。

---

## 二、 日常快捷键与进阶打字技巧

> [!TIP]
> 熟练掌握「回车直接上屏英文」「以词定字」「`;` 快捷短语打数学/LaTeX 符号」和「`u` 模式拆字反查」，日常中文与理工科笔记输入效率能翻倍。

### 1. 基础切换与选词
| 快捷键 | 场景 | 功能说明 |
| :--- | :--- | :--- |
| **`Ctrl + Space`** | 全局 | 在英文 (`keyboard-us`) 与拼音 (`pinyin`) 之间切换 |
| **`1` ~ `7` / `Space`** | 选词 | 上屏对应序号候选词 / 上屏第 1 候选词 |
| **`-` / `=`**（或 `↑` / `↓`） | 翻页 | 候选词上一页 / 下一页 |
| **`Enter`** | 中文拼写中 | **直接把已敲的原始英文字母上屏**（插输单词、命令或 URL 时无需切回英文） |
| **`Esc`** | 中文拼写中 | 清空当前未上屏的拼音串 |
| **`[` / `]`** | 选词（以词定字） | 选定当前候选词的**首字 / 尾字**（例如想打“邃”字，敲 `shensui` 后按 `]` 直接出“邃”） |
| **`Ctrl + .`** | 拼音模式下 | 切换中文全角标点（`，。？！`）与英文半角标点（`,.?!`） |
| **`Ctrl + Shift + F`** | 拼音模式下 | 简体中文 ↔ 繁体中文即时切换 |
| **`Ctrl + 1` ~ `7`** | 删错词 | 删除对应序号的误造本地用户词条（部分误输词可通过 `fcitx5-configtool` 词库管理清理） |

### 2. 理工科与高频进阶技巧（已内置开箱可用）
* **Emoji 表情**：直接敲中文描述词（如 `xiaolian`、`aixin`、`huojian`），候选栏会直接出现对应 Emoji（已启用 `EmojiEnabled=True`）。
* **LaTeX 数学符号与快捷短语（QuickPhrase）**：
  * 在拼音模式下按 **`;`**（或全局按 **`Super + ;`** / **`Super + \``**）进入快捷短语，系统已内置 `latex.mb` 与 `emoji.mb`：
  * 例如输入 `;alpha` → `α`、`;beta` → `β`、`;sum` → `∑`、`;int` → `∫`、`;leq` → `≤`、`;neq` → `≠`、`;infty` → `∞`、`;to` → `→`。
* **生僻字 `u` 模式反查**：不知道读音时，在拼音模式下先敲 **`u`**，再用拆字部件拼音或笔画首字母（`h` 横 `s` 竖 `p` 撇 `n` 捺 `z` 折）反查，例如 `umumumu` → `森`，并会标注正确读音。
* **Unicode 编码搜索**：按 **`Ctrl + Alt + Shift + U`** 可按 Unicode 码点或英文名搜索任意特殊字符。
* **内置剪贴板速贴**：按 **`Ctrl + ;`** 可直接呼出最近剪贴板条目快速上屏。

---

## 三、 图形化个性微调 (`fcitx5-configtool`)

按 **`Super + p`** 输入 **`fcitx5-configtool`**（或在终端运行 `fcitx5-configtool`）打开图形设置面板，常用微调位置如下：

| 想调整的功能 | 图形界面操作路径 |
| :--- | :--- |
| **开启“单按 Shift 临时切中英”** | `全局选项 (Global Options)` → `切换输入法 (Trigger Input Method)` 或 `额外切换键` → 点 `+` 后单按左 `Shift`（若担心写代码误触则保持默认 `Ctrl + Space`） |
| **开启云拼音** | `附加组件 (Addons)` → 搜索 `云拼音 (Cloud Pinyin)` → 选择后端（Google / Baidu）；再到 `拼音 (Pinyin)` 中勾选 `启用云拼音` |
| **开启模糊音（`z/zh`、`c/ch`、`s/sh`、`n/l` 等）** | `附加组件` → `拼音 (Pinyin)` → `模糊音设置` 按需勾选 |
| **切换为双拼（小鹤 / 自然码 / 微软等）** | `输入法 (Input Method)` 页 → 右侧搜索并添加 `双拼 (Shuangpin)` → 点击其齿轮图标选择双拼方案 |
| **调整候选框字号或换皮肤** | `附加组件` → `经典用户界面 (Classic User Interface)` → 修改 `字体`（默认 `Noto Sans CJK SC 11`）或切换 50+ 款 `catppuccin-*` 主题 |
| **导入搜狗 `.scel` 专业词库** | `附加组件` → `拼音 (Pinyin)` → `词库` → 点击 `导入` 直接选择 `.scel` 文件；或命令行转换：`scel2org5 foo.scel -o foo.txt && nix shell nixpkgs#libime -c libime_pinyindict foo.txt ~/.local/share/fcitx5/pinyin/dictionaries/foo.dict` |

> [!NOTE]
> 在图形面板点击 **应用 (Apply)** 后，配置会写入 `~/.config/fcitx5/` 并立即热生效，无需 `rebuild`。

---

## 四、 Neovim 无痛中英自动联动

写代码或刷算法题最烦的是“中文状态下按 `Esc` 回 Normal 模式，结果按 `jk`/`dd` 全变成拼音”。

本机已在 [dotfiles/nvim/lua/config/autocmds.lua](../dotfiles/nvim/lua/config/autocmds.lua) 内置了基于 `fcitx5-remote` 的**全异步零阻塞联动**：

1. **退出插入模式 (`InsertLeave`)**：异步检测 `fcitx5-remote` 状态；若正处于中文（返回 `2`），则记录状态并立刻执行 `fcitx5-remote -c` 切回英文。
2. **重新进入插入模式 (`InsertEnter`)**：仅当上次退出插入模式前正处于中文时（例如写 Markdown 笔记或中文注释），自动执行 `fcitx5-remote -o` 恢复中文；平时写纯英文代码**完全不干预**。
3. **退出命令行 (`CmdlineLeave`)**：用 `/` 搜索中文后按回车，自动切回英文，防止 Normal 快捷键失灵。
4. **安全回落**：所有调用均经 `vim.system` 异步执行且仅在检测到 `fcitx5-remote` 与 `$DISPLAY` 时启用，SSH 纯终端或无头环境下**零开销、零报错**。

---

## 五、 全应用栈适配与配置优先级

### 1. 本机应用适配情况
系统已自动导出 `GTK_IM_MODULE=fcitx`、`QT_IM_MODULE=fcitx`、`XMODIFIERS=@im=fcitx`、`SDL_IM_MODULE=fcitx` 与 `QT_PLUGIN_PATH`，并在 `startx` 中同步至 D-Bus / systemd 用户会话：

| 应用类别 | 代表软件 | 接入协议 |
| :--- | :--- | :--- |
| **GTK / Electron** | Google Chrome、VS Code、Thunderbird、PCManFM、NewsFlash | `GTK_IM_MODULE=fcitx` + `gtk3-immodule.cache` |
| **Qt5 / Qt6** | AyuGram、Anki、qBittorrent、ONLYOFFICE、`fcitx5-configtool` | `QT_IM_MODULE=fcitx` + `fcitx5-qt5`/`qt6` |
| **终端 / X11** | Alacritty、Neovim、dmenu | `XMODIFIERS=@im=fcitx` (XIM) |
| **SDL2 / 游戏** | Tauon Music Box、Steam 游戏 | `SDL_IM_MODULE=fcitx` |

### 2. `/etc/xdg/fcitx5` 与 `~/.config/fcitx5` 优先级
* **系统声明式默认层**：`/etc/xdg/fcitx5/{config,profile,conf/*.conf}` 由 [modules/fonts.nix](../modules/fonts.nix) 生成，供首次启动开箱即用。
* **用户覆盖层**：一旦你在 `fcitx5-configtool` 中保存修改，Fcitx5 会生成 `~/.config/fcitx5/*`，其优先级**高于** `/etc/xdg/fcitx5/*`。
* **恢复系统声明式默认**：如果想放弃手工改坏的本地设置、回到 `modules/fonts.nix` 的默认配置，只需：
  ```bash
  rm -rf ~/.config/fcitx5
  fcitx5 -dr
  ```
  *(该操作不会删除 `~/.local/share/fcitx5/pinyin` 中积累的个人词库。)*

---

## 六、 常见问题排查与扩展进阶

### 1. 常用诊断与急救命令
```bash
# 查看输入法进程是否存活
pgrep -af fcitx5

# 检查当前状态（1=英文，2=中文，0=未连接）
fcitx5-remote

# 后台无痛重启 Fcitx5（无需重启 X11）
fcitx5 -dr

# 运行官方全项体检（检查环境变量、GTK/Qt 插件、D-Bus、X11 前端）
fcitx5-diagnose | less
```

### 2. 常见症状速查
* **刚 `rebuild` 完某些已打开的软件打不出中文**：环境变量只在进程启动时读取，且 `startx` 仅在登录 X11 时拉起 `fcitx5`。首次启用后请**重新登录一次 X11（`Super + Shift + q`）或重启**。
* **改了 `modules/fonts.nix` 里的 `fcitx5.settings` 但没生效**：说明 `~/.config/fcitx5/` 已存在本地覆盖文件；参考第五节删除 `~/.config/fcitx5` 后 `fcitx5 -dr` 即可重新读取系统声明值。
* **单个应用无法呼出候选框**：先执行 `echo "$GTK_IM_MODULE $QT_IM_MODULE $XMODIFIERS $SDL_IM_MODULE"` 确认全部非空；若仍异常，运行 `fcitx5-diagnose | less` 查看具体是 GTK/Qt 插件还是 XIM 链路告警。

### 3. 未来按需扩展
* **补齐 ACGN / 二次元词库**：在 [modules/fonts.nix](../modules/fonts.nix) 的 `fcitx5.addons` 里加一行 `fcitx5-pinyin-moegirl` 后 `rebuild`。
* **进阶切换 Rime 雾凇拼音**：在 `fcitx5.addons` 加入 `(fcitx5-rime.override { rimeDataPkgs = [ rime-ice ]; })`，并在 `fcitx5-configtool` 中把 `Rime` 添加到当前输入法组即可与官方拼音共存或替换。
