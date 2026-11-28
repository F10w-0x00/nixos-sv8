# modules/input.nix — 键盘与通用输入配置
# 包含：标准美式键盘布局、控制台键位映射与输入设备冲突过滤
{ ... }:

{
  # ── 1. 键盘布局 (标准美式 US) ────────────────
  services.xserver.xkb = {
    layout = "us";
    variant = "";
    options = "";
  };

  console.keyMap = "us";
}
