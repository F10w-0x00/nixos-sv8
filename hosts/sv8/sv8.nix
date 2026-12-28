# Panasonic Let's Note CF-SV8 本机特有硬件配置（ADR-01..05）
{
  config,
  pkgs,
  ...
}:

let
  # ADR-01: 写入松下原厂 Eco/Silent 静音曲线 (0x79 -> 0x02) 并放行低温 0 RPM 停转 (0x77 -> 0x00)
  panasonicFanQuietScript = pkgs.writeShellScript "panasonic-fan-quiet" ''
    ${pkgs.kmod}/bin/modprobe acpi_call 2>/dev/null || true
    if [ -e /proc/acpi/call ]; then
      echo '\_SB.PCI0.LPCB.EC0.EC88 0xB5 0x79 0x02 0x00' > /proc/acpi/call
      echo '\_SB.PCI0.LPCB.EC0.EC88 0xB5 0x77 0x00 0x00' > /proc/acpi/call
    fi
  '';
in
{
  # ── 1. 松下平台驱动与 EC 静音温控（ADR-01 / ADR-02） ──
  boot.kernelModules = [
    "panasonic_laptop"
    "acpi_call"
  ];
  boot.extraModulePackages = [ config.boot.kernelPackages.acpi_call ];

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

  # ADR-01: S3 唤醒后固件会重置 EC 曲线，必须重新下发
  powerManagement.resumeCommands = "${panasonicFanQuietScript}";

  # ADR-02: CF-SV8 缺失 DPTF GDDV/adaptive 表；显式指定标准 XML 以放弃 --adaptive 并退回通用 4s 轮询
  services.thermald = {
    enable = true;
    configFile = "${pkgs.thermald}/etc/thermald/thermal-conf.xml";
  };
  # ADR-02: thermald 无状态，SIGKILL 可消除关机时 2-4s 轮询等待
  systemd.services.thermald.serviceConfig.KillSignal = "SIGKILL";

  # ADR-05: 关闭未用内置 4G WWAN (EM7430)；保留 00:1f.6 (e1000e) 不进入 runtime suspend 以根除关机 3s+ "Failed to disable ULP" 卡顿
  # （00:15.0 由 intel-lpss 自行设为 auto，写入 DENYLIST 实为静默空操作且长期无跳变，故移出；如需强制常开应改用 RUNTIME_PM_DISABLE）
  services.tlp.settings = {
    DEVICES_TO_DISABLE_ON_STARTUP = "wwan";
    RUNTIME_PM_DENYLIST = [ "00:1f.6" ];
    # 实测离电活跃期 UHD 620 核显飙至 1150 MHz 单项耗电 2.0-3.7W；离电限 700/750 MHz 兼顾 1200p@60Hz 流畅与续航，
    # TLP 1.10.2 要求 MIN/MAX/BOOST 三项同时声明（缺 MIN 会整组报错跳过），且显式声明 ON_AC 防止插电锁低频
    INTEL_GPU_MIN_FREQ_ON_AC = 300;
    INTEL_GPU_MIN_FREQ_ON_BAT = 300;
    INTEL_GPU_MAX_FREQ_ON_AC = 1150;
    INTEL_GPU_MAX_FREQ_ON_BAT = 700;
    INTEL_GPU_BOOST_FREQ_ON_AC = 1150;
    INTEL_GPU_BOOST_FREQ_ON_BAT = 750;
  };

  # ── 2. 存储挂载优化 ───────────────────────────
  # 减少 SATA SSD 在 Nix 构建/检索时的 inode 访问时间写放大；显式包含 defaults 以避免覆盖 NixOS 默认挂载选项
  fileSystems."/".options = [
    "defaults"
    "noatime"
  ];

  # ── 3. 显示、Intel UHD 620 核显与 MPV 功耗覆写 ────
  hardware.graphics.extraPackages = [ pkgs.intel-media-driver ];

  # 显式仅用 modesetting，避免回退 fbdev 或误用 xf86-video-intel
  services.xserver.videoDrivers = [ "modesetting" ];

  # 12.1" 1920x1200 (~187 PPI) 定制 1.5x 缩放
  services.xserver.dpi = 144;

  # 仅针对 CF-SV8 Intel UHD 620 (24 EUs) + 12.1" 1920x1200 屏的 MPV 功耗/流畅度覆写
  environment.etc."mpv/host.conf".text = ''
    # CF-SV8 Intel UHD 620 硬件覆写（由 dotfiles/mpv/mpv.conf 末尾 include 加载）
    gpu-api=opengl
    cscale=bilinear
    # 全屏 1080p 为 1:1 跳过缩放；窗口/DWM 分屏下采样直接走轻量路径以压低离电核显功耗
    dscale=bilinear
    dscale-antiring=0
    correct-downscaling=no
    linear-downscaling=no
    deband=no

    # 2K/4K 片源同步降级上采样与抗振铃，避免 UHD 620 掉帧与拉高功耗
    [high-res]
    profile-cond=(width or 0) >= 2560 or (height or 0) >= 1440
    profile-restore=copy
    scale=bilinear
    scale-antiring=0
  '';

  # ── 4. 松下圆形触摸板 synaptics 共存（ADR-03） ────
  # 通用 libinput（键盘与鼠标）已由 modules/desktop-dwm.nix 启用；
  # 上游 synaptics.nix 硬断言与 libinput 互斥，手动挂载模块并保留 70-synaptics.conf（屏蔽 /dev/input/mouse1 重复设备）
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

  # ADR-03: TM3136-020 不上报手指宽度导致 PalmDetect 失效；严禁加 -d，保持在 xinitrc 进程组内以便随 kill 0 干净回收
  services.xserver.displayManager.startx.extraCommands = ''
    ${pkgs.xf86-input-synaptics}/bin/syndaemon -i 0.8 -K -R &
  '';

  # ── 5. 睡眠、核显规避与 Watchdog 钝化（ADR-04） ──
  boot.kernelParams = [
    "mem_sleep_default=deep" # 强制 S3 deep，根除 s2idle 休眠漏电
    "i915.enable_psr=0" # 禁用 Gen9 eDP PSR，杜绝偶发闪屏
    "nowatchdog" # 关闭软/NMI 看门狗周期唤醒
  ];

  # 阻止 Intel 硬件看门狗驱动加载，消除断电交互延迟
  boot.blacklistedKernelModules = [
    "iTCO_wdt"
    "mei_wdt"
    "intel_oc_wdt"
  ];

  systemd.settings.Manager = {
    RebootWatchdogSec = "0s";
  };

  # ── 6. 内置光驱与本机硬件工具 ─────────────────
  # 免 sudo 读写 /dev/sr0（C0 刻录安全规程见 docs/DVD-BURNING.md）
  users.users.${config.my.user}.extraGroups = [ "cdrom" ];

  environment.systemPackages = with pkgs; [
    xf86-input-synaptics
    xinput
    dvdplusrwtools
    cdrkit # 为 growisofs 提供 mkisofs / genisoimage
    xorriso
  ];
}
