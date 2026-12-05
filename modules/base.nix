# modules/base.nix — 基础系统与包管理器设置
{ config, pkgs, ... }:

{
  # ── 1. Nix 包管理器与 Flakes ──────────────────
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
  };

  # 每周后台硬链接去重，避免每次 rebuild 同步扫盘拖慢构建
  nix.optimise = {
    automatic = true;
    dates = [ "weekly" ];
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

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
  };

  # ── 2. 引导加载器 ────────────────────────────
  boot.loader = {
    timeout = 1; # 缩短等待，开机按空格/方向键仍可呼出菜单
    systemd-boot = {
      enable = true;
      configurationLimit = 3; # 防止 /boot 被旧内核撑满
    };
    efi.canTouchEfiVariables = true;
  };

  # ── 3. 通用固件与 ZRAM 内存调度 ───────────────
  # ADR-07: 上游 all-firmware.nix 默认 false，显式开启确保未导入 not-detected.nix 的 hosts/template 仍具通用固件支持
  hardware.enableRedistributableFirmware = true;

  # ZRAM 无磁盘磨损且空闲零占用；100% 为未压缩逻辑上限（zstd ~3:1 下物理上限约 5 GiB）
  # （定期 SSD TRIM 由 NixOS 上游 services.fstrim 默认 enable = true / weekly 自动提供）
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

  # ── 4. 时区与语言环境 ────────────────────────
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

  # ── 5. 用户与权限 ────────────────────────────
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

  # ── 6. 开发工具与运行时环境 ──────────────────
  nixpkgs.config.allowUnfree = true; # 允许安装专有软件（如 VS Code、Intel 固件等）

  # 支持直接运行未针对 Nix 打包的动态链接二进制程序
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc
      zlib
      openssl
      curl
    ];
  };

  environment.localBinInPath = true; # 将 ~/.local/bin 自动加入 PATH

  # 基础版本控制
  programs.git.enable = true;

  # 开发目录环境自动化加载（支持 nix-shell / nix develop 自动生效）
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # Java 开发环境 (OpenJDK 25 + 自动导出全局 JAVA_HOME，与 jdtls / Maven / Gradle 9 共用同一份 JDK)
  programs.java = {
    enable = true;
    package = pkgs.jdk25;
  };

  # 系统常用维护与开发工具
  environment.systemPackages = with pkgs; [
    vim
    wget
    curl
    pciutils
    usbutils
    tree
    btop
    fastfetch
    gcc # C
    gdb
    gnumake
    cmake
    cargo # Rust
    rustc
    python3 # Python
    uv # Python 现代包与虚拟环境管理
    ruff # Python 极速 linter 与代码格式化
    go # Go 语言工具链 (go / gofmt)
    (maven.override { jdk_headless = jdk25; }) # Java Maven 构建工具（共用 jdk25）
    gradle_9 # Java Gradle 9 构建工具（原生共用 jdk25）
    nodejs # JavaScript / Node.js 运行时 (node / npm / npx)
    pnpm # 现代高速 JS/TS 包管理器
    typescript # TypeScript 编译器 (tsc)
    tsx # 直接运行 TypeScript 文件 (tsx app.ts)
    alacritty
    # neovim 已移交 modules/neovim.nix 通过 programs.neovim 声明式定制
    vscode
    google-chrome
  ];

  # ── 7. PKI 证书安全黑名单（ADR-07） ──────────
  # 锁定 nixpkgs 的 nss-cacert-3.131.1 仍默认信任 emSign Root CA - G1，显式拉黑防 TLS 伪造
  security.pki.caCertificateBlacklist = [
    "emSign Root CA - G1"
  ];

  # ── 8. 快速安全关机超时保护 ──────────────────
  # 将停机/设备等待上限从默认 90s 收紧至 10s / 5s，防个别卡死进程拖慢关机
  systemd.settings.Manager = {
    DefaultTimeoutStopSec = "10s";
    DefaultDeviceTimeoutSec = "10s";
  };

  systemd.user.settings.Manager = {
    DefaultTimeoutStopSec = "5s";
  };
}
