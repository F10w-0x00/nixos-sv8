---
name: sv8-shortcuts-and-skills
description: Panasonic Let's Note CF-SV8 NixOS + DWM 桌面快捷键、松下圆盘手势、现代化终端技巧、MPV 播放器与网络/蓝牙操作速查手册。
---

# Panasonic Let's Note CF-SV8 操作与快捷键手册 (SKILL)

本文档集中收录日常高频操作与快捷键，所有条目均与当前仓库配置严格同步。

## 目录索引

- [一、 DWM 平铺窗口管理器](#一-dwm-平铺窗口管理器)
- [二、 松下硬件 Fn 热键与截图](#二-松下硬件-fn-热键与截图)
- [三、 松下圆形触摸板手势](#三-松下圆形触摸板手势)
- [四、 Speedrun 计时器与番茄钟](#四-speedrun-计时器与番茄钟)
- [五、 Alacritty 与现代化终端技巧](#五-alacritty-与现代化终端技巧)
- [六、 MPV 播放器快捷键](#六-mpv-播放器快捷键)
- [七、 网络与蓝牙管理 (Wi-Fi & Bluetooth)](#七-网络与蓝牙管理-wi-fi--bluetooth)

---

## 一、 DWM 平铺窗口管理器

> [!NOTE]
> 修饰主键（`MODKEY`）为 **`Super` 键**（Windows 徽标键），定义位于 [pkgs/dwm/config.h](../pkgs/dwm/config.h)。

### 1. 应用呼出与会话控制
| 快捷键 | 功能 | 说明 |
| :--- | :--- | :--- |
| `Super + Shift + Return` | 打开终端 | 启动 Alacritty（Catppuccin Mocha 配色，无边框 12px 边距） |
| `Super + p` | 应用启动器 | 呼出顶部 `dmenu`，忽略大小写模糊匹配 |
| `Super + s` | 计时器选单 | 呼出单行 `dmenu` 选单（Speedrun / 1h / 2h / 4h / Pause / Reset），也可直接输入如 `25m` |
| `Super + Shift + s` | 计时器暂停 / 继续 | 全局一键切换跑表或倒计时的暂停与继续 |
| `Super + Shift + l` | 安全锁屏 | 启动 `slock` 黑屏锁屏，盲打用户密码回车解锁 |
| `Super + Shift + c` | 关闭当前窗口 | 销毁当前聚焦窗口 |
| `Super + b` | 显示 / 隐藏顶栏 | 切换 `slstatus` 顶栏显示 |
| `Super + Shift + q` | 退出 DWM | 结束 X11 会话返回 TTY |

### 2. 布局、焦点与工作区 (Tags 1~6)
| 快捷键 | 功能 | 说明 |
| :--- | :--- | :--- |
| `Super + t` / `f` / `m` | 切换布局 | 平铺 `[]=` / 浮动 `><>` / 单窗全屏 `[M]` |
| `Super + Space` | 切回上一布局 | 在最近两种布局间快速往返 |
| `Super + Shift + Space` | 单窗口浮动开关 | 仅切换当前窗口的浮动/平铺状态 |
| `Super + j` / `k` | 切换焦点 | 在当前工作区窗口栈中顺/逆时针切换 |
| `Super + Return` | 提升至主屏 (Zoom) | 与左侧 Master 主屏对调 |
| `Super + h` / `l` | 调整主屏宽度 | Master 区域宽窄步进 `±5%` |
| `Super + i` / `d` | 增减主屏窗口数 | 调整左侧 Master 区容纳窗口数量 |
| `Super + 1` ~ `6` | 切换工作区 | 跳转至 1~6 号虚拟桌面 |
| `Super + Shift + 1` ~ `6` | 移动窗口至工作区 | 将当前窗口移入对应虚拟桌面 |
| `Super + 0` / `Shift + 0` | 全局视图 / 跨区置顶 | 查看全部标签 / 将当前窗口钉在所有标签 |
| `Super + Tab` | 返回上一工作区 | 两个工作区间秒切 |

### 3. 鼠标与顶栏交互
| 操作 | 区域 | 效果 |
| :--- | :--- | :--- |
| `Super + 左键拖动` | 窗口内 | 转为浮动并拖动位置 |
| `Super + 右键拖动` | 窗口内 | 自由缩放浮动窗口大小 |
| `Super + 中键点击` | 窗口内 | 切换浮动 / 平铺 |
| `左键点击` / `中键点击` | 顶栏标签 / 标题 / 右侧状态区 | 切标签 / 提升主屏 / 新开 Alacritty |

---

## 二、 松下硬件 Fn 热键与截图

| 按键 | 后端 | 功能 |
| :--- | :--- | :--- |
| `Fn + F1` / `Fn + F2` | `brightnessctl` | 屏幕背光降低 / 提高 5% |
| `Fn + F4` | PipeWire (`wpctl`) | 静音切换 |
| `Fn + F5` / `Fn + F6` | PipeWire (`wpctl`) | 音量降 / 升 5%（上限 150%，顶栏自动区分外放 `󰕾` 与有线/蓝牙耳机 `󰋋`） |
| 麦克风静音键 | PipeWire (`wpctl`) | 麦克风静音切换 |
| `PrtSc` | `maim` + `satty` + `xclip` | 框选区域截图 → Satty 标注 → 自动复制并存至 `~/Pictures/Screenshots` |
| `Shift + PrtSc` | `maim` + `satty` + `xclip` | 全屏截图并进入 Satty 标注归档 |

---

## 三、 松下圆形触摸板手势

由 `xf86-input-synaptics` 驱动（`CircScrollDelta = "0.4"`，配置见 [hosts/sv8/sv8.nix](../hosts/sv8/sv8.nix)）：

| 手势 | 效果 |
| :--- | :--- |
| **边缘顺时针 / 逆时针画圈** | 无极向下 / 向上平滑滚动（在 MPV 内联动调音量） |
| **单指 / 双指 / 三指轻触** | 左键 / 右键 / 中键 |
| **双指平移** | 标准上下滚动（与边缘画圈共存） |

---

## 四、 Speedrun 计时器与番茄钟

脚本位于 [scripts/dwm/speedrun-timer.sh](../scripts/dwm/speedrun-timer.sh)，顶栏常驻 `[00:00:00]`：

| 命令 | 状态栏显示 | 说明 |
| :--- | :--- | :--- |
| `timer run` | `[󰐕 00:00:01]` | 启动正向跑表 |
| `timer 25m`（或 `timer 25`） | `[󰍴 00:24:59]` | 启动 25 分钟倒计时，归零显示 `[󰄬 00:00:00]` 并弹窗提醒 |
| `timer 1h30m` | `[󰍴 01:29:59]` | 支持 `h` / `m` / `s` 自由组合 |
| `timer pause` / `resume` / `toggle` | `[󰏤 ...]` | 暂停 / 恢复 / 切换 |
| `timer stop`（或 `reset`） | `[00:00:00]` | 归零复位 |

---

## 五、 Alacritty 与现代化终端技巧

终端配置见 [dotfiles/alacritty/alacritty.toml](../dotfiles/alacritty/alacritty.toml) 与 [modules/terminal.nix](../modules/terminal.nix)。

### 1. Alacritty 与 Readline 快捷键
| 快捷键 / 操作 | 功能 | 说明 |
| :--- | :--- | :--- |
| `鼠标划选` | 自动复制 | 已开启 `save_to_clipboard = true`，划选即进系统剪贴板；打字自动隐藏光标 |
| `Ctrl + Shift + c` / `v` | 复制 / 粘贴 | 系统剪贴板显式复制粘贴 |
| `Shift + PageUp` / `PageDown` | 回滚历史 | 支持 10000 行滚动缓冲 |
| `Ctrl + Shift + +` / `-` / `Ctrl + 0` | 缩放字号 | 动态调整字体大小，默认 13pt |
| `↑` / `↓` | 按前缀搜历史 | 例如输入 `sudo` 后按 `↑`，仅翻找 `sudo` 开头的历史命令 |
| `Tab` | 忽略大小写补全 | 路径与命令补全不区分大小写 |
| `Ctrl + R` | `fzf` 模糊搜历史 | 瞬间检索 10000 条去重命令历史 |
| `Ctrl + T` | `fzf` 模糊找文件 | 快速插入当前目录树中的文件路径 |

### 2. 现代 CLI 效率工具与内置别名
| 命令 / 别名 | 对应工具 | 用途示例 |
| :--- | :--- | :--- |
| `z <关键词>` | `zoxide` | 智能目录跳转（如 `z nixos` 秒进 `~/nixos-config`） |
| `ls` / `ll` / `la` / `lt` | `eza` | 带 Nerd Font 图标的列表 / 详情 / 2 层目录树 |
| `cat <文件>` | `bat` | 语法高亮查看文件内容（不分页） |
| `rg <关键词>` | `ripgrep` | 极速递归全文搜索（自动忽略 `.git` / `.gitignore`） |
| `fd <文件名>` | `fd` | 极速文件查找 |
| `rebuild` | `nixos-rebuild` | 一键 `sudo nixos-rebuild switch --flake ~/nixos-config#$(hostname)` 并输出包 Diff |

---

## 六、 MPV 播放器快捷键

MPV 已集成 **`uosc`** 现代悬浮界面与 **`thumbfast`** 进度条缩略图预览，配置见 [dotfiles/mpv/mpv.conf](../dotfiles/mpv/mpv.conf) 与 [dotfiles/mpv/input.conf](../dotfiles/mpv/input.conf)。

| 快捷键 | 功能 | 说明 |
| :--- | :--- | :--- |
| `SPACE` | 暂停 / 恢复 | — |
| `f` | 切换全屏 / 浮动窗口 | — |
| `ESC` / `q` | 保存进度并退出 | `Q` 为不保存进度直接退出（仅记忆进度与音/字幕轨） |
| `←` / `→` / `Shift + ←/→` | 快退 / 快进 5s / 30s | — |
| `滚轮 / 圆盘画圈` / `↑` `↓` | 音量 ±2% | 深度适配松下圆盘触摸板；`m` 静音 |
| `Ctrl + ←` / `Ctrl + →` | 按台词逐句跳转 | `sub-seek -1 / 1`，刷番与外语学习常用 |
| `[` / `]` / `{` / `}` / `Backspace` | 倍速调节 / 复位 1.0x | 自动开启变速不变调 |
| `v` / `j` / `J` / `#` | 字幕显隐 / 切字幕 / 切音轨 | 16:9 视频字幕优先落在 16:10 下黑边 |
| `s` / `S` / `Ctrl + s` | 含字幕 / 纯画面 / 窗口截图 | 无损 PNG 存至 `~/Pictures/mpv` |
| `Shift + I` | 实时性能统计面板 | 查看 VA-API 硬解状态与掉帧数 |

---

## 七、 网络与蓝牙管理 (Wi-Fi & Bluetooth)

### 1. Wi-Fi (`nmtui` / `nmcli`)
* **交互式管理（推荐）**：终端运行 `nmtui` → 选择「激活连接」。
* **命令行直连**：`nmcli dev wifi connect "WiFi名称" password "密码"`
* **查看当前连接**：`nmcli connection show --active`（顶栏已通过原生 `wifi_essid` 零开销直显 SSID）。

### 2. 蓝牙 (`bluetuith` / `bluetoothctl`)
* **TUI 图形管理（推荐）**：运行 `bluetuith`
  * `s` 扫描开关 · `↑`/`↓` 选择 · `Shift+P` 配对 · `Enter` 设 **Trust（自动回连）** · `c` 连接 · `d` 断开 · `i` 看电量/编码 · `q` 退出
* **命令行速查**：
  ```bash
  bluetoothctl devices                  # 查看已配对设备 MAC
  bluetoothctl connect <MAC>            # 手动回连
  bluetoothctl disconnect [MAC]         # 断开连接
  bluetoothctl info                     # 查看电量与音频编码
  ```
