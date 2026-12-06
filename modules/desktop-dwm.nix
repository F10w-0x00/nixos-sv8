# modules/desktop-dwm.nix — X11 图形栈、输入响应、DWM 桌面环境与状态栏脚本
{
  config,
  lib,
  pkgs,
  ...
}:

let
  # 优先读取主机层 DPI（如 SV8 144 DPI），通用主机安全回落标准 96 DPI
  targetDpi = if config.services.xserver.dpi != null then config.services.xserver.dpi else 96;
  wallpaperPath = ../wallpapers/Kurisu.png;

  # 独立脚本经 writeShellApplication 注入最小运行时依赖并在构建期自动 shellcheck
  getVolumeScript = pkgs.writeShellApplication {
    name = "get-volume-status";
    runtimeInputs = [ pkgs.wireplumber ];
    text = builtins.readFile ../scripts/dwm/get-volume-status.sh;
  };

  volumeWatchScript = pkgs.writeShellApplication {
    name = "volume-watch";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.pulseaudio # ADR-10: 复用系统闭包已有 pulseaudio 的 pactl subscribe，避免 pw-mon 解析风险
      getVolumeScript
    ];
    text = builtins.readFile ../scripts/dwm/volume-watch.sh;
  };

  wifiWatchScript = pkgs.writeShellApplication {
    name = "wifi-watch";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.networkmanager
    ];
    text = builtins.readFile ../scripts/dwm/wifi-watch.sh;
  };

  screenshotScript = pkgs.writeShellApplication {
    name = "dwm-screenshot";
    runtimeInputs = with pkgs; [
      coreutils
      maim
      satty
      xclip
    ];
    text = builtins.readFile ../scripts/dwm/dwm-screenshot.sh;
  };

  speedrunTimerScript = pkgs.writeShellApplication {
    name = "speedrun-timer";
    runtimeInputs = with pkgs; [
      coreutils
      gnused
      libnotify
    ];
    text = builtins.readFile ../scripts/dwm/speedrun-timer.sh;
  };

  speedrunTimerMenu = pkgs.writeShellApplication {
    name = "speedrun-timer-menu";
    runtimeInputs = [
      customDmenu
      speedrunTimerScript
    ];
    text = builtins.readFile ../scripts/dwm/speedrun-timer-menu.sh;
  };

  timerAlias = pkgs.writeShellScriptBin "timer" ''
    exec ${speedrunTimerScript}/bin/speedrun-timer "$@"
  '';

  customDwm = pkgs.dwm.override {
    conf = ../pkgs/dwm/config.h;
  };
  customDmenu = pkgs.dmenu.override {
    conf = ../pkgs/dmenu/config.h;
  };
  customSlstatus = pkgs.slstatus.override {
    conf = pkgs.replaceVars ../pkgs/slstatus/config.h.in {
      batteryName = config.my.hardware.batteryName;
      uid = toString config.my.uid;
    };
  };
in
{
  hardware.graphics.enable = true;

  # 外接显示器热插拔自动切换布局（同时提供 autorandr CLI）
  services.autorandr.enable = true;

  services.xserver = {
    enable = true;
    dpi = lib.mkDefault 96;
    # ADR-10: 显式清空覆盖上游默认 "terminate:ctrl_alt_bksp"，防止误触强杀 X11
    xkb.options = "";
    # 收紧默认 660ms / 25Hz 连发至 250ms / 40Hz，优化 Neovim jk 与终端移动手感
    autoRepeatDelay = 250;
    autoRepeatInterval = 25;
  };

  services.getty.autologinUser = config.my.user;

  # 仅 tty1 自动进 X11，其余 tty 保持纯终端用于排障
  environment.loginShellInit = ''
    if [ -z "$DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
      exec startx
    fi
  '';

  services.xserver.displayManager.startx = {
    enable = true;
    generateScript = true;
    extraCommands = ''
      # ADR-10: 补齐 startx.nix 缺失的 D-Bus 与 systemd 用户会话环境（含光标与 X11 会话类型）
      export XDG_CURRENT_DESKTOP=dwm
      export XDG_SESSION_TYPE=x11
      ${pkgs.dbus}/bin/dbus-update-activation-environment --systemd \
        DISPLAY XAUTHORITY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE XCURSOR_THEME XCURSOR_SIZE \
        GTK_IM_MODULE QT_IM_MODULE XMODIFIERS SDL_IM_MODULE

      # Xorg -dpi 仅设定屏幕物理尺寸，Xft/GTK/Qt 渲染缩放须同步写入 Xft.dpi
      echo "Xft.dpi: ${toString targetDpi}" | ${pkgs.xrdb}/bin/xrdb -merge -

      ${pkgs.xsetroot}/bin/xsetroot -cursor_name left_ptr &
      ${pkgs.feh}/bin/feh --bg-fill ${wallpaperPath} &
      ${pkgs.dunst}/bin/dunst &
      ${lib.optionalString (config.i18n.inputMethod.enable && config.i18n.inputMethod.type == "fcitx5") ''
        # startx 不读取 xdg/autostart，须在 xrdb 合并 Xft.dpi 后拉起 fcitx5 以确保高分屏缩放正确
        ${config.i18n.inputMethod.package}/bin/fcitx5 -d --replace &
      ''}

      # 必须调用 SUID 包装路径 ${config.security.wrapperDir}/slock，直调 store 二进制无权读 /etc/shadow 会静默锁屏失败
      ${pkgs.xss-lock}/bin/xss-lock --transfer-sleep-lock -- ${config.security.wrapperDir}/slock &

      # DWM 无系统托盘，显式禁用通知与托盘图标
      ${pkgs.udiskie}/bin/udiskie --no-notify --no-tray &

      # ADR-10: 事件驱动状态栏缓存 + 原生 C 零 fork 轮询
      ${speedrunTimerScript}/bin/speedrun-timer init
      ${volumeWatchScript}/bin/volume-watch &
      ${wifiWatchScript}/bin/wifi-watch &
      ${customSlstatus}/bin/slstatus &
    '';
  };

  services.xserver.windowManager.dwm = {
    enable = true;
    package = customDwm;
  };

  # ADR-10: 仅保留 GLX VSync 防撕裂，阴影/淡入淡出/不透明度沿用上游默认关闭以保最低延迟
  services.picom = {
    enable = true;
    backend = "glx";
    vSync = true;
    settings = {
      use-damage = true;
      unredir-if-possible = true;
    };
  };

  programs.slock.enable = true;

  # Catppuccin Mocha 桌面通知样式（对齐 144 DPI 与 DWM 顶栏间距）
  environment.etc."xdg/dunst/dunstrc".text = ''
    [global]
    font = JetBrainsMono Nerd Font 10
    width = (0, 360)
    origin = top-right
    offset = (16, 40)
    frame_width = 2
    frame_color = "#89b4fa"
    separator_color = frame
    corner_radius = 6
    padding = 10
    horizontal_padding = 12
    gap_size = 6

    [urgency_low]
    background = "#1e1e2e"
    foreground = "#cdd6f4"
    frame_color = "#45475a"
    timeout = 4

    [urgency_normal]
    background = "#1e1e2e"
    foreground = "#cdd6f4"
    frame_color = "#89b4fa"
    timeout = 6

    [urgency_critical]
    background = "#1e1e2e"
    foreground = "#f38ba8"
    frame_color = "#f38ba8"
    timeout = 0
  '';

  # 仅保留需通过 PATH 交互或快捷键调用的桌面工具；纯 xinitrc 后台守护进程已由完整 store 路径启动
  environment.systemPackages = with pkgs; [
    getVolumeScript
    screenshotScript
    speedrunTimerScript
    speedrunTimerMenu
    timerAlias
    customDmenu
    customSlstatus
    brightnessctl
    maim
    satty
    xclip
    feh
    dunst
    libnotify
    xrdb
    xev
  ];
}
