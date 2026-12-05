# 个人随身外设适配（YICHIP 2.4G 无线鼠标接收器，ADR-06）
{ ... }:

{
  # 显式排除 2.4G 鼠标接收器免于 USB 自动休眠
  services.tlp.settings = {
    USB_DENYLIST = [ "3151:3020" ];
  };

  # ADR-06: 接收器副接口 (/dev/input/event4) 上报 REL_HWHEEL/ABS_VOLUME 轴，在 Xorg 中忽略以防幽灵指针输入
  services.xserver.extraConfig = ''
    Section "InputClass"
      Identifier "YICHIP Consumer Control Ignore Pointer"
      MatchProduct "YICHIP 2.4G Receiver Consumer Control"
      Option "Ignore" "on"
    EndSection
  '';
}
