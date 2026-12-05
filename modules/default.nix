# modules/default.nix — 通用系统模块统一入口（硬件无关）
{ ... }:

{
  imports = [
    ./options.nix
    ./base.nix
    ./dev.nix
    ./terminal.nix
    ./neovim.nix
    ./graphics.nix
    ./input.nix
    ./peripherals.nix
    ./power.nix
    ./desktop-dwm.nix
    ./fonts.nix
    ./services.nix
    ./apps.nix
    ./appearance.nix
    ./virtualisation.nix
  ];
}
