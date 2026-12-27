# modules/apps.nix — 桌面应用套件与默认文件关联
{ lib, pkgs, ... }:

{
  programs.firefox.enable = true;

  xdg.mime.defaultApplications = {
    "inode/directory" = "pcmanfm.desktop"; # 防止浏览器等应用「打开目录」误拉起 VS Code
    "text/html" = "firefox.desktop";
    "x-scheme-handler/http" = "firefox.desktop";
    "x-scheme-handler/https" = "firefox.desktop";
    "x-scheme-handler/about" = "firefox.desktop";
    "x-scheme-handler/unknown" = "firefox.desktop";
    "application/pdf" = "firefox.desktop";
  };

  environment.sessionVariables = {
    BROWSER = "firefox";
    TERMINAL = "alacritty";
  };

  programs.localsend = {
    enable = true;
    openFirewall = true;
  };

  # 为 dotfiles/mpv/mpv.conf 末尾的 include=/etc/mpv/host.conf 提供零告警默认占位；
  # 弱显卡或特殊屏幕主机可在 hosts/<host>/<host>.nix 中直接覆盖本文件
  environment.etc."mpv/host.conf".text = lib.mkDefault ''
    # Host-specific mpv overrides (none for this host)
  '';

  environment.systemPackages = with pkgs; [
    vscode
    (mpv.override {
      scripts = with mpvScripts; [
        uosc
        thumbfast
      ];
    })
    pcmanfm
    anki
    bluetuith
  ];
}
