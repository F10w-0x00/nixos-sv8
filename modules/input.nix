# modules/input.nix — 键盘与通用输入配置
# 包含：标准美式键盘布局、控制台键位映射与输入设备冲突过滤
{ ... }:

{
  # ── 1. 键盘布局与响应手感 (标准美式 US + 高速连发) ──
  services.xserver = {
    xkb = {
      layout = "us";
      variant = "";
      options = "";
    };
    # 优化键盘连发延迟与速率（替代 Xorg 默认偏慢的 660ms / 25Hz；对所有内置与热插拔外接键盘生效）
    autoRepeatDelay = 250;    # 按住 250ms 即启动连发
    autoRepeatInterval = 25;  # 每 25ms 触发一次（40 次/秒），显著提升 Neovim jk 与终端移动手感
  };

  console.keyMap = "us";
}
