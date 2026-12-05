# Panasonic Let's Note CF-SV8 NixOS 配置仓库

本仓库以 Nix Flake 声明式管理 **Panasonic Let's Note CF-SV8** (`CFSV8-2` / `CF-SV8SFKVS`) 的 NixOS 系统配置、X11 + DWM 极简平铺桌面与现代化终端工作流，同时提供与硬件解耦的 `hosts/template` 新机模板。

---

## 文档导航

| 文档 | 内容速览 |
| :--- | :--- |
| **[docs/APP.md](docs/APP.md)** | 系统全量软件清单、职责定位、启动方式与模块映射 |
| **[docs/NEOVIM.md](docs/NEOVIM.md)** | 声明式 Neovim 专业 IDE 新手全指南（4 大模式、文本对象、LSP/补全/Git 快捷键与 7 天上手路线） |
| **[docs/SHORTCUTS.md](docs/SHORTCUTS.md)** | DWM 快捷键、Fn 热键、松下圆盘手势、终端效率技巧、MPV 与蓝牙/Wi-Fi 手册 |
| **[docs/PYTHON.md](docs/PYTHON.md)** | Python 三层开发工作流（`uv` + `ruff` + `direnv` + VS Code） |
| **[docs/VIRTUALIZATION.md](docs/VIRTUALIZATION.md)** | KVM + Libvirt + Virt-Manager 与 Windows 虚拟机完整指南 |
| **[docs/DVD-BURNING.md](docs/DVD-BURNING.md)** | 内置光驱 DVD+R 免提权刻录、防休眠与校验指南 |
| **[docs/DOCKER.md](docs/DOCKER.md)** | Docker 容器引擎按需启用与常用命令速查 |
| **[NOTES.md](NOTES.md)** / **[CHECKLIST.md](CHECKLIST.md)** | 硬件实测数据、架构决策记录与各阶段演进清单 |

---

## 5 分钟阅读导览

### 1. 核心入口文件
1. **[hosts/sv8/sv8.nix](hosts/sv8/sv8.nix)** — **唯一的 CF-SV8 本机特有配置**：松下 EC 原厂静音温控 (`acpi_call`)、Intel `thermald`、144 DPI、Intel UHD 620 VA-API、圆盘触摸板 (`synaptics`)、S3 深度睡眠、内置光驱、WWAN 关停、`BAT1` / `wlo1` 状态栏节点与可选模块开关。
2. **[modules/desktop-dwm.nix](modules/desktop-dwm.nix) + [pkgs/dwm/config.h](pkgs/dwm/config.h)** — DWM 平铺桌面、60Hz 刷新对齐、Suckless 工具链编译注入、`picom` 极简 VSync 与 `scripts/dwm/*` 辅助脚本。
3. **[modules/power.nix](modules/power.nix)** — 通用电源管理：TLP 能效调度（含离电禁睿频、SATA ALPM、Runtime PM）、`logind` 盒盖挂起与 `UPower`。
4. **[modules/terminal.nix](modules/terminal.nix) + [modules/base.nix](modules/base.nix)** — 现代化终端（Bash 手感增强、Starship、`fzf`、`zoxide`、`rg`/`fd`/`bat`/`eza`）与基础系统、引导优化、定时 Store 去重、原生切换 Diff 和开发工具链。
5. **[modules/services.nix](modules/services.nix)** — NetworkManager、蓝牙、PipeWire、MPV（`uosc` + `thumbfast`）、日常桌面套件、Steam（可选开关）与仅公钥认证的 OpenSSH。

### 2. 最容易踩坑的 3 个红线
1. **不要把 `dwm` 加进 `environment.systemPackages`**：DWM 通过 `modules/desktop-dwm.nix` 源码 `.override` 注入，重复写入会覆盖定制的 `pkgs/dwm/config.h`。修改 `config.h` 后需执行 `rebuild` 重新编译生效。
2. **新增文件必须先 `git add`**：Nix Flake 只读取 Git 追踪的文件；新建 `.nix`、脚本或图片后未 `git add` 会直接报错找不到文件。
3. **不要同时启用 `services.xserver.synaptics.enable` 与 `services.libinput.enable`**：NixOS 对两者互斥断言。`hosts/sv8/sv8.nix` 已采用共存方案——启用 `services.libinput.enable = true` 接管外接鼠标与键盘，同时通过 `70-synaptics.conf` 与 `InputClass` (`MatchIsTouchpad "on"`) 仅让内置圆盘触摸板走 `xf86-input-synaptics`（配合 `syndaemon` 防误触）。

---

## 目录结构

```text
~/nixos-config
├── flake.nix / flake.lock            # Flake 入口（导出 sv8 与 template 主机）与依赖锁文件
├── README.md                         # 总览、改配置速查表、常用运维命令与新机复现指南
├── CHECKLIST.md / NOTES.md           # 阶段验证清单与硬件实测/决策归档
├── docs/                             # 专项使用手册（见上方文档导航）
├── wallpapers/                       # 自包含桌面壁纸资源
├── dotfiles/                         # 用户级应用配置（软链或构建期注入）
│   ├── alacritty/alacritty.toml      # Alacritty 终端配置（Catppuccin Mocha / 热加载）
│   ├── fastfetch/config.jsonc        # Fastfetch 系统信息看板
│   ├── mpv/{mpv.conf,input.conf}     # MPV 播放器画质、uosc 与圆盘滚轮配置
│   ├── nvim/{init.lua,lua/}          # 声明式 Neovim 模块化 Lua 配置（由 modules/neovim.nix 打包）
│   └── Code/settings.json            # VS Code 用户设置
├── scripts/
│   ├── measure-power.sh              # 电池放电功率标准化采样脚本
│   ├── power-profile.py              # 轻量级离电功耗与耗电进程分析器（零子进程开销）
│   └── dwm/                          # DWM 独立 Shell 脚本（构建期自动 shellcheck）
│       ├── get-volume-status.sh      # 音量/蓝牙与有线耳机状态检测（纯 Bash）
│       ├── volume-watch.sh           # PipeWire 事件驱动音量守护（零轮询刷新顶栏缓存）
│       ├── wifi-watch.sh             # NetworkManager 事件驱动网络/Wi-Fi 守护（零轮询刷新顶栏缓存）
│       ├── dwm-screenshot.sh         # maim + satty + xclip 截图标注流
│       ├── speedrun-timer.sh         # 竞速跑表与倒计时主逻辑
│       └── speedrun-timer-menu.sh    # 计时器 dmenu 快捷菜单
├── hosts/
│   ├── sv8/
│   │   ├── default.nix               # SV8 主机入口（imports、hostName、stateVersion）
│   │   ├── sv8.nix                   # CF-SV8 唯一本机特有配置
│   │   └── hardware-configuration.nix
│   └── template/
│       ├── default.nix               # 新电脑接入模板（纯通用模块，零本机污染）
│       └── hardware-configuration.nix
├── modules/
│   ├── default.nix                   # 通用模块统一入口
│   ├── base.nix                      # Nix 定时优化/GC、切换 Diff、引导超时、ZRAM、用户与基础开发包
│   ├── terminal.nix                  # Bash 补全与历史、Starship、fzf、zoxide 与 Rust CLI 套件
│   ├── neovim.nix                    # 声明式 Neovim IDE（38 门 Treesitter、Obsidian Markdown 预览、19 个全栈 LSP、LazyGit）
│   ├── graphics.nix                  # 通用图形栈与 autorandr 外接显示器管理
│   ├── input.nix                     # 美式 US 键盘与控制台键位
│   ├── peripherals.nix               # 个人随身外设适配（2.4G 鼠标接收器防休眠与输入过滤）
│   ├── power.nix                     # UPower、logind 电源事件与通用 TLP 节能策略
│   ├── desktop-dwm.nix               # X11 + DWM、slstatus、picom、slock 与桌面脚本集成
│   ├── fonts-ime.nix                 # Noto CJK 与 JetBrainsMono Nerd Font 字体配置
│   ├── services.nix                  # 网络、蓝牙、PipeWire、MPV、日常套件、Steam 开关与 OpenSSH
│   ├── appearance.nix                # Adwaita 24px 低延迟光标与 GTK3/4 暗色统一
│   └── virtualisation.nix            # KVM、Libvirt（按需 Socket 激活）与 Virt-Manager
└── pkgs/
    ├── dwm/config.h                  # DWM 按键绑定、规则与 60Hz 刷新配置
    ├── dmenu/config.h                # dmenu 配色与字体（单一事实来源）
    └── slstatus/config.h.in          # 状态栏模板（@batteryName@ / @wifiInterface@ 动态注入）
```

---

## 改配置速查表

| 想修改的内容 | 文件路径 | 位置 / 关键参数 |
| :--- | :--- | :--- |
| **引导菜单超时与保留代数** | [modules/base.nix](modules/base.nix) | `bootLimit = 3`、`boot.loader.timeout = 1` |
| **Nix 自动清理、去重与切换 Diff** | [modules/base.nix](modules/base.nix) | `nix.gc`、`nix.optimise`、`system.activationScripts.diff` |
| **用户组与基础开发工具链** | [modules/base.nix](modules/base.nix) | `users.users.flynn`、`environment.systemPackages` |
| **终端体验与回收站自动清理** | [modules/terminal.nix](modules/terminal.nix) | Bash、Starship、`fzf`、`zoxide`、`trash-cli` (`tp/tl/tu/te`)、14 天定时清垃圾 |
| **Neovim 专业 IDE、LSP 与键位** | [modules/neovim.nix](modules/neovim.nix) | 插件/LSP 声明见模块，Lua 源码见 [dotfiles/nvim/](dotfiles/nvim/)，教程见 [docs/NEOVIM.md](docs/NEOVIM.md) |
| **Alacritty 字体、字号与剪贴板** | [dotfiles/alacritty/alacritty.toml](dotfiles/alacritty/alacritty.toml) | 软链至 `~/.config/alacritty.toml`（热加载） |
| **通用电源、TLP 与插拔电自动背光** | [modules/power.nix](modules/power.nix) | `CPU_BOOST_ON_BAT = 0`、`SATA_LINKPWR_ON_BAT`、拔电 65% / 插电 100% udev |
| **EC 静音温控、thermald 与 WWAN 关停** | [hosts/sv8/sv8.nix](hosts/sv8/sv8.nix) | `panasonicFanQuietScript`、`services.thermald`、`DEVICES_TO_DISABLE_ON_STARTUP` `[SV8]` |
| **圆盘触摸板灵敏度 / DPI / S3 睡眠** | [hosts/sv8/sv8.nix](hosts/sv8/sv8.nix) | `CircScrollDelta = "0.4"`、`dpi = 144`、`mem_sleep_default=deep` `[SV8]` |
| **状态栏电池与无线网卡节点** | [hosts/sv8/sv8.nix](hosts/sv8/sv8.nix) | `my.batteryName = "BAT1"`、`my.wifiInterface = "wlo1"` `[SV8]` |
| **可选功能开关（Steam 等）** | [hosts/sv8/sv8.nix](hosts/sv8/sv8.nix) | `my.gaming.enable = true`（`template` 默认关闭） |
| **内置光驱与 DVD 刻录工具** | [hosts/sv8/sv8.nix](hosts/sv8/sv8.nix) | `cdrom` 组、`dvdplusrwtools` / `cdrkit` / `xorriso` `[SV8]` |
| **2.4G 无线鼠标防休眠与防冲突** | [modules/peripherals.nix](modules/peripherals.nix) | `USB_DENYLIST = "3151:3020"`、YICHIP X11 过滤 |
| **SSH 远程服务与公钥授权** | [modules/services.nix](modules/services.nix) | `services.openssh`（仅公钥认证）；公钥存于本机 `~/.ssh/authorized_keys`（不入库） |
| **日常图形应用与 MPV 插件** | [modules/services.nix](modules/services.nix) | `mpv.override`（`uosc` + `thumbfast`）、PCManFM、AyuGram 等 |
| **MPV 画质、字幕与快捷键** | [dotfiles/mpv/mpv.conf](dotfiles/mpv/mpv.conf) | 软链至 `~/.config/mpv/`（含 `input.conf`） |
| **KVM 虚拟机（按需 Socket 激活）** | [modules/virtualisation.nix](modules/virtualisation.nix) | `onBoot = "ignore"`、`libvirtd.socket`、`qemu_kvm` / `swtpm` |
| **DWM 快捷键、规则与脚本** | [pkgs/dwm/config.h](pkgs/dwm/config.h) | 配套脚本位于 [scripts/dwm/](scripts/dwm/) |
| **dmenu 与 slstatus 定制** | [pkgs/dmenu/config.h](pkgs/dmenu/config.h) | 状态栏模板见 [pkgs/slstatus/config.h.in](pkgs/slstatus/config.h.in) |
| **光标主题与 GTK 暗色统一** | [modules/appearance.nix](modules/appearance.nix) | `Adwaita` 24px、`Adwaita-dark` |
| **字体与 CJK 回退优先级** | [modules/fonts-ime.nix](modules/fonts-ime.nix) | `JetBrainsMono Nerd Font`、`Noto CJK` |

---

## 常用运维命令

> 终端已内置快捷别名 `rebuild`（等价于 `sudo nixos-rebuild switch --flake ~/nixos-config#$(hostname)`），每次切换时会自动打印包版本变更 Diff。

| 运维场景 | 执行指令 |
| :--- | :--- |
| **正式应用当前配置并写入启动项** | `rebuild` 或 `sudo nixos-rebuild switch --flake ~/nixos-config#sv8` |
| **临时测试（不改启动项，重启自动还原）** | `sudo nixos-rebuild test --flake ~/nixos-config#sv8` |
| **静态求值检查（不构建）** | `nix flake check ~/nixos-config --no-build` |
| **全量更新依赖并应用** | `cd ~/nixos-config && nix flake update && rebuild` |
| **秒级回滚至上一代** | `sudo nixos-rebuild switch --rollback`（或在开机 1 秒菜单按方向键选旧代） |
| **查看系统历史代数** | `nixos-rebuild list-generations` |
| **立即手动回收磁盘空间** | `sudo nix-collect-garbage --delete-older-than 7d && sudo nix-store --optimise` |

> **Git 提交规范**：仓库已配置 `.git/hooks/prepare-commit-msg`，提交时会自动把当前激活的系统代数追加到首行末尾，例如 `feat(terminal): add starship and fzf (Gen 120)`。

---

## 新机安装与跨机复现

### 场景 A：重装本机或同款 CF-SV8
```bash
git clone git@github.com:F10w-0x00/nixos-sv8.git ~/nixos-config
cd ~/nixos-config
nixos-generate-config --show-hardware-config > hosts/sv8/hardware-configuration.nix
sudo nixos-rebuild switch --flake .#sv8
sudo passwd flynn
```
*(如需远程 SSH，请将允许登录的公钥手动写入 `~/.ssh/authorized_keys`，权限 `700`/`600`。)*

### 场景 B：接入任意新电脑（5 步复用通用模块）
1. `cp -r hosts/template hosts/<新主机名>`
2. `nixos-generate-config --show-hardware-config > hosts/<新主机名>/hardware-configuration.nix`
3. 在 `hosts/<新主机名>/default.nix` 中修改 `networking.hostName = "<新主机名>";`
4. 在 `flake.nix` 的 `outputs.nixosConfigurations` 中注册该主机入口
5. 若有该机型专属硬件项，新建 `hosts/<新主机名>/<新主机名>.nix` 并在 `default.nix` 引入（`git add` 后再构建）

---

## 硬件特性摘要 (CF-SV8)

* **CPU / 温控**：Intel Core i7-8665U (4C/8T)，结合松下 EC 静音曲线（`0x79 -> 0x02` / `0x77 -> 0x00`）与 `thermald` 实现日常 ~10W 冷凉静音，离电空闲低至 **~5.15W**。
* **内存 / 存储**：16GB LPDDR3 + 50% ZRAM (`zstd`)；256GB SATA SSD，开启每周 `fstrim` 与离电 SATA ALPM (`med_power_with_dipm`)。
* **显示 / 触摸板**：12.1 寸 `1920x1200` (16:10, 60Hz, 144 DPI)；松下经典圆形触摸板由 `synaptics` 驱动支持边缘旋转滚动（`CircScrollDelta = "0.4"`）。
* **无线与休眠**：Intel AC 9560 (Wi-Fi `wlo1` + 蓝牙 5.0)；开机自动关闭不用的内置 4G WWAN；原生支持 S3 `deep` 深度睡眠。
