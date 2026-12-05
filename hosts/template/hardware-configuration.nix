# hosts/template/hardware-configuration.nix — 占位硬件配置（部署新机时用 nixos-generate-config 覆盖）
{ lib, ... }:

{
  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "ext4";
  };

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
}
