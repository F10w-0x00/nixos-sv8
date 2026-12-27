# hosts/template/default.nix — 新机接入模板（默认通用/台式机基线，兼作 modules/ 零本机污染求值门禁）
{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules
    # 本机专有硬件配置新建 ./<hostname>.nix 后在此导入（H0 隔离原则）
  ];

  networking.hostName = "template";
  system.stateVersion = "26.05";

  # 若为笔记本，取消注释以下一行即可开启 TLP、自动背光/息屏、离电功耗统计与顶栏电池（默认 BAT0）
  # my.hardware.isLaptop = true;

  # 若为高分屏（如 4K 2x 或 1.5x），取消注释并设置目标 DPI（Dunst 偏移与光标尺寸将自动适配）
  # services.xserver.dpi = 192;
}
