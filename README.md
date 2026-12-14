# Panasonic Let's Note CF-SV8 NixOS 配置仓库

本仓库以 Nix Flake 声明式管理 **Panasonic Let's Note CF-SV8** (`CFSV8-2` / `CF-SV8SFKVS`) 的 NixOS 系统配置、X11 + DWM 极简平铺桌面与现代化终端工作流，同时提供与硬件解耦的 `hosts/template` 新机模板。

## 目录索引

- [文档导航](#文档导航)
- [5 分钟阅读导览](#5-分钟阅读导览)
- [目录结构](#目录结构)
- [改配置速查表](#改配置速查表)
- [常用运维命令](#常用运维命令)
- [新机安装与跨机复现](#新机安装与跨机复现)
- [硬件特性摘要 (CF-SV8)](#硬件特性摘要-cf-sv8)

---

## 文档导航

| 文档 | 内容速览 |
| :--- | :--- |
| **[docs/APP.md](docs/APP.md)** | 系统全量软件清单、职责定位、启动方式与模块映射 |
| **[docs/NEOVIM.md](docs/NEOVIM.md)** | 声明式 Neovim 专业 IDE 新手全指南（4 大模式、文本对象、LSP/补全/Git 快捷键与 7 天上手路线） |
| **[docs/SHORTCUTS.md](docs/SHORTCUTS.md)** | DWM 快捷键、Fn 热键、松下圆盘手势、终端效率技巧、MPV 与蓝牙/Wi-Fi 手册 |
| **[docs/IME.md](docs/IME.md)** | Fcitx5 中文输入法快捷键、进阶技巧、GUI 微调、Neovim 联动与排障手册 |
| **[docs/PYTHON.md](docs/PYTHON.md)** | Python 三层开发工作流（`uv` + `ruff` + `direnv` + VS Code） |
| **[docs/VIRTUALIZATION.md](docs/VIRTUALIZATION.md)** | KVM + Libvirt + Virt-Manager 与 Windows 虚拟机完整指南 |
| **[docs/DVD-BURNING.md](docs/DVD-BURNING.md)** | 内置光驱 DVD+R 免提权刻录、防休眠与校验指南 |
| **[CHECKLIST.md](CHECKLIST.md)** / **[NOTES.md](NOTES.md)** | 工程准则与验收门禁、硬件实测基线与切斯特顿栅栏架构决策录 (ADRs) |

---

## 5 分钟阅读导览

### 1. 核心入口文件
1. **[hosts/sv8/default.nix](hosts/sv8/default.nix) + [hosts/sv8/sv8.nix](hosts/sv8/sv8.nix)** — 主机层：`default.nix` 声明主机标识、`my.hardware.batteryName = "BAT1"` 与 `my.gaming.enable` 开关；`sv8.nix` 为**唯一的 CF-SV8 纯硬件配置**（EC88 静音温控 `acpi_call`、`thermald`、144 DPI、Intel UHD 620 VA-API、圆盘触摸板 `synaptics`、S3 `deep` 睡眠、`/` `noatime`、WWAN 关停、`00:1f.6` PM 保护与内置光驱）。
2. **[modules/desktop-dwm.nix](modules/desktop-dwm.nix) + [pkgs/dwm/config.h](pkgs/dwm/config.h)** — DWM 平铺桌面、X11 图形栈/`autorandr`/键盘连发、SUID `xss-lock`、`slstatus` 零 fork 缓存、Catppuccin `dunst` 通知、纯 VSync `picom` 与 `scripts/dwm/*`。
3. **[modules/power.nix](modules/power.nix)** — 通用电源管理：TLP 精简非默认策略（AC 放行睿频 / 离电禁睿频、ASPM、Runtime PM）、`logind` 电源键挂起、USB-C PD 暗光安全自动背光 (`ac-backlight`) 与离电自动功耗统计服务 (`power-profile.service` + `power-report`)。
4. **[modules/base.nix](modules/base.nix) + [modules/dev.nix](modules/dev.nix) + [modules/terminal.nix](modules/terminal.nix)** — OS 内核与维护（ZRAM 100% + VM sysctl、Nix `min-free`/`max-free` 与定时优化/GC、切换 Diff）、全栈开发工具链（含 `clippy`）、现代终端（Alacritty、Bash、Starship、`fzf`、`zoxide`、`trash-cli`）。
5. **[modules/services.nix](modules/services.nix) + [modules/apps.nix](modules/apps.nix)** — 系统常驻服务（NetworkManager、蓝牙、PipeWire、`xdg.portal`、`udisks2`、仅公钥 OpenSSH）与桌面应用套件（Chrome、VS Code、MPV、PCManFM、AyuGram、Anki、qBittorrent、LocalSend、`inode/directory` 等 MIME 关联与 Steam 开关）。

### 2. 最容易踩坑的 3 个红线
1. **不要把 `dwm` 加进 `environment.systemPackages`**：DWM 通过 `modules/desktop-dwm.nix` 源码 `.override` 注入，重复写入会覆盖定制的 `pkgs/dwm/config.h`。修改 `config.h` 后需执行 `rebuild` 重新编译生效。
2. **新增文件必须先 `git add`**：Nix Flake 只读取 Git 追踪的文件；新建 `.nix`、脚本或图片后未 `git add` 会直接报错找不到文件。
3. **不要同时启用 `services.xserver.synaptics.enable` 与 `services.libinput.enable`**：NixOS 对两者互斥断言。`hosts/sv8/sv8.nix` 已采用共存方案——启用 `services.libinput.enable = true` 接管外接鼠标与键盘，同时通过 `70-synaptics.conf` 与 `InputClass` (`MatchIsTouchpad "on"`) 仅让内置圆盘触摸板走 `xf86-input-synaptics`（配合非守护 `syndaemon` 防误触）。

---

## 目录结构

```text
~/nixos-config
├── flake.nix / flake.lock / .gitignore  # Flake 入口（sv8/template + nixfmt formatter）与锁文件
├── README.md                            # 总览、改配置速查表、常用运维命令与新机复现指南
├── CHECKLIST.md / NOTES.md              # 工程准则与验收门禁、硬件基线与切斯特顿栅栏 ADRs
├── docs/                                # 专项使用手册（见上方文档导航）
├── wallpapers/
│   └── Kurisu.png                       # 自包含桌面壁纸资源
├── data/
│   └── pomodoro.tsv                     # 番茄钟历史统计快照（新机由 link-dotfiles.sh 接轨，日常用 timer backup 合并）
├── dotfiles/                            # 用户级应用配置（构建期打包或幂等软链）
│   ├── alacritty/alacritty.toml         # Alacritty 终端配置（Catppuccin Mocha / 热加载）
│   ├── fastfetch/config.jsonc           # Fastfetch 系统信息看板
│   ├── mpv/{mpv.conf,input.conf}        # MPV 播放器画质、uosc 与圆盘滚轮配置
│   ├── nvim/{init.lua,lua/}             # 声明式 Neovim 模块化 Lua 配置（含按需延迟加载）
│   └── Code/settings.json               # VS Code 用户设置模板（保持本地可写）
├── scripts/
│   ├── link-dotfiles.sh                 # 幂等软链 dotfiles 并初始化番茄统计快照（支持 --dry-run）
│   ├── measure-power.sh                 # 电池放电功率标准化采样脚本
│   ├── power-profile.py                 # 自动/手动离电功耗分析器（RAPL 拆解、S3 分离、Top 应用归因与 Dunst 简报）
│   └── dwm/                             # DWM 独立脚本（Shell 构建期自动 shellcheck）
│       ├── get-volume-status.sh         # 音量/蓝牙与有线耳机状态检测（纯 Bash）
│       ├── volume-watch.sh              # PipeWire/pactl 事件驱动音量守护（零轮询刷新顶栏缓存）
│       ├── wifi-watch.sh                # NetworkManager 事件驱动网络/Wi-Fi 守护（零轮询刷新顶栏缓存）
│       ├── dwm-screenshot.sh            # maim + satty + xclip 截图标注流
│       ├── speedrun-timer.sh            # 竞速跑表、25-5 番茄钟循环与持久化主逻辑
│       ├── speedrun-timer-menu.sh       # 计时器/番茄钟/热力图 dmenu 快捷菜单
│       └── pomodoro-heatmap.py          # GTK3/Cairo 半年（6 个月）英文番茄钟热力图悬浮窗
├── hosts/
│   ├── sv8/
│   │   ├── default.nix                  # SV8 主机入口（hostName、stateVersion、my.* 功能开关与电池节点）
│   │   ├── sv8.nix                      # CF-SV8 唯一纯硬件特有配置
│   │   └── hardware-configuration.nix
│   └── template/
│       ├── default.nix                  # 新电脑接入模板（纯通用模块，零本机污染求值门禁）
│       └── hardware-configuration.nix
├── modules/
│   ├── default.nix                      # 通用模块统一入口
│   ├── options.nix                      # 跨模块共享契约（my.user / my.uid / my.hardware.batteryName / my.gaming.enable）
│   ├── base.nix                         # OS 核心：Nix GC/优化/min-free、切换 Diff、引导、ZRAM 100%+sysctl、用户与救援 CLI
│   ├── dev.nix                          # 开发工具链：nix-ld、git、direnv、C/C++、Rust(含 clippy)、Python、Go、Java 25、JS/TS
│   ├── terminal.nix                     # Alacritty、Bash 手感增强、Starship、fzf、zoxide、现代 CLI 与回收站定时清理
│   ├── neovim.nix                       # 声明式 Neovim IDE（全预编译 Treesitter、Obsidian Markdown 预览、全栈 LSP、LazyGit）
│   ├── peripherals.nix                  # 个人随身外设适配（2.4G 鼠标接收器防休眠与 X11 副接口过滤）
│   ├── power.nix                        # UPower、logind、精简 TLP、自动背光与 udev 触发的离电自动功耗统计 (`power-report`)
│   ├── desktop-dwm.nix                  # X11 + DWM、图形/autorandr/键盘连发、slstatus、picom、SUID slock、Catppuccin dunst
│   ├── fonts.nix                        # Noto Sans/Serif 拉丁优先 + CJK 回退与 Fcitx5 中文输入法（zhwiki + Catppuccin Mocha）
│   ├── services.nix                     # 系统常驻服务：NetworkManager、蓝牙、PipeWire、xdg.portal、udisks2、OpenSSH
│   ├── apps.nix                         # 桌面应用套件、XDG MIME（含 inode/directory）、BROWSER/TERMINAL 与 Steam 开关
│   ├── appearance.nix                   # Adwaita 24px 光标、GTK 3/4 暗色统一（dconf + settings.ini）与 Qt 暗色主题
│   └── virtualisation.nix               # KVM、Libvirt（纯 Socket 按需激活 + 屏蔽 libvirt-guests）与 Virt-Manager
└── pkgs/
    ├── dwm/config.h                     # DWM 按键绑定、规则与 60Hz 刷新配置
    ├── dmenu/config.h                   # dmenu 配色与字体（单一事实来源）
    └── slstatus/config.h.in             # 状态栏模板（@batteryName@ / @uid@ 动态注入）
```

---

## 改配置速查表

| 想修改的内容 | 文件路径 | 位置 / 关键参数 |
| :--- | :--- | :--- |
| **共享用户、UID 与功能契约** | [modules/options.nix](modules/options.nix) | `my.user`、`my.uid`、`my.hardware.batteryName`、`my.gaming.enable` |
| **引导菜单、ZRAM、Nix GC/去重与 Diff** | [modules/base.nix](modules/base.nix) | `configurationLimit = 3`、`zramSwap.memoryPercent = 100`、`vm.*`、`min-free`/`max-free`、`nix.gc`、`nix.optimise` |
| **全栈开发工具链** | [modules/dev.nix](modules/dev.nix) | `nix-ld`、`git`、`direnv`、`programs.java` (`jdk25`)、C/Rust(`clippy`)/Python(`uv`/`ruff`)/Go/JS |
| **终端体验、Alacritty 与回收站清理** | [modules/terminal.nix](modules/terminal.nix) | `alacritty`、Bash、Starship、`fzf`、`zoxide`、`trash-cli` (`tp/tl/tu/te`)、14 天定时清垃圾 |
| **Neovim 专业 IDE、LSP 与键位** | [modules/neovim.nix](modules/neovim.nix) | 插件/LSP 声明见模块，Lua 源码见 [dotfiles/nvim/](dotfiles/nvim/)，教程见 [docs/NEOVIM.md](docs/NEOVIM.md) |
| **Alacritty / Fastfetch / MPV 点文件** | [scripts/link-dotfiles.sh](scripts/link-dotfiles.sh) | 幂等软链 `dotfiles/{alacritty,fastfetch,mpv}`（支持 `--dry-run`），不覆盖已有 `Code/settings.json` |
| **通用电源、TLP、自动背光与离电统计** | [modules/power.nix](modules/power.nix) | `CPU_BOOST_ON_AC = 1` / `CPU_BOOST_ON_BAT = 0`、`ac-backlight`、`power-profile.service`、`power-report` |
| **主机电池节点与 Steam 开关** | [hosts/sv8/default.nix](hosts/sv8/default.nix) | `my.hardware.batteryName = "BAT1"`、`my.gaming.enable = true`（`template` 默认关闭） |
| **EC 静音温控、thermald、SSD `noatime`** | [hosts/sv8/sv8.nix](hosts/sv8/sv8.nix) | `panasonicFanQuietScript`、`services.thermald`、`RUNTIME_PM_DENYLIST = [ "00:1f.6" ]`、`noatime` |
| **圆盘触摸板 / 144 DPI / S3 / 内置光驱** | [hosts/sv8/sv8.nix](hosts/sv8/sv8.nix) | `CircScrollDelta = "0.4"`、`dpi = 144`、`mem_sleep_default=deep`、`cdrom` 组与刻录工具 |
| **2.4G 无线鼠标防休眠与副接口过滤** | [modules/peripherals.nix](modules/peripherals.nix) | `USB_DENYLIST = [ "3151:3020" ]`、YICHIP X11 过滤 |
| **系统网络、蓝牙、PipeWire 与 SSH** | [modules/services.nix](modules/services.nix) | NetworkManager、Bluetooth、PipeWire、`xdg.portal`、`services.openssh`（仅公钥认证） |
| **日常图形应用、MIME 关联与 Steam** | [modules/apps.nix](modules/apps.nix) | Chrome、VS Code、MPV、PCManFM、AyuGram、Anki、qBittorrent、LocalSend、`inode/directory`、`programs.steam` |
| **KVM 虚拟机（按需 Socket 激活）** | [modules/virtualisation.nix](modules/virtualisation.nix) | `onBoot = "ignore"`、`libvirtd.socket`、屏蔽 `libvirt-guests`、`qemu_kvm` / `swtpm` |
| **DWM 桌面、dunst、X11 与脚本** | [modules/desktop-dwm.nix](modules/desktop-dwm.nix) | [pkgs/dwm/config.h](pkgs/dwm/config.h)、[scripts/dwm/](scripts/dwm/)、Catppuccin `dunst`、键盘连发、`Kurisu.png` |
| **dmenu 与 slstatus 定制** | [pkgs/dmenu/config.h](pkgs/dmenu/config.h) | 状态栏模板见 [pkgs/slstatus/config.h.in](pkgs/slstatus/config.h.in) |
| **光标、GTK 3/4 与 Qt 暗色统一** | [modules/appearance.nix](modules/appearance.nix) | `Adwaita` 24px、`dconf` + GTK `Adwaita` 暗色、`qt` (`gnome` + `adwaita-dark`) |
| **字体、CJK 回退与 Fcitx5 中文输入法** | [modules/fonts.nix](modules/fonts.nix) | `Noto Sans/Serif` → `Noto CJK SC`、`fcitx5-chinese-addons`、`zhwiki`、`catppuccin-fcitx5`、`Ctrl+Space` |

---

## 常用运维命令

> 终端已内置快捷别名 `rebuild`（等价于 `sudo nixos-rebuild switch --flake ~/nixos-config#$(hostname)`），每次切换时会自动打印包版本变更 Diff。

| 运维场景 | 执行指令 |
| :--- | :--- |
| **正式应用当前配置并写入启动项** | `rebuild` 或 `sudo nixos-rebuild switch --flake ~/nixos-config#sv8` |
| **临时测试（不改启动项，重启自动还原）** | `sudo nixos-rebuild test --flake ~/nixos-config#sv8` |
| **静态求值与格式检查（不构建）** | `nix flake check ~/nixos-config --no-build && nix fmt -- --check .` |
| **全量更新依赖并应用** | `cd ~/nixos-config && nix flake update && rebuild` |
| **同步用户级 Dotfiles 软链** | `./scripts/link-dotfiles.sh`（先预览加 `--dry-run`） |
| **秒级回滚至上一代** | `sudo nixos-rebuild switch --rollback`（或在开机 1 秒菜单按方向键选旧代） |
| **查看系统历史代数** | `nixos-rebuild list-generations` |
| **立即手动回收磁盘空间** | `sudo nix-collect-garbage --delete-older-than 7d && sudo nix-store --optimise` |

> **Git 提交规范**：仓库本机配置有 `.git/hooks/prepare-commit-msg`（提交时自动追加当前激活代数 `(Gen N)`）。新克隆仓库不会自动复制 `.git/hooks/`，如需启用可按需手动安装。

---

## 新机安装与跨机复现

### 场景 A：重装本机或同款 CF-SV8
```bash
git clone git@github.com:F10w-0x00/nixos-sv8.git ~/nixos-config
cd ~/nixos-config
nixos-generate-config --show-hardware-config > hosts/sv8/hardware-configuration.nix
sudo nixos-rebuild switch --flake .#sv8
./scripts/link-dotfiles.sh
sudo passwd flynn
```
*(如需远程 SSH，请将允许登录的公钥手动写入 `~/.ssh/authorized_keys`，权限 `700`/`600`。)*

### 场景 B：接入任意新电脑（5 步复用通用模块）
1. `cp -r hosts/template hosts/<新主机名>`
2. `nixos-generate-config --show-hardware-config > hosts/<新主机名>/hardware-configuration.nix`
3. 在 `hosts/<新主机名>/default.nix` 中修改 `networking.hostName = "<新主机名>";` 并按需设置 `my.hardware.batteryName` / `my.gaming.enable`
4. 在 `flake.nix` 的 `outputs.nixosConfigurations` 中注册该主机入口（`git add` 后构建）
5. 首次登录后执行 `./scripts/link-dotfiles.sh` 同步用户级配置文件；若有该机型专属硬件项，新建 `hosts/<新主机名>/<新主机名>.nix` 并在 `default.nix` 引入

---

## 硬件特性摘要 (CF-SV8)

* **CPU / 温控**：Intel Core i7-8665U (4C/8T)，结合松下 EC88 静音曲线（`0x79 -> 0x02` / `0x77 -> 0x00`）、`thermald` 与 TLP（AC 放行睿频 / 离电禁睿频）实现日常 ~10W 冷凉静音，离电空闲低至 **~5.15W**。
* **内存 / 存储**：16GB LPDDR3 + 100% ZRAM (`zstd` + `vm.page-cluster=0` / `swappiness=150`)；256GB Samsung SATA SSD，挂载 `noatime` 并由原生每周 `fstrim` 维护。
* **显示 / 触摸板**：12.1 寸 `1920x1200` (16:10, 60Hz, 144 DPI)；松下经典圆形触摸板与外接鼠标采用 `libinput` + `synaptics` 共存方案（`CircScrollDelta = "0.4"` + 非守护 `syndaemon`）。
* **无线与休眠**：Intel AC 9560 (Wi-Fi `wlo1` + 蓝牙 5.0)；开机自动关闭未用内置 4G WWAN；原生支持 S3 `deep` 深度睡眠与 65W Type-C PD。
