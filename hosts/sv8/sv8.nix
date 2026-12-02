# hosts/sv8/sv8.nix — Panasonic Let's Note CF-SV8 本机特有硬件配置
# 本文件是唯一的本机特有配置；换一台电脑本文件中所有设置均失效、有害或无意义
{
  config,
  pkgs,
  ...
}:

let
  # [SV8] 写入松下原厂 Eco/Silent 静音温控曲线 (0x79 -> 0x02) 并放行低温 0 RPM 停转 (0x77 -> 0x00)
  panasonicFanQuietScript = pkgs.writeShellScript "panasonic-fan-quiet" ''
    ${pkgs.kmod}/bin/modprobe acpi_call 2>/dev/null || true
    if [ -e /proc/acpi/call ]; then
      echo '\_SB.PCI0.LPCB.EC0.EC88 0xB5 0x79 0x02 0x00' > /proc/acpi/call
      echo '\_SB.PCI0.LPCB.EC0.EC88 0xB5 0x77 0x00 0x00' > /proc/acpi/call
    fi
  '';
in
{
  # ── 1. 松下专有平台驱动与按键 ─────────────────
  # [SV8] 松下独占 WMI/ACPI 平台驱动，绑定机身特有热键（Fn 亮度/音量）、硬件接口；换其他品牌机器加载无意义
  boot.kernelModules = [
    "panasonic_laptop"
    "acpi_call"
  ];

  # ── 2. 松下 EC 原生静音温控 (acpi_call) ─────────
  # [SV8] 编译并加载 acpi_call 内核模块，接管松下独有 EC 嵌入式控制器温控通道
  boot.extraModulePackages = [ config.boot.kernelPackages.acpi_call ];

  # [SV8] 开机时向 EC 写入原厂静音曲线，消除待机蜂鸣声并放行待机 0 RPM 完全停转
  systemd.services.panasonic-fan-quiet = {
    description = "Panasonic Let's Note EC Silent Fan Profile";
    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-modules-load.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = panasonicFanQuietScript;
      RemainAfterExit = true;
    };
  };

  # [SV8] 睡眠唤醒后自动重新下发 EC 原生静音曲线，防止固件唤醒重置为性能保底高转速
  powerManagement.resumeCommands = "${panasonicFanQuietScript}";

  # [SV8] Intel 第 8 代酷睿动态热管理守护进程 (thermald)
  # 显式指定标准配置文件，避免 --adaptive 因松下固件缺失阈值而异常退出，维持常驻温控守护
  services.thermald = {
    enable = true;
    configFile = "${pkgs.thermald}/etc/thermald/thermal-conf.xml";
  };
  # [SV8] thermald 为无状态温控守护，关机时直接速退，消除其 2s 轮询睡眠拖慢关机
  systemd.services.thermald.serviceConfig.KillSignal = "SIGKILL";

  # [SV8] 开机自动关闭不使用的内置 4G WWAN 网卡 (Sierra Wireless EM7430)，降低待机功耗；
  # 排除 00:15.0（I2C 触摸板控制器，防唤醒跳变）与 00:1f.6（e1000e 有线网卡，根除关机 3s+ "Failed to disable ULP" 卡顿）
  services.tlp.settings = {
    DEVICES_TO_DISABLE_ON_STARTUP = "wwan";
    RUNTIME_PM_DENYLIST = "00:15.0 00:1f.6";
  };

  # ── 3. 显示与 Intel 核显 ──────────────────────
  # [SV8] Intel Whiskey Lake Gen9 UHD 620 核显 VA-API 硬件解码器；AMD/Nvidia 机器不适用
  hardware.graphics.extraPackages = with pkgs; [
    intel-media-driver
    libvdpau-va-gl
  ];

  # [SV8] Intel 核显采用通用 modesetting 驱动，避免 xf86-video-intel 撕裂与独显冲突
  services.xserver.videoDrivers = [ "modesetting" ];

  # [SV8] 松下 CF-SV8 12.1 英寸 1920x1200 屏幕定制 1.5x 视觉缩放 (144 DPI)；通用模块默认回退 96
  services.xserver.dpi = 144;

  # ── 4. 现代鼠标驱动 (libinput) + 松下经典圆盘触摸板 (synaptics 共存) ──
  # [SV8] 启用 libinput 接管外接 2.4G 鼠标与键盘（替代老旧 evdev，消除暴力加速度与光标飞跳）；
  # 仅对内置触摸板覆写加载 xf86-input-synaptics，完整保留松下圆盘边缘旋转滚动
  services.libinput = {
    enable = true;
    # 关闭 NixOS 默认给鼠标下发的 twofinger 滚动选项，消除 Xorg 启动时的 (EE) Failed to set scroll to twofinger 报错
    mouse.scrollMethod = "none";
  };

  services.xserver.modules = [ pkgs.xf86-input-synaptics.out ];
  environment.etc."X11/xorg.conf.d/70-synaptics.conf".source =
    "${pkgs.xf86-input-synaptics.out}/share/X11/xorg.conf.d/70-synaptics.conf";

  services.xserver.extraConfig = ''
    Section "InputClass"
      Identifier "Panasonic CF-SV8 Synaptics Circular Touchpad"
      MatchIsTouchpad "on"
      Driver "synaptics"
      Option "MinSpeed" "0.6"
      Option "MaxSpeed" "1.0"
      Option "AccelFactor" "0.001"
      Option "MaxTapTime" "180"
      Option "MaxTapMove" "220"
      Option "TapButton1" "1"
      Option "TapButton2" "3"
      Option "TapButton3" "2"
      Option "ClickFinger1" "1"
      Option "ClickFinger2" "3"
      Option "ClickFinger3" "2"
      Option "VertTwoFingerScroll" "1"
      Option "HorizTwoFingerScroll" "1"
      Option "VertEdgeScroll" "0"
      Option "HorizEdgeScroll" "0"
      Option "CircularPad" "on"
      Option "CircularScrolling" "on"
      Option "CircScrollTrigger" "0"
      Option "CircScrollDelta" "0.4"
      Option "CoastingSpeed" "0"
    EndSection
  '';

  # [SV8] 硬件不上报手指宽度导致 PalmDetect 失效，使用零轮询 XRecord 模式的 syndaemon 打字防误触
  # 不用 -d 双重 fork 脱离会话，保持在 xinitrc 进程组内以便注销 X11 时随 kill 0 干净回收
  services.xserver.displayManager.startx.extraCommands = ''
    ${pkgs.xf86-input-synaptics}/bin/syndaemon -i 0.8 -K -R &
  '';

  # ── 5. 睡眠策略与内核参数 ────────────────────
  # [SV8] 专有内核参数统一注入（保持原厂基线顺序：睡眠在前、显示防闪屏在后）
  boot.kernelParams = [
    # [SV8] §5 睡眠：强制 S3 deep 深度睡眠；CF-SV8 固件明确支持 S3，根除休眠漏电
    "mem_sleep_default=deep"
    # [SV8] §3 显示：禁用 Intel 核显 Panel Self Refresh (PSR)，杜绝屏幕偶发闪屏
    "i915.enable_psr=0"
    # [SV8] 禁用硬件与软件看门狗（Watchdog）定时器，消除 CPU 周期中断唤醒，加速开关机
    "nowatchdog"
  ];

  # [SV8] 彻底屏蔽 Intel 专有看门狗驱动模块，免除内核初始化与关机交互延迟
  boot.blacklistedKernelModules = [
    "iTCO_wdt"
    "mei_wdt"
    "intel_oc_wdt"
  ];

  # [SV8] 关机与重启时彻底禁用 systemd 硬件看门狗交互，实现瞬间切断断电
  systemd.settings.Manager = {
    RebootWatchdogSec = "0s";
  };

  # ── 6. 状态栏硬件节点名称 ────────────────────
  # [SV8] 松下主板 ACPI 固件将机身电池命名为 BAT1（通用机型通常为 BAT0）
  my.batteryName = "BAT1";
  # [SV8] Intel 无线网卡接口名称（供 slstatus 原生 wifi_essid 读取）
  my.wifiInterface = "wlo1";

  # ── 7. 内置光驱 (DVD+R 刻录支持) ─────────────
  # [SV8] 松下 CF-SV8 内置 9.5mm 超薄 SATA 刻录光驱 (HL-DT-ST DVDRAM GUD0N)
  # 赋予主用户直接免提权读写光驱设备 (/dev/sr0) 权限
  users.users.flynn.extraGroups = [ "cdrom" ];

  # ── 8. 本机特有硬件配套工具 ──────────────────
  # [SV8] 集中声明本机硬件专属工具（遵循 Nix 属性名唯一性语法要求）
  environment.systemPackages = with pkgs; [
    # §4 松下圆盘触摸板调试工具 (synclient / xinput)
    xf86-input-synaptics
    xinput
    # §7 内置光驱免提权刻录工具集 (growisofs / cdrkit / xorriso)
    dvdplusrwtools
    cdrkit # 原生提供 mkisofs 与 genisoimage，供 growisofs 实时打包目录直刻
    xorriso
  ];

  # ── 9. 本机按需启用的可选功能模块 ─────────────
  my.gaming.enable = true;
}
