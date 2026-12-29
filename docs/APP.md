# Panasonic Let's Note CF-SV8 系统软件清单与应用手册 (APP)

本文档记录当前 NixOS + DWM 系统中所有已启用及按需保留的软件清单、职责与模块映射，全部使用相对路径链接，确保本地与 GitHub 均可直接跳转。

## 目录索引

- [一、 日常桌面与图形应用](#一-日常桌面与图形应用)
- [二、 终端效率工具与现代 CLI](#二-终端效率工具与现代-cli)
- [三、 开发语言、编译器与编辑器](#三-开发语言编译器与编辑器)
- [四、 系统运维与硬件排障](#四-系统运维与硬件排障)
- [五、 DWM 桌面核心基础设施](#五-dwm-桌面核心基础设施)
- [六、 松下 CF-SV8 专有硬件驱动与工具](#六-松下-cf-sv8-专有硬件驱动与工具)
- [七、 已精简组件与按需恢复指南](#七-已精简组件与按需恢复指南)

---

## 一、 日常桌面与图形应用

| 软件 | 核心职责 | 启动方式 | 模块与配置 |
| :--- | :--- | :--- | :--- |
| **`firefox`** | 全局默认开源浏览器（命中国内 Nix 二进制缓存并由官方公钥验签） | `Super + p` → `firefox` | [modules/apps.nix](../modules/apps.nix) |
| **`zathura`** (`pdf-mupdf`) | 极简 Vim 风格 PDF/DjVu/PS 阅读器（Catppuccin Mocha Blue 配色与暗色反色，已关联 `.pdf`） | `Super + p` → `zathura` 或双击 `.pdf` | [modules/apps.nix](../modules/apps.nix) · [zathurarc](../dotfiles/zathura/zathurarc) |
| **`mpv`** (`uosc` + `thumbfast`) | 极简音视频播放器，VA-API 硬件解码，含现代悬浮控制条与进度条缩略图 | `mpv <文件>` 或文件关联 | [modules/apps.nix](../modules/apps.nix) · [mpv.conf](../dotfiles/mpv/mpv.conf) · [input.conf](../dotfiles/mpv/input.conf) |
| **`thunar`** (`gvfs` + `tumbler`) | 轻量 GTK3 文件管理器（`F3` 双栏分屏、多标签、批量重命名、右键 Alacritty、图形回收站与按需缩略图，已关联 `inode/directory`） | `Super + p` → `thunar` 或“在文件夹中显示” | [modules/apps.nix](../modules/apps.nix) · [modules/services.nix](../modules/services.nix) |
| **`anki`** | 间隔重复记忆卡片学习软件 | `Super + p` → `anki` | [modules/apps.nix](../modules/apps.nix) |
| **`yacreader`** (`YACReader` / `YACReaderLibrary`) | 专业漫画阅读器与书架管理（日漫双页、自动宽屏跨页、无缝连卷，已关联 `.cbz`/`.cbr`） | `Super + p` → `YACReader` 或双击 `.cbz` | [modules/apps.nix](../modules/apps.nix) |
| **`localsend`** | 局域网跨设备免配互传工具 | `Super + p` → `localsend_app` | [modules/apps.nix](../modules/apps.nix) |
| **`clash-verge`** *(按需注释)* | 系统级代理客户端（当前有意注释未启用，保留配置块便于按需恢复） | 取消注释并 `rebuild` 后使用 | [modules/services.nix](../modules/services.nix) |

---

## 二、 终端效率工具与现代 CLI

| 工具 | 核心职责 | 使用方式 / 别名 | 模块与配置 |
| :--- | :--- | :--- | :--- |
| **`alacritty`** | GPU 加速极简终端（10000 行回滚、划选自动复制、打字隐藏鼠标） | `Super + Shift + Return` | [modules/terminal.nix](../modules/terminal.nix) · [alacritty.toml](../dotfiles/alacritty/alacritty.toml) |
| **`starship`** | 极速 Rust 提示符（Git / Python / Nix-Shell / 命令耗时，Catppuccin 风格） | 终端自动启用 | [modules/terminal.nix](../modules/terminal.nix) |
| **`fzf`** | 模糊搜索历史命令与文件 | `Ctrl + R` / `Ctrl + T` | [modules/terminal.nix](../modules/terminal.nix) |
| **`zoxide`** | 智能目录记忆跳转 | `z <关键词>` | [modules/terminal.nix](../modules/terminal.nix) |
| **`eza`** | 带 Nerd Font 图标的现代 `ls` | `ls` / `ll` / `la` / `lt` | [modules/terminal.nix](../modules/terminal.nix) |
| **`bat`** | 语法高亮版 `cat` | `cat <文件>` | [modules/terminal.nix](../modules/terminal.nix) |
| **`ripgrep` (`rg`) & `fd`** | 极速全文检索与文件查找 | `rg <模式>` / `fd <名称>` | [modules/terminal.nix](../modules/terminal.nix) |
| **`trash-cli`** | 安全命令行回收站 + 每周自动清理 14 天前旧垃圾 | `tp` / `tl` / `tu` / `te` | [modules/terminal.nix](../modules/terminal.nix) |
| **`epub2cbz`** | 按 EPUB OPF/HTML 真实阅读页序无损重打包漫画为 `.cbz`（零二次压缩、支持批量与 `-d` 删原文件） | `epub2cbz [-d] <文件/目录>` | [modules/apps.nix](../modules/apps.nix) · [epub2cbz.py](../scripts/epub2cbz.py) |

---

## 三、 开发语言、编译器与编辑器

| 工具 | 核心职责 | 启动方式 | 模块与配置 |
| :--- | :--- | :--- | :--- |
| **`neovim`** & **`vim`** | 声明式专业终端 IDE (`nvim`，含 Catppuccin Mocha、Obsidian 级双模式 Markdown 阅览、38 门 Treesitter、Blink.cmp、19 个全栈 LSP/格式化器，详见 [docs/NEOVIM.md](NEOVIM.md)) 与轻量救援编辑器 (`vim`) | `nvim` / `vim` | [modules/neovim.nix](../modules/neovim.nix) · [dotfiles/nvim/](../dotfiles/nvim/) · `vim`: [modules/base.nix](../modules/base.nix) |
| **`lazygit`** | 终端 Git 专业 TUI 界面（可在 Neovim 内按 `Space + g g` 浮窗呼出） | `lazygit` 或 `Space + g g` | [modules/neovim.nix](../modules/neovim.nix) |
| **`vscode`** | 图形化全功能 IDE | `Super + p` → `code` | [modules/apps.nix](../modules/apps.nix) · [settings.json](../dotfiles/Code/settings.json) |
| **`gcc`, `gdb`, `gnumake`, `cmake`** | C/C++ 编译、调试与构建工具链 | 终端调用 | [modules/dev.nix](../modules/dev.nix) |
| **`cargo`, `rustc`, `clippy`** | Rust 编译器、包管理与 `clippy` 静态检查（配合 `rust-analyzer`） | 终端调用 / Neovim LSP | [modules/dev.nix](../modules/dev.nix) · LSP: [modules/neovim.nix](../modules/neovim.nix) |
| **`python3`, `uv`, `ruff`** | Python 3 运行时、极速包管理与代码检查/格式化（详见 [docs/PYTHON.md](PYTHON.md)） | `python3` / `uv` / `ruff` | [modules/dev.nix](../modules/dev.nix) |
| **`go`** | Go 语言编译与工具链 (`go` / `gofmt`，LSP `gopls` 与 `gofumpt` 由 Neovim 模块提供) | `go` / `gofmt` | [modules/dev.nix](../modules/dev.nix) · LSP: [modules/neovim.nix](../modules/neovim.nix) |
| **`jdk25`, `maven`, `gradle_9`** | Java 25 开发套件（自动导出 `JAVA_HOME`）+ Maven & Gradle 9 构建工具（三者与 `jdtls` 共用同一份 `jdk25`） | `java` / `javac` / `mvn` / `gradle` | [modules/dev.nix](../modules/dev.nix) · LSP: [modules/neovim.nix](../modules/neovim.nix) |
| **`nodejs`, `pnpm`, `typescript`, `tsx`** | JavaScript / TypeScript 运行时、高速包管理、编译器与直跑工具 (`node`/`npm`/`npx`/`pnpm`/`tsc`/`tsx`) | `node` / `pnpm` / `tsc` / `tsx` | [modules/dev.nix](../modules/dev.nix) · LSP: [modules/neovim.nix](../modules/neovim.nix) |
| **`git`** | 分布式版本控制 | `git` | [modules/dev.nix](../modules/dev.nix) |
| **`direnv` (`nix-direnv`)** | 目录级自动激活 `nix develop` / `flake` 环境 | 进出目录自动触发 | [modules/dev.nix](../modules/dev.nix) |
| **`nix-ld`** | 允许直接运行非 Nix 预编译动态链接二进制 | 系统级透明生效 | [modules/dev.nix](../modules/dev.nix) |

---

## 四、 系统运维与硬件排障

| 工具 / 服务 | 核心职责 | 使用方式 | 模块位置 |
| :--- | :--- | :--- | :--- |
| **`openssh` (`sshd`)** | 局域网安全远程管理（仅允许公钥认证，禁用密码与 root 登录；公钥存于 `~/.ssh/authorized_keys`） | 远端 `ssh flynn@<IP>` | [modules/services.nix](../modules/services.nix) |
| **`bluetuith`** | 终端 TUI 蓝牙管理器（手感对齐 `nmtui`） | 终端执行 `bluetuith` | [modules/apps.nix](../modules/apps.nix) |
| **`htop`** | 轻量终端交互式进程与内存监控器（传统真实内存口径、按 `F10`/`q` 退出） | 终端执行 `htop` | [modules/base.nix](../modules/base.nix) |
| **`gdu`** | 多线程交互式磁盘空间分析器（查看各目录大小与确认删除；查全盘用 `sudo gdu -x /`） | 终端执行 `gdu ~` / `sudo gdu -x /` | [modules/base.nix](../modules/base.nix) |
| **`fastfetch`** | 极速硬件与系统信息看板 | 终端执行 `fastfetch` | [modules/base.nix](../modules/base.nix) · [config.jsonc](../dotfiles/fastfetch/config.jsonc) |
| **`tree`, `wget`, `curl`, `pciutils`, `usbutils`** | 目录树、网络下载与 PCI/USB 硬件诊断（`lspci` / `lsusb`） | 终端调用 | [modules/base.nix](../modules/base.nix) |
| **`link-dotfiles.sh`** | 幂等同步用户级 Dotfiles 软链与番茄历史快照（支持 `--dry-run`，不覆盖已有 VS Code 设置或本地统计） | `./scripts/link-dotfiles.sh` | [scripts/link-dotfiles.sh](../scripts/link-dotfiles.sh) |
| **`power-profile` & `power-report`** | 离电自动后台功耗统计（拔电/电池开机自动启停、插电零常驻、30s 采样 + RAPL 拆解（仅 `isLaptop = true` 启用） + S3 睡眠分离 + Top 应用排行 + 插电 Dunst 简报，永久保留 `~/power-logs/` 历史）与手动采样脚本 `measure-power.sh` | 全自动运行；终端执行 `power-report` / `power-report --list` | [modules/power.nix](../modules/power.nix) · [power-profile.py](../scripts/power-profile.py) · [measure-power.sh](../scripts/measure-power.sh) |

---

## 五、 DWM 桌面核心基础设施

> [!IMPORTANT]
> 本组组件构成极简平铺桌面基座，**切勿随意移除**。辅助脚本已独立至 [scripts/dwm/](../scripts/dwm/) 并在构建期自动通过 `shellcheck` 校验。

| 组件 | 核心职责 | 配置文件 / 源码 |
| :--- | :--- | :--- |
| **`dwm`** | 极简 C 语言平铺窗口管理器（通用 120Hz 拖拽刷新 + `fixborders`，6 个工作区） | [modules/desktop-dwm.nix](../modules/desktop-dwm.nix) · [pkgs/dwm/config.h](../pkgs/dwm/config.h) |
| **`dmenu`** | 键盘驱动启动器与菜单（单一事实来源配置） | [pkgs/dmenu/config.h](../pkgs/dmenu/config.h) |
| **`slstatus`** | 顶栏状态监控（全原生 C 零 fork 读缓存：`volume-watch` / `wifi-watch` 双事件驱动 + 零空转计时器 + `@batteryEntry@`/`@uid@` 按 `isLaptop` 动态注入） | [pkgs/slstatus/config.h.in](../pkgs/slstatus/config.h.in) · [volume-watch.sh](../scripts/dwm/volume-watch.sh) · [wifi-watch.sh](../scripts/dwm/wifi-watch.sh) |
| **`picom`** | GLX 后端纯 VSync 合成器（关阴影/动画/透明，零延迟防撕裂） | [modules/desktop-dwm.nix](../modules/desktop-dwm.nix) |
| **`slock` & `xss-lock`** | 黑屏锁屏（SUID `/run/wrappers/bin/slock`）与合盖/空闲自动锁屏联动 | [modules/desktop-dwm.nix](../modules/desktop-dwm.nix) |
| **`dwm-screenshot`** (`maim` + `satty` + `xclip`) | 截图标注、剪贴板写入与自动归档（`~/Pictures/Screenshots`） | [dwm-screenshot.sh](../scripts/dwm/dwm-screenshot.sh) |
| **`speedrun-timer`** (`timer`) & **`pomodoro-heatmap`** | 顶栏正向跑表、25-5 不间断番茄钟循环（常态 `[ N]` + 常驻结束提醒/PipeWire 提示音 + 跨午夜刷新）、GTK3/Cairo 半年（6 个月）英文番茄钟热力图与 `timer backup` 跨机数据同步 | [speedrun-timer.sh](../scripts/dwm/speedrun-timer.sh) · [speedrun-timer-menu.sh](../scripts/dwm/speedrun-timer-menu.sh) · [pomodoro-heatmap.py](../scripts/dwm/pomodoro-heatmap.py) · [pomodoro.tsv](../data/pomodoro.tsv) |
| **`feh`, `dunst`, `udiskie`, `brightnessctl`, `autorandr`** | 壁纸 ([Kurisu.png](../wallpapers/Kurisu.png))、Catppuccin Mocha 通知 (`/etc/xdg/dunst/dunstrc`)、U 盘无托盘挂载、背光与多屏适配 | [modules/desktop-dwm.nix](../modules/desktop-dwm.nix) |
| **`fcitx5`** (`chinese-addons` + `zhwiki` + `catppuccin-fcitx5`) | 中文拼音输入法（`startx` 自动拉起、`Ctrl+Space` 切中英、窗口独立状态、Catppuccin Mocha Blue 皮肤、`fcitx5-configtool` 图形面板、Neovim 退回 Normal 自动切英，详见 [docs/IME.md](IME.md)） | [modules/fonts.nix](../modules/fonts.nix) · [modules/desktop-dwm.nix](../modules/desktop-dwm.nix) · [autocmds.lua](../dotfiles/nvim/lua/config/autocmds.lua) |
| **`adwaita-icon-theme` & Qt/GTK 暗色栈** | 原生低延迟 DPI 自适应 Adwaita 光标（24/48px）、GTK 3/4 暗色 (`dconf` + `settings.ini`) 与 Qt 暗色 (`adwaita-dark`) | [modules/appearance.nix](../modules/appearance.nix) · 字体: [modules/fonts.nix](../modules/fonts.nix)（含 `noto-fonts` 拉丁优先） |

---

## 六、 松下 CF-SV8 专有硬件驱动与工具

> [!NOTE]
> 仅针对 **CF-SV8** 本机硬件，全部收口在 [hosts/sv8/sv8.nix](../hosts/sv8/sv8.nix)，不污染 `hosts/template`。

| 驱动 / 工具 | 核心职责 |
| :--- | :--- |
| **`panasonic_laptop` & `acpi_call`** | 松下 WMI/ACPI 平台驱动与 EC 静音风扇曲线下发（开机 + 唤醒自动恢复） |
| **`thermald`** | Intel 第 8 代酷睿动态温控守护进程（显式使用标准 `thermal-conf.xml` 防松下固件阈值报错） |
| **`xf86-input-synaptics` & `xinput`** | 松下圆形触摸板边缘旋转滚动驱动（`CircScrollDelta = "0.4"`） |
| **`intel-media-driver`** | Intel UHD 620 VA-API 硬件视频解码驱动 |
| **`dvdplusrwtools`, `cdrkit`, `xorriso`** | 内置 SATA 光驱免提权刻录工具集（手册见 [docs/DVD-BURNING.md](DVD-BURNING.md)） |

---

## 七、 已精简组件与按需恢复指南

| 已精简组件 | 精简原因 | 恢复 / 临时使用方式 |
| :--- | :--- | :--- |
| **Steam 与 32 位 ALSA (`alsa.support32Bit`)** | 轻薄本离电后台唤醒高（~1.7W 额外功耗）且占 7GB+ 本地空间，已从系统配置与本机目录彻底精简 | 需用时在 [modules/apps.nix](../modules/apps.nix) 开启 `programs.steam.enable = true;` 并在 [modules/services.nix](../modules/services.nix) 恢复 `alsa.support32Bit = true;` |
| **Yuzu EA-4176 + `appimage-run`** | Switch 模拟在 SV8 10W 静音墙下负载过重，已迁至性能更强的主机；移除后释放 21GB+ 磁盘空间 | 无需在 SV8 恢复 |
| **`fwupd` 常驻服务** | 开机扫描耗时 ~10.5s 且 CF-SV8 无 LVFS 固件支持，默认保持关闭 | 偶尔需要检查时直接执行 `nix run nixpkgs#fwupd -- get-updates` |
| **`ayugram-desktop` & `qbittorrent-enhanced`** | 精简不再使用的 IM 与 BT 客户端，已移除配置与本地缓存数据（保留 `~/Videos/` 已下载视频） | 需用时在 [modules/apps.nix](../modules/apps.nix) 恢复 `ayugram-desktop` / `qbittorrent-enhanced` |
| **KVM / Libvirt / Virt-Manager 虚拟化栈** | 无虚拟机使用需求，彻底移除 `libvirtd`、`qemu_kvm`、`swtpm`、`virt-manager`、`virt-viewer` 与本机镜像释放 29 GiB+ 空间 | 需用时参考 Git 历史中的 `modules/virtualisation.nix`（ADR-12 Socket 按需激活）按需恢复 |
| **Docker 容器引擎** | 近期无容器使用场景，精简后台守护进程 | 按需新建模块启用 `virtualisation.docker.enable = true;` 并将用户加入 `docker` 组 |
| **Google Chrome 浏览器** | 闭源 Unfree 无法命中 Nix 二进制缓存且国内直连受阻，同时 X11 分数缩放存在 1px 透底缺陷；已切换至开源 `programs.firefox` | 如确需使用，在 [modules/apps.nix](../modules/apps.nix) 加回 `google-chrome` |
