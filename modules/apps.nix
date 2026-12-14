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
  };

  environment.sessionVariables = {
    BROWSER = "google-chrome-stable";
    TERMINAL = "alacritty";
  };

  programs.localsend = {
    enable = true;
    openFirewall = true;
  };

  programs.steam = lib.mkIf config.my.gaming.enable {
    enable = true;
  };

  environment.systemPackages = with pkgs; [
    google-chrome
    vscode
    (mpv.override {
      scripts = with mpvScripts; [
        uosc
        thumbfast
      ];
    })
    pcmanfm
    ayugram-desktop
    anki
    qbittorrent-enhanced
    bluetuith
  ];
}
