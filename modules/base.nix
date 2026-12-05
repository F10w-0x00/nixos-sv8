# modules/base.nix — 基础系统与包管理器设置
# 包含：Nix 设置、引导加载器、通用固件、存储维护、时区语言、用户与基础工具
{ config, pkgs, ... }:

let
  # 引导菜单保留代数上限（防止 /boot 分区被旧内核撑满）
  bootLimit = 3;
in
{
  # ── 1. Nix 包管理器与 Flakes ──────────────────
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
  };

  # 每周后台自动硬链接去重，避免每次 rebuild 同步扫盘拖慢构建速度
  nix.optimise = {
    automatic = true;
    dates = [ "weekly" ];
  };

  # 切换系统代数时自动输出包版本变更 Diff（零第三方依赖）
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

  # 定期自动清理超过 7 天的旧包与构建缓存
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
  };

  # ── 2. 引导加载器 ────────────────────────────
  boot.loader = {
    timeout = 1; # 缩短引导等待（开机按空格/方向键仍可呼出菜单）
    systemd-boot = {
      enable = true;
      configurationLimit = bootLimit;
    };
    efi.canTouchEfiVariables = true; # 允许向主板 NVRAM 注册启动项
  };

  # ── 3. 通用固件与存储优化 ────────────────────
  # 启用通用可再分发固件（现代笔记本无线网卡、蓝牙等通用硬件必需）
  hardware.enableRedistributableFirmware = true;

  # 启用 ZRAM 压缩内存交换，避免磁盘磨损并提升系统响应
  zramSwap = {
    enable = true;
    memoryPercent = 50; # 使用最多 50% 内存作为动态压缩 swap
  };

  # 每周对固态硬盘执行 TRIM 清理，延长写入寿命
  services.fstrim = {
    enable = true;
    interval = "weekly";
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
    gcc  #C
    gdb
    gnumake
    cmake
    cargo  #Rust
    rustc
    python3  #Python
    uv  #Python 现代包与虚拟环境管理
    ruff  #Python 极速 linter 与代码格式化
    go  #Go 语言工具链 (go / gofmt)
    (maven.override { jdk_headless = jdk25; })  #Java Maven 构建工具（共用 jdk25）
    gradle_9  #Java Gradle 9 构建工具（原生共用 jdk25）
    nodejs  #JavaScript / Node.js 运行时 (node / npm / npx)
    pnpm  #现代高速 JS/TS 包管理器
    typescript  #TypeScript 编译器 (tsc)
    tsx  #直接运行 TypeScript 文件 (tsx app.ts)
    alacritty
    # neovim 已移交 modules/neovim.nix 通过 programs.neovim 声明式定制
    vscode
    google-chrome
  ];

  # ── 7. PKI 证书安全与吊销黑名单 ────────────────
  # 剔除 eMudhra (emSign) 根证书（Mozilla NSS 已在上游移除 C1/C3/G3，保留 G1 在黑名单中以防 TLS 伪造）
  security.pki.caCertificateBlacklist = [
    "emSign Root CA - G1"
  ];

  # ── 8. 快速安全关机超时保护 ──────────────────
  # 将系统/用户服务停机等待上限从默认 90s 收紧至 10s / 5s，杜绝个别卡死进程拖慢关机
  systemd.settings.Manager = {
    DefaultTimeoutStopSec = "10s";
    DefaultDeviceTimeoutSec = "10s";
  };

  systemd.user.settings.Manager = {
    DefaultTimeoutStopSec = "5s";
  };
}
