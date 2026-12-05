# hosts/sv8/default.nix — Panasonic Let's Note CF-SV8 主机入口与功能开关
{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules
    ./sv8.nix
  ];

  networking.hostName = "sv8";
  system.stateVersion = "26.05";

  # 松下 ACPI 固件将主电池命名为 BAT1（通用默认 BAT0）
  my.hardware.batteryName = "BAT1";
  my.gaming.enable = true;
}
