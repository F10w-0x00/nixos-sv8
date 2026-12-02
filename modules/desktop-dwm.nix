# modules/desktop-dwm.nix — X11 与 DWM 极简平铺桌面环境
# 包含：DWM 窗口管理器源码定制、Suckless 核心工具链、状态栏、锁屏与桌面配套脚本
{
  config,
  lib,
  pkgs,
  ...
}:

let
  # 屏幕 DPI（优先读取主机层设定，未设定时安全回落至标准 96 DPI）
  targetDpi = if config.services.xserver.dpi != null then config.services.xserver.dpi else 96;

  # 桌面壁纸（自包含于仓库 wallpapers/ 目录下，随构建打包进系统）
  wallpaperPath = ../wallpapers/wallpaper.png;

  # ── 桌面辅助脚本（独立维护于 scripts/dwm/，构建期自动执行 shellcheck） ──
  getVolumeScript = pkgs.writeShellApplication {
    name = "get-volume-status";
    runtimeInputs = [ pkgs.wireplumber ];
    text = builtins.readFile ../scripts/dwm/get-volume-status.sh;
  };

  volumeWatchScript = pkgs.writeShellApplication {
    name = "volume-watch";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.pulseaudio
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

  # ── Suckless 工具链定制编译注入 ───────────────────
  customDwm = pkgs.dwm.override {
    conf = ../pkgs/dwm/config.h;
  };
  customDmenu = pkgs.dmenu.override {
    conf = ../pkgs/dmenu/config.h;
  };
  customSlstatus = pkgs.slstatus.override {
    conf = pkgs.replaceVars ../pkgs/slstatus/config.h.in {
      batteryName = config.my.batteryName;
    };
  };
in
{
  # ── 自定义通用配置选项 ───────────────────────
  options.my = {
    batteryName = lib.mkOption {
      type = lib.types.str;
      default = "BAT0";
      description = "电池设备名称，用于 slstatus 状态栏显示";
    };
    wifiInterface = lib.mkOption {
      type = lib.types.str;
      default = "wlan0";
      description = "主无线网卡接口名称（主机硬件元信息；顶栏现由事件驱动 wifi-watch 自动识别全接口）";
    };
  };

  config = {
    # ── 1. 显示与 DPI 设置 ────────────────────────
    services.xserver = {
      enable = true;
      dpi = lib.mkDefault 96;
    };

    # ── 2. TTY 自动登录与 startx ────────────────
    services.getty.autologinUser = "flynn";

    # 登录 tty1 时自动启动 X11 会话，其余 tty 保持纯终端用于排障
    environment.loginShellInit = ''
      if [ -z "$DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
        exec startx
      fi
    '';

    services.xserver.displayManager.startx = {
      enable = true;
      generateScript = true;
      extraCommands = ''
        # 导出环境变量给 systemd 用户服务与 D-Bus
        export XDG_CURRENT_DESKTOP=dwm
        systemctl --user import-environment DISPLAY XAUTHORITY XDG_CURRENT_DESKTOP
        ${pkgs.dbus}/bin/dbus-update-activation-environment --systemd DISPLAY XAUTHORITY XDG_CURRENT_DESKTOP

        # 设定全局渲染 DPI
        echo "Xft.dpi: ${toString targetDpi}" | ${pkgs.xrdb}/bin/xrdb -merge -

        # 默认光标形状
        ${pkgs.xsetroot}/bin/xsetroot -cursor_name left_ptr &

        # 加载自包含壁纸
        ${pkgs.feh}/bin/feh --bg-fill ${wallpaperPath} &

        # 桌面通知守护进程
        ${pkgs.dunst}/bin/dunst &

        # 空闲与休眠自动锁屏联动 (slock)
        ${pkgs.xss-lock}/bin/xss-lock --transfer-sleep-lock -- ${pkgs.slock}/bin/slock &

        # 可移动存储设备自动挂载
        ${pkgs.udiskie}/bin/udiskie --no-notify &

        # 初始化零空转状态栏缓存（事件驱动音量/网络监听 + 计时器初态）
        ${speedrunTimerScript}/bin/speedrun-timer init
        ${volumeWatchScript}/bin/volume-watch &
        ${wifiWatchScript}/bin/wifi-watch &

        # 启动顶部状态栏（全原生 C 零 fork 轮询）
        ${customSlstatus}/bin/slstatus &
      '';
    };

    # ── 3. DWM 窗口管理器 ────────────────────────
    services.xserver.windowManager.dwm = {
      enable = true;
      package = customDwm;
    };

    # ── 4. 极简 VSync 合成器 (picom) ─────────────
    # 仅保留 VSync 防撕裂，关闭阴影/动画/透明，保持最低延迟与功耗
    services.picom = {
      enable = true;
      backend = "glx";
      vSync = true;
      shadow = false;
      fade = false;
      activeOpacity = 1.0;
      inactiveOpacity = 1.0;
      settings = {
        use-damage = true;
        unredir-if-possible = true;
      };
    };

    programs.slock.enable = true;

    environment.systemPackages = with pkgs; [
      getVolumeScript
      volumeWatchScript
      wifiWatchScript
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
      xss-lock
      udiskie
      xsetroot
      xrdb
      xev
    ];
  };
}
