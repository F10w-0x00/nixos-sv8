# Panasonic Let's Note CF-SV8 快捷键与 Linux 日常操作手册 (SHORTCUTS)

本文档汇总了 CF-SV8 (NixOS + DWM) 的全部桌面快捷键、松下硬件手势、**Linux 新手必背终端救命与效率快捷键**、自定义别名/缩写全称对照、回收站安全管理、MPV、YACReader 漫画阅读、Zathura PDF 阅读与网络/蓝牙速查。

## 目录索引

- [一、 DWM 平铺窗口管理器](#一-dwm-平铺窗口管理器)
- [二、 松下硬件 Fn 热键、截图与自动背光](#二-松下硬件-fn-热键截图与自动背光)
- [三、 松下圆形触摸板手势](#三-松下圆形触摸板手势)
- [四、 Linux 终端快捷键（新手必背）](#四-linux-终端快捷键新手必背)
- [五、 日常高效命令、别名全称、回收站与急救](#五-日常高效命令别名全称回收站与急救)
- [六、 Speedrun 计时器与番茄钟](#六-speedrun-计时器与番茄钟)
- [七、 MPV 播放器快捷键](#七-mpv-播放器快捷键)
- [八、 YACReader 漫画阅读与 `epub2cbz`](#八-yacreader-漫画阅读与-epub2cbz)
- [九、 Zathura 极简 PDF 阅读器](#九-zathura-极简-pdf-阅读器)
- [十、 网络与蓝牙管理 (Wi-Fi & Bluetooth)](#十-网络与蓝牙管理-wi-fi--bluetooth)
- [十一、 防困生存键 (`less` / `man` / `nvim`)](#十一-防困生存键-less--man--nvim)

---

## 一、 DWM 平铺窗口管理器

> [!NOTE]
> 修饰主键（`MODKEY`，Modifier Key）为 **`Super` 键**（Windows 徽标键），源码位于 [pkgs/dwm/config.h](../pkgs/dwm/config.h)。

### 1. 应用启动与会话控制
| 快捷键 | 功能 | 说明 |
| :--- | :--- | :--- |
| `Super + Shift + Return` | 打开终端 | 启动 Alacritty（Catppuccin Mocha 配色，12px 边距） |
| `Super + p` | 应用启动器 | 呼出顶部 `dmenu`，忽略大小写搜索应用回车启动 |
| `Ctrl + Space` | 中英文输入法切换 | 切换 Fcitx5 英文 / 拼音（各窗口独立状态，Neovim 按 `Esc` 自动切英；完整技巧与 GUI 微调见 [docs/IME.md](IME.md)） |
| `Super + s` | 计时器与番茄钟选单 | 呼出 `speedrun-timer-menu` 单行菜单（`󰐊 Speedrun` / ` Pomodoro` / `󰏤 Pause` / `󰦛 Reset` / `󰃭 Heatmap`），也可直接敲如 `15m` |
| `Super + Shift + s` | 计时器暂停 / 继续 | 执行 `speedrun-timer toggle`，全局一键切换跑表、倒计时或番茄钟的暂停与继续 |
| `Super + Shift + l` | 立即锁屏 | 启动 `slock` 黑屏锁屏，盲打用户密码回车解锁 |
| `Super + Shift + c` | 关闭当前窗口 | 类似 Windows 的 `Alt + F4` |
| `Super + b` | 显示 / 隐藏顶栏 | 切换顶部 `slstatus` 状态栏可见性 |
| `Super + Shift + q` | 退出 DWM 桌面 | 结束 X11 会话返回 TTY（Teletype，纯文本控制台） |

### 2. 布局、焦点与工作区 (Tags 1~6)
| 快捷键 | 功能 | 说明 |
| :--- | :--- | :--- |
| `Super + t` / `f` / `m` | 切换布局 | 平铺 `[]=`（Tile）/ 浮动 `><>`（Float）/ 单窗全屏 `[M]`（Monocle） |
| `Super + Space` | 切回上一布局 | 在最近两种布局间快速切换 |
| `Super + Shift + Space` | 单窗口浮动开关 | 仅切换当前窗口的浮动 / 平铺状态 |
| `Super + j` / `k` | 切换窗口焦点 | 在当前工作区窗口间顺 / 逆时针切换 |
| `Super + Return` | 提升至主屏 (Zoom) | 把当前窗口换到左侧 Master 主屏区 |
| `Super + h` / `l` | 调整主屏宽度 | 主屏宽度每次步进 `±5%` |
| `Super + i` / `d` | 增减主屏窗口数 | 调整左侧 Master 区同时显示的窗口数 |
| `Super + 1` ~ `6` | 切换工作区 | 跳转至 1~6 号虚拟桌面 |
| `Super + Shift + 1` ~ `6` | 移动窗口至工作区 | 把当前聚焦窗口发送到指定虚拟桌面 |
| `Super + 0` / `Shift + 0` | 查看全部 / 跨区置顶 | 同屏查看所有标签 / 把当前窗口钉在所有标签 |
| `Super + Tab` | 返回上一工作区 | 两个工作区间一键往返 |

### 3. 鼠标与顶栏交互
| 鼠标操作 | 区域 | 效果 |
| :--- | :--- | :--- |
| `Super + 左键拖动` | 窗口内 | 转为浮动并任意拖动窗口位置 |
| `Super + 右键拖动` | 窗口内 | 自由缩放浮动窗口尺寸 |
| `Super + 中键点击` | 窗口内 | 切换该窗口的浮动 / 平铺状态 |
| `左键点击` / `中键点击` | 顶栏数字 / 标题 / 右侧状态区 | 切工作区 / 提升至主屏 / 新开 Alacritty 终端 |

---

## 二、 松下硬件 Fn 热键、截图与自动背光

| 按键 / 事件 | 后端命令 / 工具 | 功能 |
| :--- | :--- | :--- |
| `Fn + F1` / `Fn + F2` | `brightnessctl set 5%-` / `5%+` | 屏幕背光降低 / 提高 5% |
| **拔电 / 插电自动背光** | `udev` + `ac-backlight` (`brightnessctl`) | 兼容圆口 AC 与 65W Type-C PD：拔电时仅在高于 **65%** 时降至 65%（暗光下不强行提亮），插电自动恢复 **100%** |
| `Fn + F4` | PipeWire (`wpctl` / WirePlumber Control) | 静音切换 |
| `Fn + F5` / `Fn + F6` | PipeWire (`wpctl` / WirePlumber Control) | 音量降 / 升 5%（上限 150%，顶栏事件驱动自动区分外放 `󰕾` 与有线/蓝牙耳机 `󰋋`） |
| 麦克风静音键 | PipeWire (`wpctl` / WirePlumber Control) | 麦克风一键静音切换 |
| `PrtSc` (`Print Screen`) | `dwm-screenshot region` (`maim` + `satty` + `xclip`) | 框选区域截图 → Satty 标注 → 自动复制并存至 `~/Pictures/Screenshots` |
| `Shift + PrtSc` | `dwm-screenshot full` (`maim` + `satty` + `xclip`) | 全屏截图并进入 Satty 标注归档 |

---

## 三、 松下圆形触摸板手势

由 `xf86-input-synaptics` 驱动（`CircScrollDelta = "0.4"`，配置见 [hosts/sv8/sv8.nix](../hosts/sv8/sv8.nix)）：

| 手势 | 效果 |
| :--- | :--- |
| **边缘顺时针 / 逆时针画圈** | 无极向下 / 向上平滑滚动（在 MPV 内联动调音量） |
| **单指 / 双指 / 三指轻触** | 左键 / 右键 / 中键（中键可粘贴选区、浏览器中键新标签打开链接） |
| **双指平移** | 标准上下滚动（与边缘画圈共存） |

---

## 四、 Linux 终端快捷键（新手必背）

> [!TIP]
> 这一节的快捷键在绝大多数 Linux 终端（Bash / SSH / Python REPL）里通用，记住它们能少走 90% 的弯路。配置见 [modules/terminal.nix](../modules/terminal.nix) 与 [dotfiles/alacritty/alacritty.toml](../dotfiles/alacritty/alacritty.toml)。

### 1. 进程控制与救命键（必背！）
| 快捷键 | 功能 | 新手场景说明 |
| :--- | :--- | :--- |
| **`Ctrl + C`** | 强制终止当前命令 (`SIGINT`) | 程序卡住、输出刷屏或命令输错了不想执行，按它立刻中断 |
| **`Ctrl + D`** | 退出终端 / 结束输入 (`EOF`, End Of File) | 关掉当前终端窗口，或退出 `python` / `bluetoothctl` / SSH 会话 |
| **`Ctrl + L`** | 清屏 | 等价于输入 `clear`，但保留历史输出可往上翻 |
| **`Ctrl + Z`** | 暂停并挂起到后台 (`SIGTSTP`) | 临时把正在跑的程序挂起回到命令行；输入 `fg`（`foreground`，前台）拉回，`bg`（`background`，后台）续跑 |
| **`Ctrl + Q`** | **解除终端冻结** | 新手大坑：不小心按到 `Ctrl + S` 会锁住终端画面以为死机，按 **`Ctrl + Q`** 秒解冻 |

### 2. 命令行极速编辑（告别狂按方向键与退格）
| 快捷键 | 功能 | 实用说明 |
| :--- | :--- | :--- |
| **`Ctrl + A`** / **`Ctrl + E`** | 跳到行首 / 行尾 | 忘加 `sudo` 时按 `Ctrl + A` 立刻到最前面补上 |
| **`Ctrl + U`** | 清空光标到行首 | 输错一长串命令或密码时一键清空重来 |
| **`Ctrl + K`** | 清空光标到行尾 | 删掉光标后面的多余参数 |
| **`Ctrl + W`** | 向前删除一个词 | 比连按 Backspace 快十倍 |
| **`Alt + B`** / **`Alt + F`** | 按单词左移 / 右移光标 | 等效 `Ctrl + ←` / `Ctrl + →` |
| **`Alt + .`**（点号） | 插入上条命令的最后参数 | 例：先 `mkdir test`，再敲 `cd ` 按 `Alt + .` 自动补成 `cd test` |
| **`!!`** / **`sudo !!`** | 重复上一条完整命令 | Bash 历史展开：跑命令报错 `Permission denied` 时直接敲 `sudo !!` 自动在前面补 `sudo` 重跑 |

### 3. 本机专属搜索与补全增强（已内置配置）
| 快捷键 | 驱动工具 | 功能说明 |
| :--- | :--- | :--- |
| **`Ctrl + R`** | `fzf` (Fuzzy Finder) | **神技**：输入以前敲过命令的任意关键词（无需连续），模糊筛选回车重跑 |
| **`Ctrl + T`** | `fzf` (Fuzzy Finder) | 模糊搜索当前目录树中的文件，回车直接把路径插到光标处 |
| **`↑` / `↓`** | Bash Readline | **按前缀搜历史**：先敲 `sudo ` 再按 `↑`，只翻 `sudo` 开头的历史命令 |
| **`Tab`** | Bash Completion | 自动补全命令/路径（已开启**忽略大小写**；连按两次看所有候选） |

### 4. Alacritty 窗口操作
| 快捷键 / 操作 | 功能 | 说明 |
| :--- | :--- | :--- |
| **鼠标左键划选** | 自动复制 | 已开启 `save_to_clipboard = true`，划完自动进系统剪贴板 |
| **`Ctrl + Shift + C` / `V`** | 复制 / 粘贴 | 终端里的复制粘贴要多按一个 `Shift`（因为 `Ctrl+C` 是中断程序） |
| **`Shift + PageUp` / `PageDown`** | 翻看历史输出 | 支持 10000 行回滚缓冲 |
| **`Ctrl + Shift + +` / `-`** | 临时放大 / 缩小字号 | 按 `Ctrl + 0` 恢复默认 13pt |

---

## 五、 日常高效命令、别名全称、回收站与急救

> [!NOTE]
> 下表中的所有自定义缩写/别名均定义在 [modules/terminal.nix](../modules/terminal.nix) 中；可随时在终端运行 `alias` 查看当前全部别名定义。

### 1. 回收站安全管理（告别高危 `rm -rf` / `remove --recursive --force`）
系统已预装 `trash-cli` 并配置每周自动清理 **14 天前**的旧垃圾（`trash-clean.timer`，实际执行 `trash-empty 14`）：

| 缩写命令 | 对应完整命令 | 功能说明 |
| :--- | :--- | :--- |
| **`tp <文件/目录>`** | `trash-put <文件/目录>` | 安全丢进回收站（强烈推荐替代 `rm`，删错可找回） |
| **`tl`** | `trash-list` | 查看回收站里的全部文件与删除时间 |
| **`tu`** | `trash-restore` | 交互式按编号一键还原误删文件（`u` = undo） |
| **`te`** | `trash-empty` | **一键清空回收站**（也可敲 `te 7` 等价于 `trash-empty 7`，仅清 7 天前的文件） |

### 2. 系统管理、文件查看与现代 CLI 别名全称对照
| 缩写 / 命令 | 对应完整命令 / 工具全称 | 用途说明与示例 |
| :--- | :--- | :--- |
| **`rebuild`** | `sudo nixos-rebuild switch --flake ~/nixos-config#$(hostname)` | 一键按当前主机名重建并切换 NixOS 配置，自动打印包版本 Diff |
| **`ls`** | `eza --icons --group-directories-first` | 带图标列出当前目录文件（文件夹置顶） |
| **`ll`** | `eza -la --icons --group-directories-first` | 详细列表（含隐藏文件、权限、大小与修改时间） |
| **`la`** | `eza -a --icons --group-directories-first` | 简洁列表（含以 `.` 开头的隐藏文件） |
| **`lt`** | `eza --tree --level=2 --icons` | 以 2 层彩色目录树展示结构 |
| **`cat <文件>`** | `bat --paging=never <文件>` | 语法高亮 + 行号查看文件内容（直接输出不分页） |
| **`z <关键词>`** | `zoxide`（Bash 集成跳转函数） | 智能跳目录（只要去过一次，任何位置敲 `z nixos` 秒进 `~/nixos-config`） |
| **`rg <关键词>`** | `ripgrep` | 极速递归搜索文件内容（自动跳过 `.git` 与忽略文件） |
| **`fd <文件名>`** | `fd`（`fd-find`） | 极速按文件名查找文件（替代语法繁琐的 `find`） |
| **`cd -`** / **`cd ~`** | `change directory`（Bash 内置） | 返回上一个目录 / 回到用户主目录 `/home/flynn` |
| **`pwd`** | `print working directory`（Bash 内置） | 打印当前所在的完整绝对路径 |
| **`htop`** | `htop`（资源监视器） | 轻量终端交互式任务管理器，查看 CPU/内存/进程（按 `q` 退出） |
| **`df -h`** | `disk free --human-readable` | 以 GB / MB 易读单位查看各分区磁盘占用与剩余空间 |
| **`fastfetch`** | `fastfetch` | 查看系统版本、内核、CPU、内存与桌面环境概要 |

### 3. 桌面卡死紧急自救 (TTY / Teletype 纯文本控制台切换)
| 快捷键 | 功能 | 说明 |
| :--- | :--- | :--- |
| **`Ctrl + Alt + F2`** ~ **`F6`** | 切换到纯文本控制台 | 万一图形界面卡死，切过来登录后可 `pkill <程序名>`（`process kill`）、`htop` 或 `sudo reboot` |
| **`Ctrl + Alt + F1`** | 切回 DWM 图形桌面 | 返回 `tty1` 桌面会话 |

---

## 六、 Speedrun 计时器与番茄钟

终端快捷命令 **`timer`** 是 **`speedrun-timer`** 的快捷包装（定义于 [modules/desktop-dwm.nix](../modules/desktop-dwm.nix)，源码位于 [scripts/dwm/speedrun-timer.sh](../scripts/dwm/speedrun-timer.sh) 与 [scripts/dwm/pomodoro-heatmap.py](../scripts/dwm/pomodoro-heatmap.py)，空闲零后台进程，仅运行时每秒更新顶栏；跨午夜由 `speedrun-timer-midnight.timer` 自动刷新今日计数）：

| 命令（`timer` = `speedrun-timer`） | 状态栏显示 | 说明 |
| :--- | :--- | :--- |
| *(常态 / 空闲)* | `[ 3]` | 显示今日已完成的番茄钟个数（午夜自动归零） |
| `timer pomo`（或 `timer pomodoro`） | `[ 24:59]` → `[󰅶 04:59]` | 启动固定 **25 分钟专注 ↔ 5 分钟休息** 不间断循环；专注中途重开或复位则当前未完成番茄直接作废不计数，休息阶段保留已完成计数 |
| `timer run` | `[󰐕 00:00:01]` | 启动正向跑表 |
| `timer 15m`（或 `timer 1h30m`） | `[󰍴 00:14:59]` | 启动自定义一次性倒计时，到期 `[󰄬 00:00:00]` |
| `timer pause` / `resume` / `toggle` | `[󰏤 18:32]` | 暂停 / 恢复 / 切换（番茄钟暂停后可续跑，不作废） |
| `timer stop`（或 `reset`） | `[ 3]` | 停止并回到常态今日番茄计数 |
| `timer stats`（或 `timer heatmap`） | *(居中悬浮窗)* | 打开半年（6 个月）全英文 GTK3/Cairo 番茄钟仪表盘与圆角热力图：顶部 KPI 卡片 + 鼠标悬停浮泡查每日详情，`←`/`→`（或 `h`/`l`）翻月，`0` 回最新窗口，`q`/`Esc` 关闭 |
| `timer backup` | *(终端输出)* | 将本地 `~/.local/share/speedrun-timer/pomodoro.tsv` 与仓库 [data/pomodoro.tsv](../data/pomodoro.tsv) 按日取大值无损合并，便于 `git push` 跨机迁移 |

> [!TIP]
> **通知与提示音**：开始计时触发自动消失的 `dunst` 提示与轻柔单音；番茄专注结束、休息结束或倒计时归零触发 **常驻 `critical` 弹窗**（需手动点掉防漏看）并配 PipeWire 柔和和弦提示音。新电脑执行 `./scripts/link-dotfiles.sh` 即可自动从 [data/pomodoro.tsv](../data/pomodoro.tsv) 接上历史统计。

---

## 七、 MPV 播放器快捷键

已集成 **`uosc`** 现代悬浮界面与 **`thumbfast`** 进度条缩略图，配置见 [dotfiles/mpv/mpv.conf](../dotfiles/mpv/mpv.conf) 与 [dotfiles/mpv/input.conf](../dotfiles/mpv/input.conf)。

| 快捷键 | 功能 | 说明 |
| :--- | :--- | :--- |
| `SPACE` | 暂停 / 恢复 | — |
| `f` | 切换全屏 / 浮动窗口 | — |
| `ESC` / `q` | 保存进度并退出 | `Q` 为不保存进度直接退出（仅记忆进度与音/字幕轨） |
| `←` / `→` / `Shift + ←/→` | 快退 / 快进 5s / 30s | — |
| `滚轮 / 圆盘画圈` / `↑` `↓` | 音量 ±2% | 适配松下圆盘触摸板；`m` 静音 |
| `Ctrl + ←` / `Ctrl + →` | 按台词逐句跳转 | `sub-seek -1 / 1`，刷番与外语学习利器 |
| `[` / `]` / `{` / `}` / `Backspace` | 倍速调节 / 复位 1.0x | 自动开启变速不变调 |
| `v` / `j` / `J` / `#` | 字幕显隐 / 切字幕 / 切音轨 | 16:9 视频字幕优先落在 16:10 下黑边 |
| `s` / `S` / `Ctrl + s` | 含字幕 / 纯画面 / 窗口截图 | 无损 PNG 存至 `~/Pictures/mpv` |
| `d` | 开关抗色带滤镜 (`deband`) | 默认关闭以省电，看暗场/番剧可按需开启 |
| `Shift + I` | 实时性能统计面板 | 查看 VA-API 硬解状态与掉帧数 |

---

## 八、 YACReader 漫画阅读与 `epub2cbz`

`.cbz` / `.cbr` 已在 [modules/apps.nix](../modules/apps.nix) 默认关联 **`YACReader`**；本地 `.epub` 漫画可先用内置无损脚本 [scripts/epub2cbz.py](../scripts/epub2cbz.py) 转为 `.cbz` 后阅读。

### 1. `.epub` 无损转 `.cbz` (`epub2cbz`)
按 EPUB OPF/HTML 真实页序提取原图，自动还原 Kmoe `kimageraw` 未旋转满血跨页，`ZIP_STORED` 零二次压缩：

```bash
epub2cbz -d ~/Manga/<漫画目录>   # 整夹批量转 .cbz，校验落盘后自动删原 .epub
epub2cbz <单卷.epub>             # 单卷试转（保留原 .epub；覆盖已有加 -f）
epub2cbz --help                  # 查看全部参数与示例
```

### 2. 日漫双页与书架最佳实践
- **4 步进入沉浸日漫双页**（调一次自动记忆）：按 **`D`** 开双页 → 点顶栏或右键勾选 **`Double page manga mode`**（从右向左）→ 按 **`A`** 切自适应满屏 → 按 **`F`** 全屏 + **`H`** 隐藏顶栏。
- **书架与跨卷连播**：`Super + p` 启动 **`YACReaderLibrary`**，新建书库指向 `~/Manga`，自动生成封面书架并记忆各卷进度；按 **`C`** 进偏好设置可改纯黑背景，右键 → **`Edit shortcuts`** 可自定义键位。

### 3. YACReader 常用快捷键
| 快捷键 | 功能 | 说明 |
| :--- | :--- | :--- |
| `→` / `←`（或 `Space` / `B`） | 下一页 / 上一页（自动滚页） | `Home` / `End` 跳首尾页 |
| `Ctrl + Shift + ←` / `→` | 双页跨页对齐微调 | 封面导致正文左右跨页错位时，整体偏移 ±1 页一键对齐 |
| `D` / `A` / `W` | 双页开关 / 自适应宽高 / 原始尺寸 | 宽屏跨页在双页模式下自动独占全屏正放 |
| `F` / `H` / `I` | 全屏 / 显隐工具栏 / 显隐信息条 | 信息条显示当前页码与时间；双击画面也可切全屏 |
| `Z` | 局部放大镜 | 看极小字注释神器；滚轮调镜框大小、`Shift + 滚轮` 调倍率 |
| `S` / `G` | 底部 3D 缩略图快跳 / 输入页码跳转 | `S` 呼出后滚轮选页 + `Enter` 跳转 |
| `Ctrl + M` / `M` | 添加或取消书签 / 打开书签列表 | — |
| `L` / `R` / `C` | 左旋 90° / 右旋 90° / 偏好设置 | `O` 开单卷、`Ctrl + O` 开目录、`F1` 帮助、`Esc` 退出 |

---

## 九、 Zathura 极简 PDF 阅读器

`.pdf` 已在 [modules/apps.nix](../modules/apps.nix) 默认关联 **`Zathura`**（MuPDF 引擎），配色与字体位于 [dotfiles/zathura/zathurarc](../dotfiles/zathura/zathurarc)（Catppuccin Mocha Blue 风格、默认铺满页宽、划选文本直接进 `Ctrl + V` 剪贴板）。

> [!TIP]
> **暗色护眼反色开关**：默认已启用 Catppuccin Mocha 暗色反色并保留插图原色；阅读深色 PPT 或彩色扫描件时，随时按 **`Ctrl + r`** 秒切回纸面原色（若想默认原色，将 `dotfiles/zathura/zathurarc` 中的 `set recolor true` 改为 `false` 即可，无需 `rebuild`）。

### 1. 翻页、跳转与搜索（Vim 风格）
| 快捷键 | 功能 | 说明 |
| :--- | :--- | :--- |
| `j` / `k` / `h` / `l`（或方向键） | 上下左右平滑滚动 | 兼容松下圆形触摸板边缘画圈滚页 |
| `Ctrl + d` / `Ctrl + u` | 向下 / 向上滚半页 | `Space` / `Shift + Space`（或 `Ctrl + f` / `Ctrl + b`）滚整页 |
| `J` / `K`（或 `PgDn` / `PgUp`） | 下一整页 / 上一整页 | `H` / `L` 跳当前页顶 / 页底，`P` 对齐当前页 |
| `gg` / `G` / `<页码>G` | 首页 / 末页 / 跳至第 N 页 | 例：依次敲 `42G` 直接跳到第 42 页 |
| `Ctrl + o` / `Ctrl + i` | 返回上一个跳转点 / 前进 | 点击目录、文内交叉引用或搜索跳转后回溯神器 |
| `/` / `?` | 向下 / 向上全文搜索 | `n` 下一个匹配、`N` 上一个匹配、`Esc` 取消高亮 |
| `m<字母>` / `'<字母>` | 设置 / 跳转临时书签 | 例：`ma` 标记当前位置，之后按 `'a` 一键跳回 |

### 2. 目录、视图、缩放与链接
| 快捷键 | 功能 | 说明 |
| :--- | :--- | :--- |
| `Tab` | 开关 PDF 章节目录（Index 模式） | 目录内：`j`/`k` 移动、`l`/`h`（或 `zo`/`zc`）展开折叠、`zR`/`zM` 全部展开折叠、`Enter` 跳转、`Tab`/`Esc` 退出 |
| `s` / `a` | 适应页宽 / 最佳整页适应 | 默认打开为适应页宽（`adjust-open = width`） |
| `+` / `-` / `=`（或 `Ctrl + 滚轮`） | 放大 / 缩小 / 恢复 100% | 也支持 `zI` / `zO` / `z0` 与 `<比例>=`（如 `120=`） |
| `d` / `D` | 开关双页并排 / 切换双页奇偶对齐 | `w` 切换单页隔离模式 |
| `Ctrl + r` | 开关暗色护眼反色 (`recolor`) | 在 Catppuccin Mocha 暗色与 PDF 纸面原色间即时切换 |
| `f` / `F` / `c` | 键盘标号点链接 / 预览链接 / 复制链接 | 无需鼠标点击参考文献或目录超链接 |
| `F11` / `F5` / `r` | 全屏 / 演讲模式 / 顺时针旋转 90° | `R` 重载当前文件（编译 LaTeX 时自动热刷新） |
| `Ctrl + n` / `Ctrl + m` | 显隐底部状态栏 / 命令输入栏 | `:info` 查看文档信息，`:open <路径>` 打开新文件，`q` 退出 |
| **左键拖拽** / **中键拖拽** | 划选复制文本 / 抓手平移页面 | 已配置 `selection-clipboard clipboard`，划完直接 `Ctrl + V` 粘贴 |

---

## 十、 网络与蓝牙管理 (Wi-Fi & Bluetooth)

### 1. Wi-Fi (`nmtui` = NetworkManager TUI / `nmcli` = NetworkManager CLI)
* **交互式管理（推荐）**：终端运行 `nmtui` → 选择「激活连接」。
* **命令行直连**：`nmcli dev wifi connect "WiFi名称" password "密码"`（`dev` = `device`）
* **查看当前连接**：`nmcli connection show --active`（顶栏通过事件驱动 `wifi-watch` 零轮询直显 SSID，源码见 [scripts/dwm/wifi-watch.sh](../scripts/dwm/wifi-watch.sh)）。

### 2. 蓝牙 (`bluetuith` / `bluetoothctl` = Bluetooth Control)
* **TUI 图形管理（推荐）**：运行 `bluetuith`
  * `s` 扫描 · `↑`/`↓` 选择 · `Shift+P` 配对 · `Enter` 设 **Trust（开盖自动回连）** · `c` 连接 · `d` 断开 · `i` 看电量/编码 · `q` 退出
* **命令行速查**：
  ```bash
  bluetoothctl devices                  # 查看已配对设备 MAC
  bluetoothctl connect <MAC>            # 手动回连
  bluetoothctl disconnect [MAC]         # 断开连接
  bluetoothctl info                     # 查看电量与音频编码
  ```

---

## 十一、 防困生存键 (`less` / `man` / `nvim`)

Linux 新手最常遇到“看日志或打开编辑器后不知道怎么退出”，记住这几个键永不卡壳：

| 程序（全称） | 常用按键 | 说明 |
| :--- | :--- | :--- |
| **`less`**（分页查看器）/ **`man`**（`manual`，命令手册）/ **`git log`** / **`journalctl`**（系统日志查看器） | **`q`** 退出 · `j`/`k` 上下滚 · `Space` 翻页 · **`/关键词`** 搜索 · `n` 下一个 | 任何占满屏幕的分页浏览界面，按 **`q`** 都能直接退出 |
| **`nvim`**（Neovim）/ **`vim`** | `i` 进入输入 · **`Esc`** 退回命令模式 · **`Ctrl + s`** / **`:w`** 保存 · **`:q`** 退出 · **`:wq`** 保存并退出 · **`:q!`** 强制不保存退出 | 输完 `:wq` 或 `:q!` 后按回车即可安全脱身；完整 Neovim IDE 与新手教程见 [docs/NEOVIM.md](NEOVIM.md) |
