{
  description = "Personal Multi-Host NixOS Configuration (DWM + Neovim)";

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

      # 纯通用无本机污染基线门禁（同时作为新主机接入模板）
      nixosConfigurations.template = nixpkgs.lib.nixosSystem {
        modules = [ ./hosts/template ];
      };

      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt;
    };
}
