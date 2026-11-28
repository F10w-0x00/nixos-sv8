# modules/power.nix — 通用电源管理与能效调度
# 包含：UPower 监控、logind 电源事件响应与 TLP 软硬件级节能策略
{ pkgs, ... }:

let
  # ── EPP 能效与调频策略 ────────────────────────
  # CPU 调频标准：governor 采用 powersave，由 EPP 动态调谐响应与功耗
  governorOnAc = "powersave";
  governorOnBat = "powersave";

  # 插电与离电均采用 balance_power 均衡节能偏置：
  # 消除待机高电压与无谓高频冲顶，整机待机功耗降低约 0.5W~1.5W，彻底压低待机发热
  eppOnAc = "balance_power";
  eppOnBat = "balance_power";
in
{
  # ── 1. 电源状态与盒盖/按键事件 ───────────────
  services.upower.enable = true;

  # 合盖与轻按电源键统一执行挂起睡眠（由 xss-lock 自动联动 slock 锁屏）
  services.logind.settings.Login = {
    HandleLidSwitch = "suspend";
    HandleLidSwitchExternalPower = "suspend";
    HandlePowerKey = "suspend";
  };

  # ── 2. TLP 能效调度与硬件级节能 ──────────────
  services.tlp = {
    enable = true;
    settings = {
      # CPU 调频与 EPP 能效策略
      CPU_SCALING_GOVERNOR_ON_AC = governorOnAc;
      CPU_SCALING_GOVERNOR_ON_BAT = governorOnBat;
      CPU_ENERGY_PERF_POLICY_ON_AC = eppOnAc;
      CPU_ENERGY_PERF_POLICY_ON_BAT = eppOnBat;
      CPU_BOOST_ON_BAT = 0; # 离电禁用睿频，消除网页脚本引发的瞬时爆热与掉电

      # PCIe / SATA 运行时电源管理
      PCIE_ASPM_ON_AC = "default";
      PCIE_ASPM_ON_BAT = "powersupersave";
      RUNTIME_PM_ON_AC = "auto";
      RUNTIME_PM_ON_BAT = "auto";
      SATA_LINKPWR_ON_BAT = "med_power_with_dipm"; # SATA SSD 安全节能档位

      # Wi-Fi 节能模式
      WIFI_PWR_ON_AC = "off";
      WIFI_PWR_ON_BAT = "on";

      # 声卡省电超时（秒）
      SOUND_POWER_SAVE_ON_AC = 0;
      SOUND_POWER_SAVE_ON_BAT = 1;

      # 开启全局 USB 自动休眠（特定外设白名单见 modules/peripherals.nix）
      USB_AUTOSUSPEND = 1;
    };
  };

  # ── 3. 插拔电源自动背光调节（零常驻进程，内核 udev 事件直触） ──
  # 拔电自动降至 65% 显著延长续航，插电自动恢复 100%；随时可用 Fn+F1/F2 手动覆盖
  services.udev.extraRules = ''
    ACTION=="change", SUBSYSTEM=="power_supply", ENV{POWER_SUPPLY_TYPE}=="Mains", ENV{POWER_SUPPLY_ONLINE}=="0", RUN+="${pkgs.brightnessctl}/bin/brightnessctl -q set 65%%"
    ACTION=="change", SUBSYSTEM=="power_supply", ENV{POWER_SUPPLY_TYPE}=="Mains", ENV{POWER_SUPPLY_ONLINE}=="1", RUN+="${pkgs.brightnessctl}/bin/brightnessctl -q set 100%%"
  '';
}
