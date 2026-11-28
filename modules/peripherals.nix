# modules/peripherals.nix — 个人随身外设适配（2.4G 无线鼠标接收器）
# 独立于主机硬件层，换机插同一只外设时仍可复用；不需要时可在 modules/default.nix 移除
{ ... }:

{
  # ── 1. 2.4G 鼠标接收器防休眠（TLP 统一托管，避免与手写 udev 规则重复） ──
  services.tlp.settings = {
    USB_DENYLIST = "3151:3020"; # 锁定 2.4G 鼠标接收器，防止休眠丢帧
  };

  # ── 2. X11 输入设备冲突过滤 ──────────────────
  # 屏蔽 2.4G 接收器附带的多媒体通道被 evdev 误判为第二鼠标，消除双指针焦点争抢导致的瞬间停滞
  services.xserver.extraConfig = ''
    Section "InputClass"
      Identifier "YICHIP Consumer Control Ignore Pointer"
      MatchProduct "YICHIP 2.4G Receiver Consumer Control"
      Option "Ignore" "on"
    EndSection
  '';
}
