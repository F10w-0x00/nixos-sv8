# modules/desktop-dwm.nix — X11 图形栈、输入响应、DWM 桌面环境与状态栏脚本
{
  config,
  lib,
  pkgs,
  ...
}:

let
  # 优先读取主机层 DPI，通用主机安全回落标准 96 DPI，并按比例自动换算 Dunst 宽度与顶栏偏移
  targetDpi = if config.services.xserver.dpi != null then config.services.xserver.dpi else 96;
  dunstMaxWidth = (240 * targetDpi) / 96;
  dunstOffsetX = (11 * targetDpi) / 96;
  dunstOffsetY = (27 * targetDpi) / 96;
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

  # 构建期生成三段极简柔和提示音，零外部音效包依赖
  pomodoroSounds =
    pkgs.runCommand "pomodoro-sounds"
      {
        nativeBuildInputs = [ pkgs.python3 ];
      }
      ''
        mkdir -p "$out"
        python3 - "$out" <<'PY'
        import math, os, struct, sys, wave

        out_dir = sys.argv[1]
        SR = 44100

        def render_chime(notes, total_sec):
            n = int(SR * total_sec)
            buf = [0.0] * n
            for start_s, freq, dur_s, amp in notes:
                i0 = int(start_s * SR)
                length = int(dur_s * SR)
                attack = max(1, int(0.008 * SR))
                tau = dur_s * 0.28
                for k in range(length):
                    idx = i0 + k
                    if idx >= n:
                        break
                    t = k / SR
                    env = (k / attack) if k < attack else math.exp(-t / tau)
                    val = (
                        math.sin(2.0 * math.pi * freq * t)
                        + 0.22 * math.sin(2.0 * math.pi * freq * 2.0 * t)
                        + 0.06 * math.sin(2.0 * math.pi * freq * 3.0 * t)
                    )
                    buf[idx] += amp * env * val
            peak = max((abs(x) for x in buf), default=1.0)
            scale = 0.65 / peak if peak > 0 else 1.0
            return [max(-32767, min(32767, int(x * scale * 32767))) for x in buf]

        def write_wav(name, samples):
            path = os.path.join(out_dir, name)
            with wave.open(path, "wb") as wf:
                wf.setnchannels(1)
                wf.setsampwidth(2)
                wf.setframerate(SR)
                wf.writeframes(struct.pack(f"<{len(samples)}h", *samples))

        write_wav("start.wav", render_chime([(0.0, 659.25, 0.22, 0.7)], 0.25))
        write_wav("work-done.wav", render_chime([
            (0.00, 523.25, 0.55, 0.75),
            (0.14, 659.25, 0.60, 0.80),
            (0.28, 783.99, 0.85, 0.90),
        ], 1.15))
        write_wav("break-done.wav", render_chime([
            (0.00, 783.99, 0.45, 0.80),
            (0.15, 1046.50, 0.65, 0.85),
        ], 0.85))
        PY
      '';

  # 复用系统闭包已有的 GTK3/Cairo/PyGObject 零膨胀渲染半年（6 个月）番茄热力图弹窗
  pomodoroHeatmapPython = pkgs.python3.withPackages (ps: [
    ps.pygobject3
    ps.pycairo
  ]);

  pomodoroHeatmap = pkgs.stdenvNoCC.mkDerivation {
    pname = "pomodoro-heatmap";
    version = "1.0";
    dontUnpack = true;
    nativeBuildInputs = [
      pkgs.wrapGAppsHook3
      pkgs.gobject-introspection
    ];
    buildInputs = [
      pkgs.gtk3
      pkgs.pango
      pomodoroHeatmapPython
    ];
    installPhase = ''
      mkdir -p "$out/bin"
      install -m755 ${../scripts/dwm/pomodoro-heatmap.py} "$out/bin/pomodoro-heatmap"
      substituteInPlace "$out/bin/pomodoro-heatmap" \
        --replace-fail "#!/usr/bin/env python3" "#!${pomodoroHeatmapPython}/bin/python3"
    '';
  };

  speedrunTimerScript = pkgs.writeShellApplication {
    name = "speedrun-timer";
    runtimeInputs = with pkgs; [
      coreutils
      gawk
      gnused
      libnotify
      pipewire # pw-play
      util-linux # flock
      pomodoroHeatmap
    ];
    text = ''
      : "''${SPEEDRUN_SOUND_DIR:=${pomodoroSounds}}"
      : "''${SPEEDRUN_SEED_FILE:=${../data/pomodoro.tsv}}"
    ''
    + builtins.readFile ../scripts/dwm/speedrun-timer.sh;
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

  customDwm =
    (pkgs.dwm.override {
      conf = ../pkgs/dwm/config.h;
    }).overrideAttrs
      (old: {
        # ADR-10 (fixborders): XftColorAllocName 生成的 24 位像素高 8 位 Alpha 为 0，
        # 在 picom 下会导致 32-bit ARGB 窗口（如 Firefox / Satty）的 2px DWM 边框泛白并透出壁纸
        postPatch =
          (old.postPatch or "")
          + "\n"
          + ''
            substituteInPlace drw.c \
              --replace-fail "die(\"error, cannot allocate color '%s'\", clrname);" \
              "die(\"error, cannot allocate color '%s'\", clrname);
            	dest->pixel |= 0xffu << 24;"
          '';
      });
  customDmenu = pkgs.dmenu.override {
    conf = ../pkgs/dmenu/config.h;
  };
  customSlstatus = pkgs.slstatus.override {
    conf = pkgs.replaceVars ../pkgs/slstatus/config.h.in {
      batteryEntry = lib.optionalString config.my.hardware.isLaptop "	{ battery_perc,  \"[BAT %s%%] \",       \"${config.my.hardware.batteryName}\" },
";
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

  # 通用输入设备栈（涵盖鼠标、键盘与常规触摸板；特殊触摸板由主机层按需叠加）
  services.libinput = {
    enable = lib.mkDefault true;
    mouse = {
      # 覆盖 NixOS 上游默认 twofinger，消除所有鼠标上的 Xorg (EE) Failed to set scroll to twofinger 报错
      scrollMethod = lib.mkDefault "none";
      # 恢复 libinput 原生默认，消除实体中键鼠标上的 middlebutton 等待延迟
      middleEmulation = lib.mkDefault false;
    };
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
    enable = lib.mkDefault true;
    backend = lib.mkDefault "glx";
    vSync = lib.mkDefault true;
    settings = {
      use-damage = lib.mkDefault true;
      unredir-if-possible = lib.mkDefault true;
    };
  };

  programs.slock.enable = true;

  # 跨午夜自动将空闲顶栏的今日番茄计数归零，维持空闲零常驻后台轮询
  systemd.user.services.speedrun-timer-midnight = {
    description = "Refresh Pomodoro daily idle counter at midnight";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${speedrunTimerScript}/bin/speedrun-timer refresh";
    };
  };

  systemd.user.timers.speedrun-timer-midnight = {
    description = "Daily midnight refresh for Pomodoro status bar counter";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "daily";
      Persistent = true;
    };
  };

  # Catppuccin Mocha 桌面通知样式（按当前主机 DPI 自动对齐 DWM 顶栏间距）
  environment.etc."xdg/dunst/dunstrc".text = ''
    [global]
    font = JetBrainsMono Nerd Font 10
    width = (0, ${toString dunstMaxWidth})
    origin = top-right
    offset = (${toString dunstOffsetX}, ${toString dunstOffsetY})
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
    pomodoroHeatmap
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
