# Panasonic Let's Note CF-SV8 硬件基线与架构决策录 (NOTES)

本文件维护 **CF-SV8 实测硬件与能效基线**及**切斯特顿栅栏架构决策录（ADRs）**；工程准则与验收门禁见 [CHECKLIST.md](CHECKLIST.md)，日常命令与手册导航见 [README.md](README.md)。历史阶段流水账归档于 Git 历史，本文仅记录当前持续生效的事实与高风险约束。

## 目录与 ADR 速查

| 编号 | 主题 | 涉及位置 | 状态 |
| :--- | :--- | :--- | :--- |
| **基线** | [一、 CF-SV8 实测硬件与能效基线](#一-cf-sv8-实测硬件与能效基线) | `hosts/sv8/` | 实测存档 |
| **ADR-01** | [EC88 原厂静音风扇曲线与 S3 唤醒重发](#adr-01松下-ec-原厂静音风扇曲线-acpi_call--s3-唤醒重发) | [hosts/sv8/sv8.nix](hosts/sv8/sv8.nix) | `MUST-KEEP` |
| **ADR-02** | [`thermald` 标准 XML 规避与 `SIGKILL`](#adr-02thermald-绑定标准-xml-与-killsignal--sigkill) | [hosts/sv8/sv8.nix](hosts/sv8/sv8.nix) | `MUST-KEEP`（高危） |
| **ADR-03** | [`libinput` + `synaptics` 共存与 `syndaemon`](#adr-03libinput--synaptics-共存架构与非守护-syndaemon) | [hosts/sv8/sv8.nix](hosts/sv8/sv8.nix) | `MUST-KEEP` |
| **ADR-04** | [`i915.enable_psr=0`、S3 `deep` 与 Watchdog 钝化](#adr-04intel-uhd-620-i915enable_psr0s3-deep-与-watchdog-全链路钝化) | [hosts/sv8/sv8.nix](hosts/sv8/sv8.nix) | `MUST-KEEP` |
| **ADR-05** | [TLP 关停 WWAN、`00:1f.6` 与 `00:15.0` 澄清](#adr-05tlp-关停-wwan保护-001f6-e1000e-与-00150-空操作澄清) | [hosts/sv8/sv8.nix](hosts/sv8/sv8.nix) | `wwan`/`00:1f.6` 保留 |
| **ADR-06** | [YICHIP 2.4G 鼠标副接口 Xorg 过滤](#adr-06yichip-24g-鼠标-31513020-consumer-control-xorg-过滤) | [modules/peripherals.nix](modules/peripherals.nix) | `MUST-KEEP` |
| **ADR-07** | [`emSign Root CA - G1` 黑名单与通用固件开关](#adr-07emsign-root-ca---g1-pki-黑名单与-enableredistributablefirmware) | [modules/base.nix](modules/base.nix) | `MUST-KEEP` |
| **ADR-08** | [ONLYOFFICE FHS `extraFontPackages` 覆写](#adr-08onlyoffice-fhs-沙盒-extrafontpackages-覆写) | [modules/apps.nix](modules/apps.nix) | `MUST-KEEP`（高危） |
| **ADR-09** | [已注释 `clash-verge` 四重死锁档案](#adr-09已注释的-programsclash-verge-四重死锁排查档案) | [modules/services.nix](modules/services.nix) | `MUST-KEEP UNTOUCHED` |
| **ADR-10** | [DWM `startx` 导出、`slstatus` 缓存、`xkb.options` 与 `picom`](#adr-10dwm-startx-d-bus-导出slstatus-零-fork-缓存xkboptions-与纯-vsync-picom) | [modules/desktop-dwm.nix](modules/desktop-dwm.nix) | `MUST-KEEP` |
| **ADR-11** | [纯 Nix Neovim（无 Mason、保 `vim`）与 Markdown 滚动](#adr-11纯-nix-声明式-neovim无-mason保留-vim与-markdown-滚动优化) | [modules/neovim.nix](modules/neovim.nix) | `MUST-KEEP` |
| **ADR-12** | [`libvirtd` Socket 按需激活与 `virtio-win` 按需拉取](#adr-12libvirtd-纯-socket-按需激活与-virtio-winiso-按需拉取) | [modules/virtualisation.nix](modules/virtualisation.nix) | `MUST-KEEP` |
| **ADR-13** | [暂缓 Home-Manager 与混合 `dotfiles/` 策略](#adr-13暂缓-home-manager-与混合-dotfiles-策略) | `dotfiles/` | `MUST-KEEP` |

---

## 一、 CF-SV8 实测硬件与能效基线

### 1. 硬件规格与驱动基线

| 硬件子系统 | 型号 / PCI·USB ID / 设备节点 | 驱动与当前固化策略 |
| :--- | :--- | :--- |
| **整机与固件** | Panasonic `CFSV8-2`（SKU `CF-SV8SFKVS`，序列号 `[Sanitized]`）· UEFI 2.70 (AMI) `V2.00L12` | `systemd-boot` 引导；Secure Boot 关闭；支持 TPM2 |
| **处理器** | Intel Core i7-8665U（Whiskey Lake-U, 4C/8T, 1.90–4.80 GHz, 微码 `0x100`, HWP） | `thermald`（标准 XML 轮询）+ EC88 原厂静音曲线；不启用 `throttled` |
| **显卡与屏幕** | Intel UHD Graphics 620（`8086:3ea0`, DMC v1.4）· 12.1" `1920×1200`（16:10, 60Hz, ~187 PPI） | `i915` + `modesetting` + `intel-media-driver`（VA-API）；全局 **144 DPI（1.5x）**；HDMI + `autorandr` |
| **内存与交换** | 16 GB 板载 LPDDR3（可用 15 GiB），无磁盘 Swap | 启用 `zramSwap`（100% `zstd` 压缩 + `vm.page-cluster=0` / `swappiness=150`），零 SSD 交换磨损 |
| **存储与光驱** | 256 GB SATA SSD（`Samsung MZNTY256HDHP`, `/dev/sda`, AHCI `8086:9dd3`, `mq-deadline`）· 光驱 `HL-DT-ST DVDRAM GUD0N` (`/dev/sr0`, Rev `PB01`) | `/boot` FAT32 (1022 MiB) + `/` ext4 (233 GiB, `noatime`)；原生每周 `fstrim`（禁同步 `discard`）；光驱手推复位、`cdrom` 组免 `sudo` 刻录（见 [docs/DVD-BURNING.md](docs/DVD-BURNING.md)） |
| **输入设备** | 标准 US 键盘 · 圆形触摸板 `Synaptics TM3136-020`（I2C `06cb:cc40`, 44mm, `0..880`）· 随身 YICHIP 2.4G 鼠标（`3151:3020`） | 触摸板**不上报手指宽度**（`invalid finger width range`），采用 `libinput` + `synaptics` 共存与 `syndaemon`（ADR-03）；2.4G 鼠标过滤见 ADR-06 |
| **网络与无线** | Wi-Fi `Intel AC 9560`（`8086:9df0`, `iwlwifi`, `wlo1`）· 蓝牙 5.0（`8087:0aaa`, `btusb`）· 有线 `I219-LM`（`e1000e`, `00:1f.6`）· 4G WWAN `EM7430/MC7455`（`1199:9071`） | 开机由 TLP 关闭未用 WWAN；机身侧面无线滑块（DSDT `\_SB.WLSW`/`MAT0028`）Linux 无驱动，不侵入写 EC，由 NetworkManager/rfkill 软件管理 |
| **电源与睡眠** | 电源节点 `AC`、`BAT1`、`ucsi-source-psy-USBC000:001`（65W Type-C PD）· 雷电 3 `JHL6340` | 固件支持 `[s2idle] deep`，强制 **S3 `deep`** 睡眠，不启用休眠（Hibernate）；`LID0`/`PWRF`/`XHC` 唤醒原生可用 |
| **其他外设** | SD 读卡器 `O2 Micro OZ777`（`sdhci-pci`）· 摄像头 `Bison 5986:1156`（RGB `/dev/video0` + IR `/dev/video2`）· `acpi-als` 环境光 | 无指纹模块；PipeWire + WirePlumber 驱动 `snd_hda_intel` 内置扬声器/麦与蓝牙音频 |

### 2. 实测能效与热控基线

- **静音温控墙（方案 A）**：固件 DPTF 外壳传感器 `thermal_zone5 / SEN2`（跳变点 `56.05 °C`）与 EC 协同将持续满载功耗稳定在 **~10W**（全核 ~1.6–1.7 GHz，核心温度 **48–50 °C**），机身冷凉静音。
- **离电续航基线**：Intel RAPL 实测空闲 CPU 封装约 **3.02W**（Package C10 深度驻留正常），配合 TLP 与 EC 静音曲线，**整机离电空闲基线低至 ~5.15W**。
- **引导基线**：Linux 6.18 + systemd initrd 下内核约 `1.0s`、initrd 约 `2.5s`、userspace 约 `5.6s`，系统与用户级 failed units 均为 0。

### 3. 硬件与能效只读复检命令

内核或 nixpkgs 大版本升级后，可用以下只读命令快速核验核心硬件前提是否变化：

```bash
# 睡眠模式、系统健康与启动耗时
cat /sys/power/mem_sleep
systemctl --failed && systemctl --user --failed
systemd-analyze

# CPU / 电源 / 运行时 PM 与 ZRAM 状态
cat /sys/devices/system/cpu/intel_pstate/no_turbo
cat /sys/bus/pci/devices/0000:00:1f.6/power/control
zramctl && swapon --show

# 触控板驱动状态、温控服务与证书黑名单验证（应显示 Rejected）
xinput list | grep -i synaptics
systemctl is-active thermald panasonic-fan-quiet
grep -A 5 'emSign Root CA - G1' /etc/ssl/certs/ca-bundle.crt
```

---

## 二、 切斯特顿栅栏架构决策录 (ADRs)

以下决策均经 Git 历史、CF-SV8 实机（Linux 6.18）与锁定 nixpkgs 源码交叉验证。**修改或删除任一条目前，必须先核实其硬件或上游触发前提已消失。**

### ADR-01：松下 EC 原厂静音风扇曲线 (`acpi_call`) + S3 唤醒重发
- **状态**：`MUST-KEEP` · [hosts/sv8/sv8.nix](hosts/sv8/sv8.nix) · commits `4583be7`, `183a687`, `0e74d32`
- **触发前提**：Linux 6.18 内核 `panasonic_laptop`（`MAT0019:00`）仅暴露亮度、`cdpower`、`eco_mode`、`mute`、`sticky_key`，无 `platform_profile` 或风扇温控接口。
- **固化策略**：开机通过 `acpi_call` 向 `\_SB.PCI0.LPCB.EC0.EC88` 写入 `0x79 -> 0x02`（Eco/Silent 静音曲线）与 `0x77 -> 0x00`（放行低温 0 RPM 停转）；因 S3 唤醒会重置 EC 曲线，必须保留 `powerManagement.resumeCommands` 唤醒重发。

### ADR-02：`thermald` 绑定标准 XML 与 `KillSignal = "SIGKILL"`
- **状态**：`MUST-KEEP`（**高危陷阱**）· [hosts/sv8/sv8.nix](hosts/sv8/sv8.nix) · commits `37fabb8`, `4583be7`, `27a0594`
- **触发前提**：CF-SV8 BIOS 缺失 Intel DPTF GDDV/adaptive 表；上游 nixpkgs `nixos/modules/services/hardware/thermald.nix` 在 `configFile == null` 时仍默认传入 `--adaptive`，导致守护进程启动即退出。
- **固化策略**：显式设置 `configFile = "${pkgs.thermald}/etc/thermald/thermal-conf.xml"` 是有意规避——使其放弃 `--adaptive` 并退回通用 4 秒轮询（实测 `Polling mode is enabled: 4`）；**严禁因该 XML 看似样例而删除**。因 `thermald` 无状态，设 `KillSignal = "SIGKILL"` 可消除关机时 2–4 秒轮询等待。

### ADR-03：`libinput` + `synaptics` 共存架构与非守护 `syndaemon`
- **状态**：`MUST-KEEP` · [hosts/sv8/sv8.nix](hosts/sv8/sv8.nix) · commits `508c80d`, `c48ae5c`, `27a0594`, `bb51327`
- **触发前提**：外接鼠标/键盘需要现代 `libinput`，而内置圆形触摸板需要 `xf86-input-synaptics` 提供边缘旋转滚动（`CircScrollDelta = "0.4"`、`CoastingSpeed = "0"`）。
- **四项不可拆分的联动**：
  1. 上游 `synaptics.nix` 仍硬断言 `!services.libinput.enable`，须手动通过 `services.xserver.modules` 与 `extraConfig` 仅对 `MatchIsTouchpad "on"` 挂载 `synaptics`。
  2. 上游 `libinput.nix` 默认给鼠标下发 `scrollMethod = "twofinger"`，必须显式设 `mouse.scrollMethod = "none"` 消除 Xorg `(EE) Failed to set scroll to twofinger` 报错。
  3. 保留 `70-synaptics.conf` 并非与 `extraConfig` 重复：实机 `Xorg.0.log` 证实其提供 `"touchpad ignore duplicates"` 屏蔽 `/dev/input/mouse1` 重复设备。
  4. `TM3136-020` 上报 `invalid finger width range` 令驱动 `PalmDetect` 失效，须在 `startx` 中运行零轮询 XRecord 模式的 `syndaemon -i 0.8 -K -R &`；**严禁加 `-d`**，确保其留在 `xinitrc` 进程组内随 `kill 0` 干净退出。

### ADR-04：Intel UHD 620 `i915.enable_psr=0`、S3 `deep` 与 Watchdog 全链路钝化
- **状态**：`MUST-KEEP` · [hosts/sv8/sv8.nix](hosts/sv8/sv8.nix) · commits `70505c9`, `7f5f488`, `ef477fa`
- **触发前提**：Gen9 eDP 面板启用 PSR 存在硬件偶发闪屏；UEFI 默认 `[s2idle] deep` 存在睡眠漏电；`nowatchdog` 仅关软/NMI 锁检测，无法阻止 PCI/ACPI 硬件看门狗驱动加载，且 systemd 默认 `RebootWatchdogSec = 10min`。
- **固化策略**：保留 `i915.enable_psr=0`、`mem_sleep_default=deep`、`nowatchdog`，配套黑名单 `iTCO_wdt` / `mei_wdt` / `intel_oc_wdt` 并设 `RebootWatchdogSec = "0s"`，消除周期唤醒并加速断电。

### ADR-05：TLP 关停 WWAN、保护 `00:1f.6` (`e1000e`) 与 `00:15.0` 空操作澄清
- **状态**：`wwan` + `00:1f.6` `MUST-KEEP`；`00:15.0` 移出 `RUNTIME_PM_DENYLIST` · [hosts/sv8/sv8.nix](hosts/sv8/sv8.nix) · commits `0e74d32`, `27a0594`
- **触发前提**：未用内置 WWAN（EM7430）耗电；`00:1f.6`（`e1000e`）内核默认 `power/control=on`，若被 TLP 切为 `auto` 会触发关机 3s+ `Failed to disable ULP` 卡顿。
- **重要澄清**：TLP 1.10.2 `RUNTIME_PM_DENYLIST` 仅「跳过不操作」而不会写入 `on`；`00:15.0`（`intel-lpss` I2C 控制器）由内核驱动自行设为 `auto`，因此写入 `RUNTIME_PM_DENYLIST` 实为静默空操作且长期运行无跳变，故将其移出。若未来出现触控板唤醒跳变，应改用强制写 `on` 的 `RUNTIME_PM_DISABLE = [ "00:15.0" ]`。

### ADR-06：YICHIP 2.4G 鼠标 (`3151:3020`) `Consumer Control` Xorg 过滤
- **状态**：Xorg `Ignore` `MUST-KEEP` · [modules/peripherals.nix](modules/peripherals.nix) · commits `71c4087`, `e658925`, `460fdfa`, `0e74d32`
- **触发前提**：该 2.4G 接收器副接口 `/dev/input/event4`（`YICHIP 2.4G Receiver Consumer Control`）仍上报 `REL_HWHEEL` / `ABS_VOLUME` 轴，易产生幽灵输入事件。
- **固化策略**：保留 Xorg `InputClass` `Option "Ignore" "on"`（零成本，切至 `libinput` 后仍有效）。历史间歇停滞后证实主因为电池欠压（0.9V），且 TLP 1.10.2 已自动对全部 HID 设备（`bInterfaceClass=03`）保持 `control="on"`。

### ADR-07：`emSign Root CA - G1` PKI 黑名单与 `enableRedistributableFirmware`
- **状态**：`MUST-KEEP` · [modules/base.nix](modules/base.nix) · commits `62b8ac4`, `c48ae5c`
- **触发前提**：eMudhra 弱熵中间 CA 事故后，Mozilla NSS 3.131.1 虽已移除 C1/C3/G3，但锁定 nixpkgs 的 `nss-cacert-3.131.1` 仍默认信任 `emSign Root CA - G1`。此外上游 `all-firmware.nix` 默认 `enableRedistributableFirmware = false`，`sv8` 仅借由 `not-detected.nix` 隐式开启。
- **固化策略**：保留 `security.pki.caCertificateBlacklist = [ "emSign Root CA - G1" ]`；保留 `base.nix` 中的 `hardware.enableRedistributableFirmware = true`，防止未导入 `not-detected.nix` 的 `hosts/template` 静默失去通用固件支持。

### ADR-08：ONLYOFFICE FHS 沙盒 `extraFontPackages` 覆写
- **状态**：`MUST-KEEP`（**高危陷阱**）· [modules/apps.nix](modules/apps.nix) · commit `6241dd5`
- **触发前提**：上游 nixpkgs `pkgs/by-name/on/onlyoffice-desktopeditors/package.nix` 因 `DocumentServer#1859` 拒绝加载符号链接字体，仅将 `[ noto-fonts-cjk-sans ] ++ extraFontPackages` 物理复制进沙盒字体目录。
- **固化策略**：必须保留 `onlyoffice-desktopeditors.override` 中的 `noto-fonts-cjk-serif`、`liberation_ttf`、`carlito`、`caladea`，否则 ONLYOFFICE 将丢失宋体与 Office 度量兼容字体导致文档重排。

### ADR-09：已注释的 `programs.clash-verge` 四重死锁排查档案
- **状态**：`MUST-KEEP UNTOUCHED`（用户硬保留项）· [modules/services.nix](modules/services.nix) · commits `70505c9`, `2196250`, `a9b3621`
- **根因与保留原因**：按用户硬性要求**原样保留该注释块、严禁修改或取消注释**，其记录了 DWM + Intel X11 下四重冲突的完整解法：
  1. 开启 `serviceMode = true` 时必须 `tunMode = false`，避免 `security.wrappers` setcap 触发 `AT_SECURE` 杀死 WebKitGTK Bubblewrap 沙盒致白屏。
  2. 包装注入 `WEBKIT_DISABLE_DMABUF_RENDERER=1`，规避 Intel X11 离屏渲染崩溃。
  3. 设 `systemd.services.clash-verge.serviceConfig.PrivateTmp = lib.mkForce false`，绕过上游 `clash-verge.nix` 仍存在的 `PrivateTmp=true` 导致的 `/tmp/clash-verge-rev/verge-mihomo.sock` 套接字隔离报错。
  4. 无托盘 DWM 下若非正常关闭，`tauri-plugin-window-state` 会持久化 `"visible": false` 导致窗口进入 `WithdrawnState` 隐身，排查时需清理其窗口状态缓存。

### ADR-10：DWM `startx` D-Bus 导出、`slstatus` 零 fork 缓存、`xkb.options` 与纯 VSync `picom`
- **状态**：`MUST-KEEP` · [modules/desktop-dwm.nix](modules/desktop-dwm.nix) · commits `20ad221`, `2681549`, `f73fc1b`, `bb51327`, `cff23b5`
- **四项核心依据**：
  1. **`startx` 环境导出**：上游 `nixos/modules/services/x11/display-managers/startx.nix` 仅向 systemd 导入 `DISPLAY XDG_SESSION_ID`，缺 `XAUTHORITY`、`XDG_CURRENT_DESKTOP` 及 D-Bus 同步，须在 `startx.extraCommands` 显式调用 `dbus-update-activation-environment --systemd`。
  2. **`slstatus` 零 fork 缓存**：`wifi-watch`（`nmcli monitor`）取代 `slstatus 1.1` 存在 nl80211/ifindex 缓存缺陷的原生 `wifi_essid`；`volume-watch` 基于 `pactl subscribe` 仅监听 `sink|card|server` 杜绝 `wpctl` 自触发死循环（实测 `pulseaudio` 已被 `onlyoffice`/`tauon`/`qtwebengine`/`anki` 共同依赖，换用 `pw-mon` 零闭包节省却增风险，故保留 `pactl`）。
  3. **`xkb.options = ""`**：现收口于 [modules/desktop-dwm.nix](modules/desktop-dwm.nix)（吸收自原 `input.nix`），非默认值，有意覆盖上游 `nixos/modules/services/x11/xserver.nix` 默认的 `"terminate:ctrl_alt_bksp"` 防误触杀 X11。
  4. **纯 VSync `picom`**：仅启用 GLX `vSync = true` + `use-damage` + `unredir-if-possible` 消除快速滚动撕裂，不启阴影/动画/透明以保最低延迟。

### ADR-11：纯 Nix 声明式 Neovim（无 Mason、保留 `vim`）与 Markdown 滚动优化
- **状态**：`MUST-KEEP` · [modules/neovim.nix](modules/neovim.nix) · [docs/NEOVIM.md](docs/NEOVIM.md) · commits `5840391`, `08e4b54`, `6981805`
- **触发前提**：NixOS 非 FHS 目录会导致 Mason 动态二进制频繁失效；40Hz 键盘连发下长 Markdown 文档实时渲染与折叠重算会引发 `j/k` 掉帧。
- **固化策略**：全部插件、Treesitter 语法、LSP/格式化器由 Nix 预构建，并通过 `runCommandLocal` 声明式打包 `dotfiles/nvim/lua`；保持 `viAlias = false` / `vimAlias = false` 保留独立 `vim`；在 `dotfiles/nvim/` 对 Markdown 关闭 `render-markdown` 的 `anti_conceal`、设 `concealcursor = "nc"` 与 `foldmethod = "manual"`，并排除 `treesitter-context`/`snacks.indent`/`snacks.words` 重算。

### ADR-12：`libvirtd` 纯 Socket 按需激活与 `virtio-win.iso` 按需拉取
- **状态**：`MUST-KEEP` · [modules/virtualisation.nix](modules/virtualisation.nix) · [docs/VIRTUALIZATION.md](docs/VIRTUALIZATION.md) · commits `029de8b`, `0e74d32`, `46c93cc`
- **触发前提**：上游 `libvirtd.nix` 默认 `onBoot = "start"` 与 `wantedBy = [ "multi-user.target" ]` 拖慢开机；`virtio-win` 每次更新拉取 ~840MB ISO 并解压 1.5GB 膨胀 Store。
- **固化策略**：显式设 `onBoot = "ignore"` 与 `systemd.services.libvirtd.wantedBy = lib.mkForce []`，仅在使用 `virt-manager`/`virsh` 时经 `libvirtd.socket` 按需拉起；同时设置 `systemd.services.libvirt-guests.enable = false` 屏蔽关机 `virsh` 探测（避免空闲宿主机关机时反手唤醒 `libvirtd`，运行中 VM 由用户手动关闭）；重装 Windows VM 时按需 `nix build --no-link --print-out-paths nixpkgs#virtio-win.src` 获取驱动 ISO。

### ADR-13：暂缓 Home-Manager 与混合 `dotfiles/` 策略
- **状态**：`MUST-KEEP` · commits `9ccb309`, `5840391`
- **触发前提**：Home-Manager 生成的 `/nix/store` 只读符号链接会阻断 VS Code 图形界面直接写回 `settings.json` 与扩展配置，且引入额外 flake 依赖。
- **固化策略**：静态代码配置（`dotfiles/nvim/lua`）构建期打包注入；热加载文本配置（`alacritty`、`fastfetch`、`mpv`）采用幂等软链；`dotfiles/Code/settings.json` 保持可写以兼顾 Git 版本管理与 GUI 随时修改。
