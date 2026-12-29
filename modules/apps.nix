# modules/apps.nix — 桌面应用套件与默认文件关联
{ lib, pkgs, ... }:

let
  # 纯标准库无损将 EPUB 漫画按 OPF/HTML 真实页序重打包为 CBZ，供 YACReader 零损耗阅读
  epub2cbz = pkgs.stdenvNoCC.mkDerivation {
    pname = "epub2cbz";
    version = "1.0";
    dontUnpack = true;
    installPhase = ''
      mkdir -p "$out/bin"
      install -m755 ${../scripts/epub2cbz.py} "$out/bin/epub2cbz"
      substituteInPlace "$out/bin/epub2cbz" \
        --replace-fail "#!/usr/bin/env python3" "#!${pkgs.python3}/bin/python3"
    '';
  };
in
{
  programs.firefox.enable = true;

  xdg.mime.defaultApplications = {
    "inode/directory" = "pcmanfm.desktop"; # 防止浏览器等应用「打开目录」误拉起 VS Code
    "text/html" = "firefox.desktop";
    "x-scheme-handler/http" = "firefox.desktop";
    "x-scheme-handler/https" = "firefox.desktop";
    "x-scheme-handler/about" = "firefox.desktop";
    "x-scheme-handler/unknown" = "firefox.desktop";
    "application/pdf" = "org.pwmt.zathura.desktop";
    "application/vnd.comicbook+zip" = "YACReader.desktop";
    "application/x-cbz" = "YACReader.desktop";
    "application/vnd.comicbook-rar" = "YACReader.desktop";
    "application/x-cbr" = "YACReader.desktop";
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
    yacreader
    zathura
    epub2cbz
    bluetuith
  ];
}
