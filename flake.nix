{
  description = "Panasonic Let's Note CF-SV8 NixOS Configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    { nixpkgs, ... }:
    {
      # 平台由各主机 hardware-configuration.nix 的 nixpkgs.hostPlatform 模块化声明
      nixosConfigurations.sv8 = nixpkgs.lib.nixosSystem {
        modules = [ ./hosts/sv8 ];
      };

      # 纯通用模块求值门禁，确保 modules/ 零本机硬件污染
      nixosConfigurations.template = nixpkgs.lib.nixosSystem {
        modules = [ ./hosts/template ];
      };

      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt;
    };
}
