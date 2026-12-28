# modules/power.nix — 笔记本电源管理、TLP 能效调度、插拔电源背光/息屏联动与离电功耗统计（my.hardware.isLaptop 门控）
{
  config,
  lib,
  pkgs,
  ...
}:

let
  # 检测是否存在任一在线外部电源（桶口 Mains 或系统级 USB-C PD）
  acOnlineCheck = ''
    online=0
    for ps in /sys/class/power_supply/*; do
      [ -d "$ps" ] || continue
      [ -r "$ps/type" ] && [ -r "$ps/online" ] || continue

      ptype=""
      read -r ptype < "$ps/type" || true
      ponline=""
      read -r ponline < "$ps/online" || true
      [ "$ponline" = "1" ] || continue

      if [ "$ptype" = "Mains" ]; then
        online=1
        break
      fi

      if [ "$ptype" = "USB" ] && [ -r "$ps/scope" ]; then
        pscope=""
        read -r pscope < "$ps/scope" || true
        if [ "$pscope" = "System" ]; then
          online=1
          break
        fi
      fi
    done
  '';

  # 离电时仅在当前亮度高于 65% 时下调（暗光防反亮）
  acBacklight = pkgs.writeShellApplication {
    name = "ac-backlight";
    runtimeInputs = [ pkgs.brightnessctl ];
    text = ''
      has_bl=0
      for bl in /sys/class/backlight/*; do
        [ -d "$bl" ] && { has_bl=1; break; }
      done
      [ "$has_bl" -eq 1 ] || exit 0
      ${acOnlineCheck}

      if [ "$online" -eq 1 ]; then
        brightnessctl -q -c backlight set 100%
      else
        cur=$(brightnessctl -c backlight get)
        max=$(brightnessctl -c backlight max)
        if [ "$max" -gt 0 ] && [ $((cur * 100)) -gt $((max * 65)) ]; then
          brightnessctl -q -c backlight set 65%
        fi
      fi
    '';
  };

  # 插电或离电电量 >= 20% 时禁用 X11 自动息屏与空闲锁屏；仅离电且电量 < 20% 恢复 10 分钟息屏/DPMS（合盖/电源键休眠锁屏不受影响）
  acDpms = pkgs.writeShellApplication {
    name = "ac-dpms";
    runtimeInputs = with pkgs; [
      coreutils
      gnugrep
      util-linux
      xset
    ];
    text = ''
      has_bat=0
      for b in /sys/class/power_supply/BAT*; do
        [ -d "$b" ] && { has_bat=1; break; }
      done
      [ "$has_bat" -eq 1 ] || exit 0
      [ -S /tmp/.X11-unix/X0 ] || exit 0
      ${acOnlineCheck}

      keep_awake=0
      if [ "$online" -eq 1 ]; then
        keep_awake=1
      else
        cap_sum=0
        cap_cnt=0
        for b in /sys/class/power_supply/BAT*; do
          [ -r "$b/capacity" ] || continue
          cap=""
          read -r cap < "$b/capacity" || true
          case "$cap" in
            "" | *[!0-9]*) continue ;;
          esac
          cap_sum=$((cap_sum + 10#$cap))
          cap_cnt=$((cap_cnt + 1))
        done
        if [ "$cap_cnt" -eq 0 ] || [ $((cap_sum / cap_cnt)) -ge 20 ]; then
          keep_awake=1
        fi
      fi

      run_xset() {
        if [ "$(id -u)" -eq 0 ]; then
          runuser -u "${primaryUser}" -- env DISPLAY=:0 XAUTHORITY="${primaryHome}/.Xauthority" xset "$@" 2>/dev/null || true
        else
          DISPLAY="''${DISPLAY:-:0}" XAUTHORITY="''${XAUTHORITY:-${primaryHome}/.Xauthority}" xset "$@" 2>/dev/null || true
        fi
      }

      # 幂等比对当前 X11 状态，避免周期巡检反复重置空闲计时或误唤醒已息屏屏幕
      cur_q=$(run_xset q)
      [ -n "$cur_q" ] || exit 0

      if [ "$keep_awake" -eq 1 ]; then
        if grep -qE '^[[:space:]]*timeout:[[:space:]]+0[[:space:]]' <<< "$cur_q" &&
          grep -q 'DPMS is Disabled' <<< "$cur_q"; then
          exit 0
        fi
        run_xset s off -dpms
      else
        if grep -qE '^[[:space:]]*timeout:[[:space:]]+600[[:space:]]' <<< "$cur_q" &&
          grep -q 'DPMS is Enabled' <<< "$cur_q"; then
          exit 0
        fi
        run_xset s 600 600 +dpms dpms 600 600 600
      fi
    '';
  };

  # 按供电状态非阻塞启停离电功耗统计与低电量息屏巡检：插电零常驻、零唤醒
  powerMonitorDispatch = pkgs.writeShellApplication {
    name = "power-monitor-dispatch";
    runtimeInputs = [ pkgs.systemd ];
    text = ''
      has_bat=0
      for b in /sys/class/power_supply/BAT*; do
        [ -d "$b" ] && { has_bat=1; break; }
      done
      [ "$has_bat" -eq 1 ] || exit 0
      ${acOnlineCheck}

      if [ "$online" -eq 1 ]; then
        systemctl --no-block stop power-profile.service ac-dpms.timer || true
      else
        systemctl --no-block start power-profile.service ac-dpms.timer || true
      fi
    '';
  };

  # 终端一键查阅离电功耗报告（最新报告 / 历史列表 / 指定序号 / 实时状态）
  powerReport = pkgs.writeShellApplication {
    name = "power-report";
    runtimeInputs = with pkgs; [
      coreutils
      python3
      systemd
    ];
    text = ''
      LOG_DIR="''${POWER_LOG_DIR:-$HOME/power-logs}"

      show_status() {
        local state bat_dir status cap p_w
        state=$(systemctl is-active power-profile.service 2>/dev/null || true)
        [ -n "$state" ] || state="inactive"
        bat_dir=""
        for b in /sys/class/power_supply/BAT*; do
          [ -d "$b" ] && { bat_dir="$b"; break; }
        done
        if [ -n "$bat_dir" ]; then
          status=$(cat "$bat_dir/status" 2>/dev/null || echo "Unknown")
          cap=$(cat "$bat_dir/capacity" 2>/dev/null || echo "?")
          p_w=$(python3 - "$bat_dir" <<'PY'
      import os, sys
      d = sys.argv[1]
      def ri(name):
          try:
              return int(open(os.path.join(d, name)).read().strip())
          except Exception:
              return None
      p = ri("power_now")
      if p is None:
          c, v = ri("current_now"), ri("voltage_now")
          p = abs(c * v) // 1_000_000 if (c is not None and v is not None) else None
      print(f"{p / 1e6:.2f}" if p is not None else "?")
      PY
      )
          printf 'Tracker: %s | Battery: %s %s%% (%s W) | Logs: %s\n' "$state" "$status" "$cap" "$p_w" "$LOG_DIR"
        else
          printf 'Tracker: %s | Logs: %s\n' "$state" "$LOG_DIR"
        fi
      }

      list_reports() {
        python3 - "$LOG_DIR" <<'PY'
      import glob, os, re, sys

      log_dir = sys.argv[1]
      files = sorted(glob.glob(os.path.join(log_dir, "power-report-*.md")), reverse=True)
      if not files:
          print(f"暂无离电报告（目录：{log_dir}）")
          sys.exit(0)

      print(f"{'#':>3}  {'日期时间':<19}  {'时长':<10}  {'均耗':<8}  {'Top 耗电应用'}")
      print("-" * 74)
      for idx, path in enumerate(files, 1):
          txt = open(path, encoding="utf-8", errors="ignore").read()
          m_time = re.search(r"起止时间\*\*：`([^`]+)`", txt)
          m_dur = re.search(r"(?:活跃使用|持续) \*\*([^*]+)\*\*", txt)
          m_w = re.search(r"电量差真实平均功率\*\* \| \*\*([^*]+)\*\*", txt) or re.search(r"采样平均功率\*\* \| \*\*([^*]+)\*\*", txt)
          m_top = re.search(r"\| 1 \| \*\*`([^`]+)`\*\* \| \*\*([^*]+)\*\*", txt)
          t_s = m_time.group(1) if m_time else os.path.basename(path)
          d_s = m_dur.group(1) if m_dur else "-"
          w_s = m_w.group(1) if m_w else "-"
          top_s = f"{m_top.group(1)} ({m_top.group(2)})" if m_top else "-"
          print(f"{idx:>3}  {t_s:<19}  {d_s:<10}  {w_s:<8}  {top_s}")
      PY
      }

      render_file() {
        local target="$1"
        if command -v bat >/dev/null 2>&1; then
          bat --paging=never --style=plain "$target"
        else
          cat "$target"
        fi
      }

      case "''${1:-}" in
        -h|--help)
          cat <<'EOF'
      用法: power-report [选项|序号]
        (无参数)       查看当前状态与最新一份离电功耗报告
        -l, --list     列出全部历史离电功耗报告
        -s, --status   仅查看后台记录器与电池实时状态
        <N>            查看倒数第 N 份历史报告（如 power-report 2）
      EOF
          ;;
        -s|--status)
          show_status
          ;;
        -l|--list)
          show_status
          echo ""
          list_reports
          ;;
        "")
          show_status
          echo ""
          if [ -f "$LOG_DIR/latest-report.md" ]; then
            render_file "$LOG_DIR/latest-report.md"
          else
            echo "暂无离电功耗报告（拔掉电源使用 2 分钟以上将自动生成，日志目录：$LOG_DIR）"
          fi
          ;;
        *)
          if [[ "$1" =~ ^[0-9]+$ ]] && [ "$1" -ge 1 ]; then
            target=$(python3 - "$LOG_DIR" "$1" <<'PY'
      import glob, os, sys
      files = sorted(glob.glob(os.path.join(sys.argv[1], "power-report-*.md")), reverse=True)
      idx = int(sys.argv[2]) - 1
      print(files[idx] if 0 <= idx < len(files) else "")
      PY
      )
            if [ -n "$target" ] && [ -f "$target" ]; then
              render_file "$target"
            else
              echo "未找到第 $1 份报告，可运行 power-report --list 查看全部序号。" >&2
              exit 1
            fi
          else
            echo "未知参数: $1（运行 power-report --help 查看用法）" >&2
            exit 1
          fi
          ;;
      esac
    '';
  };

  primaryUser = config.my.user;
  primaryUid = toString config.my.uid;
  primaryHome = config.users.users.${primaryUser}.home;
in
lib.mkIf config.my.hardware.isLaptop {
  services.upower.enable = true;

  # 仅覆盖电源键默认行为（systemd 默认 poweroff，合盖已默认 suspend）；挂起时由 xss-lock 联动 slock 锁屏
  services.logind.settings.Login = {
    HandlePowerKey = "suspend";
  };

  # 仅声明偏离 TLP 1.10.2 上游默认值的策略（其余如 SATA_LINKPWR / WIFI_PWR / USB_AUTOSUSPEND 等直接沿用上游默认）
  services.tlp = {
    enable = true;
    settings = {
      CPU_SCALING_GOVERNOR_ON_AC = "powersave";
      CPU_SCALING_GOVERNOR_ON_BAT = "powersave";
      # 插电也采用 balance_power，压低待机电压与发热（覆盖上游默认 balance_performance）
      CPU_ENERGY_PERF_POLICY_ON_AC = "balance_power";
      # 必须显式设 ON_AC = 1：TLP 在未配置时直接跳过，会导致离电后插回电源仍永久锁死 no_turbo=1
      CPU_BOOST_ON_AC = 1;
      # 离电禁睿频，消除瞬时爆热与掉电
      CPU_BOOST_ON_BAT = 0;

      PCIE_ASPM_ON_BAT = "powersupersave";
      # 插电也启用 PCIe Runtime PM 以降低空闲功耗（主机级豁免见 hosts/<host>/<host>.nix）
      RUNTIME_PM_ON_AC = "auto";
      # 插电关闭声卡省电超时，避免音频播放起止爆音（覆盖上游默认 1）
      SOUND_POWER_SAVE_ON_AC = 0;
    };
  };

  # 离电自动后台功耗统计服务（仅由 udev / 开机检查按需拉起，插电零常驻；root 权限用于读取 RAPL 芯片能耗）
  systemd.services.power-profile = {
    description = "Low-overhead battery power & top-app profiler";
    serviceConfig = {
      Type = "simple";
      Nice = 19;
      IOSchedulingClass = "idle";
      KillSignal = "SIGTERM";
      TimeoutStopSec = "8s";
      ExecStart = lib.concatStringsSep " " [
        "${pkgs.python3}/bin/python3"
        "${../scripts/power-profile.py}"
        "--interval 30"
        "--flush-interval 300"
        "--min-duration 120"
        "--stop-on-ac"
        "--out-dir ${primaryHome}/power-logs"
        "--owner ${primaryUser}"
        "--notify-user ${primaryUser}"
        "--notify-uid ${primaryUid}"
        "--notify-bin ${pkgs.libnotify}/bin/notify-send"
        "--runuser-bin ${pkgs.util-linux}/bin/runuser"
        "--pid-file /run/power-profile.pid"
      ];
    };
  };

  # 仅离电期间由 power-monitor-dispatch 启停的低电量息屏巡检（插电零常驻、零唤醒）
  systemd.services.ac-dpms = {
    description = "Sync X11 DPMS/screensaver policy with AC and battery level";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = lib.getExe acDpms;
    };
  };

  systemd.timers.ac-dpms = {
    description = "Check battery level every 60s while unplugged to restore DPMS below 20%";
    timerConfig = {
      OnActiveSec = "60s";
      OnUnitActiveSec = "60s";
      AccuracySec = "15s";
    };
  };

  # 电池直接开机时不会触发 udev 拔电变更，开机后同步检查一次供电状态
  systemd.services.power-profile-boot = {
    description = "Start battery power profiler and DPMS watcher when booted on battery";
    wantedBy = [ "multi-user.target" ];
    after = [ "local-fs.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = lib.getExe powerMonitorDispatch;
    };
  };

  environment.systemPackages = [ powerReport ];

  # X11 启动时按当前插拔电状态同步息屏策略（与插拔电 udev 规则保持一致）
  services.xserver.displayManager.startx.extraCommands =
    lib.mkIf config.services.xserver.displayManager.startx.enable ''
      ${lib.getExe acDpms}
    '';

  # 仅监听外部供电变更（排除 Battery 电量百分比心跳事件），零常驻进程
  services.udev.extraRules = ''
    ACTION=="change", SUBSYSTEM=="power_supply", ENV{POWER_SUPPLY_TYPE}=="Mains", RUN+="${lib.getExe acBacklight}", RUN+="${lib.getExe acDpms}", RUN+="${lib.getExe powerMonitorDispatch}"
    ACTION=="change", SUBSYSTEM=="power_supply", ENV{POWER_SUPPLY_TYPE}=="USB", ENV{POWER_SUPPLY_SCOPE}=="System", RUN+="${lib.getExe acBacklight}", RUN+="${lib.getExe acDpms}", RUN+="${lib.getExe powerMonitorDispatch}"
  '';
}
