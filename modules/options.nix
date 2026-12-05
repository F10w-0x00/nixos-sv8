# modules/options.nix — 跨模块共享的主机与用户契约 (my.*)
{ lib, ... }:

{
  options.my = {
    user = lib.mkOption {
      type = lib.types.str;
      default = "flynn";
      description = "主用户账号名，统一供系统用户、自动登录与用户组声明复用";
    };

    uid = lib.mkOption {
      type = lib.types.int;
      default = 1000;
      description = "主用户固定 UID，保证 XDG_RUNTIME_DIR 与状态栏缓存路径确定性";
    };

    hardware.batteryName = lib.mkOption {
      type = lib.types.str;
      default = "BAT0";
      description = "ACPI 电池节点名称，注入 slstatus 模板";
    };

    gaming.enable = lib.mkEnableOption "Steam 原生游戏运行环境";
  };
}
