# 通用电源管理、TLP 能效调度与插拔电源背光联动
{ lib, pkgs, ... }:

let
  # 聚合判断所有外部电源（桶口 Mains 与系统级 USB-C PD），离电时仅在当前亮度高于 65% 时下调（暗光防反亮）
  acBacklight = pkgs.writeShellApplication {
    name = "ac-backlight";
    runtimeInputs = [ pkgs.brightnessctl ];
    text = ''
      compgen -G "/sys/class/backlight/*" >/dev/null || exit 0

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
in
{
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

  # 仅监听外部供电变更（排除 Battery 电量百分比心跳事件），零常驻进程
  services.udev.extraRules = ''
    ACTION=="change", SUBSYSTEM=="power_supply", ENV{POWER_SUPPLY_TYPE}=="Mains", RUN+="${lib.getExe acBacklight}"
    ACTION=="change", SUBSYSTEM=="power_supply", ENV{POWER_SUPPLY_TYPE}=="USB", ENV{POWER_SUPPLY_SCOPE}=="System", RUN+="${lib.getExe acBacklight}"
  '';
}
