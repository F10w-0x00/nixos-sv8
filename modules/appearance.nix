# modules/appearance.nix — 全局外观主题（原生低延迟光标、GTK 3/4、DConf 与 Qt 暗色统一）
{ lib, pkgs, ... }:

let
  # 原生 Adwaita 24px 光标，避免第三方大尺寸光标位图解码与热点突变阻滞感
  cursorTheme = "Adwaita";
  cursorSize = 24;
in
{
  environment.systemPackages = with pkgs; [
    adwaita-icon-theme
  ];

  # 通过 sessionVariables 写入 /etc/pam/environment，确保 systemd --user 与 D-Bus Portal 继承光标设置；
  # 不再全局强设 GTK_THEME，避免干扰 GTK4/libadwaita（NewsFlash/Satty）按 dconf color-scheme 原生渲染
  environment.sessionVariables = {
    XCURSOR_THEME = cursorTheme;
    XCURSOR_SIZE = toString cursorSize;
  };

  services.xserver.displayManager.startx.extraCommands = ''
    ${pkgs.xrdb}/bin/xrdb -merge <<'EOF'
    Xcursor.theme: ${cursorTheme}
    Xcursor.size: ${toString cursorSize}
    EOF
  '';

  # 使用 GTK3 内置 Adwaita + prefer-dark-theme=1（无需额外安装 gnome-themes-extra）
  environment.etc."xdg/gtk-3.0/settings.ini".text = ''
    [Settings]
    gtk-theme-name=Adwaita
    gtk-application-prefer-dark-theme=1
    gtk-cursor-theme-name=${cursorTheme}
    gtk-cursor-theme-size=${toString cursorSize}
  '';

  environment.etc."xdg/gtk-4.0/settings.ini".text = ''
    [Settings]
    gtk-theme-name=Adwaita
    gtk-application-prefer-dark-theme=1
    gtk-cursor-theme-name=${cursorTheme}
    gtk-cursor-theme-size=${toString cursorSize}
  '';

  programs.dconf = {
    enable = true;
    profiles.user.databases = [
      {
        settings = {
          "org/gnome/desktop/interface" = {
            color-scheme = "prefer-dark";
            gtk-theme = "Adwaita";
            cursor-theme = cursorTheme;
            cursor-size = lib.gvariant.mkInt32 cursorSize;
            icon-theme = "Adwaita";
          };
          "org/gtk/settings/file-chooser" = {
            window-size = lib.gvariant.mkTuple [
              (lib.gvariant.mkInt32 900)
              (lib.gvariant.mkInt32 600)
            ];
            window-position = lib.gvariant.mkTuple [
              (lib.gvariant.mkInt32 510)
              (lib.gvariant.mkInt32 300)
            ];
          };
        };
      }
    ];
  };

  # 为 Qt5/Qt6 应用（如 qBittorrent）统一暗色外观；
  # 权衡：adwaita-qt/qgnomeplatform 上游已归档，且 ONLYOFFICE 自带 Qt5 沙盒不受系统 Qt 插件影响
  qt = {
    enable = true;
    platformTheme = "gnome";
    style = "adwaita-dark";
  };
}
