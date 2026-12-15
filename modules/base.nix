# modules/base.nix — 基础系统核心（Nix、引导、ZRAM、本地化、用户与安全基线）
{ config, pkgs, ... }:

{
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    # 构建期磁盘低于 10 GiB 时自动回收无引用 Store 路径至 25 GiB，防 256 GB SSD ENOSPC（不启 fallback 避免缓存抖动触发本地编译）
    min-free = 10 * 1024 * 1024 * 1024;
    max-free = 25 * 1024 * 1024 * 1024;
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
    timeout = 1; # 缩短等待，开机按空格/方向键仍可呼出菜单
    systemd-boot = {
      enable = true;
      configurationLimit = 3; # 防止 /boot 被旧内核撑满
    };
    efi.canTouchEfiVariables = true;
  };

  # ADR-07: 上游 all-firmware.nix 默认 false，显式开启确保未导入 not-detected.nix 的 hosts/template 仍具通用固件支持
  hardware.enableRedistributableFirmware = true;

  # ZRAM 无磁盘磨损且空闲零占用；100% 为未压缩逻辑上限（zstd ~3:1 下物理上限约 5 GiB）
  # 定期 SSD TRIM 由上游 services.fstrim 默认 enable = true / weekly 提供
  zramSwap = {
    enable = true;
    memoryPercent = 100;
  };

  # 针对纯 ZRAM 交换（无磁盘 swap）的内核 VM 调优：消除机械盘预读浪费并减少冷页换出抖动
  boot.kernel.sysctl = {
    "vm.page-cluster" = 0; # ZRAM 无寻道开销，关闭 2^3=8 页预读避免白解压 7 个无关页
    "vm.swappiness" = 150; # 高压时优先压缩冷匿名页入 ZRAM，保护热文件页缓存免于 SATA 重读
    "vm.watermark_boost_factor" = 0; # 禁用内存碎片突增水位提升，避免 kswapd 过早抖动
    "vm.watermark_scale_factor" = 125; # 预留约 1.25% 异步回收缓冲，降低直接回收卡顿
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
    btop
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
