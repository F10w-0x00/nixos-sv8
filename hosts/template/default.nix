# hosts/template/default.nix — 新机接入模板（兼作 modules/ 硬件隔离求值门禁）
{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules
    # 本机专有硬件配置新建 ./<hostname>.nix 后在此导入（H0 隔离原则）
  ];

  networking.hostName = "template";
  system.stateVersion = "26.05";
}
