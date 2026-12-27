# hosts/sv8/default.nix — Panasonic Let's Note CF-SV8 主机入口与形态声明
{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules
    ./sv8.nix
  ];

  networking.hostName = "sv8";
  system.stateVersion = "26.05";

  my.hardware = {
    isLaptop = true;
    # 松下 ACPI 固件将主电池命名为 BAT1（通用默认 BAT0）
    batteryName = "BAT1";
  };
}
