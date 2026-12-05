# modules/services.nix — 系统服务与应用软件
# 包含：网络管理、蓝牙、PipeWire 音频、Clash Verge 代理与日常应用
{ config, pkgs, lib, ... }:

{
  options.my.gaming.enable = lib.mkEnableOption "Steam 原生游戏运行环境";

  config = {
  # ── 1. 网络与蓝牙 ────────────────────────────
  networking.networkmanager.enable = true;

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true; # 开机默认开启适配器供电
  };

  # ── 2. 音频子系统 ────────────────────────────
  services.pulseaudio.enable = false;
  security.rtkit.enable = true; # 授予音频线程实时调度权限，防止爆音
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # ── 3. 硬件固件检测 ──────────────────────────
  # 关闭开机常驻扫描（实测耗时 ~10.5s 且老机型无 LVFS 固件）；需检查时可临时 nix run nixpkgs#fwupd
  services.fwupd.enable = false;

  # ── 4. 存储、桌面 Portal 与应用集成 ──────────
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config.common.default = "gtk";
  };

  services.udisks2.enable = true; # 存储设备管理守护进程

  # 统一默认浏览器与 PDF 阅读关联至 Google Chrome，Office 文档关联至 ONLYOFFICE，邮件关联至 Thunderbird，本地音频关联至 Tauon
  xdg.mime.defaultApplications = {
    "text/html" = "google-chrome.desktop";
    "x-scheme-handler/http" = "google-chrome.desktop";
    "x-scheme-handler/https" = "google-chrome.desktop";
    "x-scheme-handler/about" = "google-chrome.desktop";
    "x-scheme-handler/unknown" = "google-chrome.desktop";
    "application/pdf" = "google-chrome.desktop";
    "x-scheme-handler/mailto" = "thunderbird.desktop";
    "message/rfc822" = "thunderbird.desktop";
    "audio/flac" = "tauonmb.desktop";
    "audio/x-flac" = "tauonmb.desktop";
    "audio/mpeg" = "tauonmb.desktop";
    "audio/mp4" = "tauonmb.desktop";
    "audio/x-m4a" = "tauonmb.desktop";
    "audio/ogg" = "tauonmb.desktop";
    "audio/opus" = "tauonmb.desktop";
    "audio/aac" = "tauonmb.desktop";
    "audio/wav" = "tauonmb.desktop";
    "audio/x-wav" = "tauonmb.desktop";
    "audio/x-wavpack" = "tauonmb.desktop";
    "audio/x-ape" = "tauonmb.desktop";
    "application/msword" = "onlyoffice-desktopeditors.desktop";
    "application/vnd.openxmlformats-officedocument.wordprocessingml.document" =
      "onlyoffice-desktopeditors.desktop";
    "application/vnd.oasis.opendocument.text" = "onlyoffice-desktopeditors.desktop";
    "application/rtf" = "onlyoffice-desktopeditors.desktop";
    "application/vnd.ms-excel" = "onlyoffice-desktopeditors.desktop";
    "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" =
      "onlyoffice-desktopeditors.desktop";
    "application/vnd.oasis.opendocument.spreadsheet" = "onlyoffice-desktopeditors.desktop";
    "application/vnd.ms-powerpoint" = "onlyoffice-desktopeditors.desktop";
    "application/vnd.openxmlformats-officedocument.presentationml.presentation" =
      "onlyoffice-desktopeditors.desktop";
    "application/vnd.oasis.opendocument.presentation" = "onlyoffice-desktopeditors.desktop";
  };

  environment.sessionVariables = {
    BROWSER = "google-chrome-stable";
    TERMINAL = "alacritty";
  };

  # 局域网跨设备互传工具
  programs.localsend = {
    enable = true;
    openFirewall = true;
  };

  # 开源全协议邮件客户端（支持 IMAP/POP3/SMTP、OAuth2、原生 Exchange EWS 与 Microsoft 365 Graph API）
  programs.thunderbird = {
    enable = true;
    languagePacks = [ "zh-CN" ];
  };

  # ── 5. 网络代理 (Clash Verge Rev，常驻系统代理服务) ────────
  # 以 root systemd 服务模式安全托管 TUN 模式与透明代理
  # programs.clash-verge = {
  #  enable = true;
  #  package = pkgs.symlinkJoin {
  #   name = "clash-verge-rev";
  #    paths = [ pkgs.clash-verge-rev ];
  #    nativeBuildInputs = [ pkgs.makeWrapper ];
  #    postBuild = ''
  #      wrapProgram $out/bin/clash-verge \
  #        --set WEBKIT_DISABLE_DMABUF_RENDERER 1
  #    '';
  #  };
  #  tunMode = false; # 禁用 GUI setcap 包装，避免触发 AT_SECURE 导致 WebKitGTK 沙盒白屏
  #  serviceMode = true; # 由 root systemd 服务安全托管 TUN 模式
  # };

  # 允许普通用户态 GUI 访问后台守护进程的套接字通信
  # systemd.services.clash-verge.serviceConfig.PrivateTmp = lib.mkForce false;

  # ── 6. 日常桌面套件 ──────────────────────────
  environment.systemPackages = with pkgs; [
    bluetuith # 极简终端 TUI 蓝牙管理器（操作手感对齐 nmtui）
    pcmanfm # 轻量图形文件管理器
    newsflash # RSS 阅读器
    (mpv.override {
      scripts = with mpvScripts; [
        uosc # 现代极简悬浮控制界面 (OSC)
        thumbfast # 进度条悬停实时缩略图预览
      ];
    })
    tauon # 现代本地音乐播放器（自动识别内嵌歌词 / .lrc 同步滚动、无损音频与 MPRIS2）
    ayugram-desktop # Telegram 增强型桌面客户端
    anki # 记忆卡片学习软件
    qbittorrent-enhanced # 增强版 BT 下载客户端
    (onlyoffice-desktopeditors.override {
      extraFontPackages = [
        noto-fonts-cjk-serif
        liberation_ttf
        carlito
        caladea
      ];
    }) # 开源办公套件（原生 OOXML 引擎，高保真查看与编辑 Word/Excel/PPT）
  ];

  # ── 7. 游戏平台 (Steam 原生运行环境) ──────────────────
  programs.steam = lib.mkIf config.my.gaming.enable {
    enable = true;
    remotePlay.openFirewall = false;
    dedicatedServer.openFirewall = false;
    localNetworkGameTransfers.openFirewall = false;
  };

  # ── 8. OpenSSH 远程管理（仅允许公钥认证） ───────────
  services.openssh = {
    enable = true;
    openFirewall = true;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
    };
  };
  };
}
