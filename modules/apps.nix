# modules/apps.nix — 桌面应用套件、默认文件关联与游戏环境
{
  config,
  lib,
  pkgs,
  ...
}:

{
  xdg.mime.defaultApplications = {
    "inode/directory" = "pcmanfm.desktop"; # 防止 Chrome/qBittorrent「打开目录」误拉起 VS Code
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

  programs.localsend = {
    enable = true;
    openFirewall = true;
  };

  programs.thunderbird = {
    enable = true;
    languagePacks = [ "zh-CN" ];
  };

  programs.steam = lib.mkIf config.my.gaming.enable {
    enable = true;
  };

  environment.systemPackages = with pkgs; [
    google-chrome
    vscode
    # ADR-08: ONLYOFFICE FHS 沙盒因 DocumentServer#1859 拒读软链字体，须物理注入宋体与 Office 度量兼容字体防文档重排
    (onlyoffice-desktopeditors.override {
      extraFontPackages = [
        noto-fonts-cjk-serif
        liberation_ttf
        carlito
        caladea
      ];
    })
    (mpv.override {
      scripts = with mpvScripts; [
        uosc
        thumbfast
      ];
    })
    tauon
    pcmanfm
    ayugram-desktop
    anki
    newsflash
    qbittorrent-enhanced
    bluetuith
  ];
}
