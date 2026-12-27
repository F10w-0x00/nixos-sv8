# modules/base.nix — 基础系统核心（Nix、引导、ZRAM、本地化、用户与安全基线）
{
  config,
  lib,
  pkgs,
  ...
}:

{
  nix = {
    # 后台构建与 GC 自动礼让前台交互，避免编译满载时桌面与编辑器发涩
    daemonCPUSchedPolicy = "idle";
    daemonIOSchedClass = "idle";
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      # 中国大陆高校二进制缓存镜像（优先清华/中科大/南大，官方源兜底；仍强制官方公钥验签）
      substituters = lib.mkForce [
        "https://mirrors.tuna.tsinghua.edu.cn/nix-channels/store?priority=10"
        "https://mirrors.ustc.edu.cn/nix-channels/store?priority=20"
        "https://mirrors.nju.edu.cn/nix-channels/store?priority=30"
        "https://cache.nixos.org/"
      ];
      # 任一镜像不可达时缩短建连等待，快速切换至下一备源
      connect-timeout = 5;
      # 构建期磁盘低于 10 GiB 时自动回收无引用 Store 路径至 25 GiB，防 ENOSPC（不启 fallback 避免缓存抖动触发本地编译）
      min-free = 10 * 1024 * 1024 * 1024;
      max-free = 25 * 1024 * 1024 * 1024;
    };
  };

  # 每周后台硬链接去重，避免每次 rebuild 同步扫盘拖慢构建
  nix.optimise = {
    automatic = true;
    dates = [ "weekly" ];
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
  };

  # 切换代数时自动输出闭包包版本 Diff（零第三方依赖）
  system.activationScripts.diff = {
    supportsDryActivation = true;
    text = ''
      if [[ -e /run/current-system ]]; then
        echo "--- diff to current-system ---"
        ${config.nix.package}/bin/nix store diff-closures /run/current-system "$systemConfig" || true
        echo "--- end diff ---"
      fi
    '';
  };

  nixpkgs.config.allowUnfree = true;

  boot.loader = {
    timeout = lib.mkDefault 1; # 缩短等待，开机按空格/方向键仍可呼出菜单
    systemd-boot = {
      enable = lib.mkDefault true;
      configurationLimit = lib.mkDefault 3; # 防止 /boot 被旧内核撑满
    };
    efi.canTouchEfiVariables = lib.mkDefault true;
  };

  # ADR-07: 上游 all-firmware.nix 默认 false，显式开启确保未导入 not-detected.nix 的主机仍具通用固件支持
  hardware.enableRedistributableFirmware = true;

  # ZRAM 无磁盘磨损且空闲零占用；100% 为未压缩逻辑上限（zstd ~3:1 压缩）
  # 定期 SSD TRIM 由上游 services.fstrim 默认 enable = true / weekly 提供
  zramSwap = {
    enable = lib.mkDefault true;
    memoryPercent = lib.mkDefault 100;
  };

  # 内核 6.18 中 tcp_bbr 与 sch_fq 均为可加载模块 (=m)，须提前加载以确保 sysctl 启动即生效
  boot.kernelModules = [
    "tcp_bbr"
    "sch_fq"
  ];

  # 针对 ZRAM 交换、SSD 写回防卡顿与弱网链路的通用桌面内核调优（主机层可按需覆写）
  boot.kernel.sysctl = {
    "vm.page-cluster" = lib.mkDefault 0; # ZRAM 无寻道开销，关闭 2^3=8 页预读避免白解压无关页
    "vm.swappiness" = lib.mkDefault 150; # 高压时优先压缩冷匿名页入 ZRAM，保护热文件页缓存免于重读磁盘
    "vm.watermark_boost_factor" = lib.mkDefault 0; # 禁用内存碎片突增水位提升，避免 kswapd 过早抖动
    "vm.dirty_background_bytes" = lib.mkDefault 67108864; # 64 MiB: 避免默认按内存比例攒批写盘阻塞磁盘队列
    "vm.dirty_bytes" = lib.mkDefault 268435456; # 256 MiB: 避免强制同步刷盘致桌面微卡顿
    "net.core.default_qdisc" = lib.mkDefault "fq"; # BBR 依赖 fair-queue pacing 发挥最佳弱网拥塞控制效果
    "net.ipv4.tcp_congestion_control" = lib.mkDefault "bbr";
  };

  # 在 startx/DWM 单用户会话下由 earlyoom 按单进程 oom_score 精准止损，替代默认未配 slice 空转的 systemd-oomd
  systemd.oomd.enable = false;
  services.earlyoom = {
    enable = true;
    freeMemThreshold = 5;
    freeSwapThreshold = 5;
    reportInterval = 0; # 关闭每小时状态日志刷屏
    enableNotifications = true;
    extraArgs = [
      "--avoid"
      "(^|/)(X|Xorg|dwm|sshd|sshd-session|systemd)$"
    ];
  };

  time.timeZone = "Asia/Shanghai";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "zh_CN.UTF-8";
    LC_IDENTIFICATION = "zh_CN.UTF-8";
    LC_MEASUREMENT = "zh_CN.UTF-8";
    LC_MONETARY = "zh_CN.UTF-8";
    LC_NAME = "zh_CN.UTF-8";
    LC_NUMERIC = "zh_CN.UTF-8";
    LC_PAPER = "zh_CN.UTF-8";
    LC_TELEPHONE = "zh_CN.UTF-8";
    LC_TIME = "zh_CN.UTF-8";
  };

  users.users.${config.my.user} = {
    uid = config.my.uid;
    isNormalUser = true;
    description = "Flynn";
    extraGroups = [
      "networkmanager"
      "wheel"
      "video"
      "audio"
    ];
  };

  environment.localBinInPath = true;

  # 救援与系统运维基础工具（保留独立 vim 作为轻量救援编辑器，ADR-11）
  environment.systemPackages = with pkgs; [
    vim
    htop
    gdu
    fastfetch
    curl
    wget
    tree
    pciutils
    usbutils
  ];

  # ADR-07: 锁定 nixpkgs 的 nss-cacert-3.131.1 仍默认信任 emSign Root CA - G1，显式拉黑防 TLS 伪造
  security.pki.caCertificateBlacklist = [
    "emSign Root CA - G1"
  ];

  # 将停机/设备等待上限从默认 90s 收紧至 10s / 5s，防个别卡死进程拖慢关机
  systemd.settings.Manager = {
    DefaultTimeoutStopSec = "10s";
    DefaultDeviceTimeoutSec = "10s";
  };

  systemd.user.settings.Manager = {
    DefaultTimeoutStopSec = "5s";
  };
}
