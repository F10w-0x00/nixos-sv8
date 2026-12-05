# modules/fonts.nix — 系统字体与 Latin 优先 / CJK 回退配置（本机有意不启用本地输入法）
{ pkgs, ... }:

{
  fonts = {
    packages = with pkgs; [
      nerd-fonts.jetbrains-mono
      noto-fonts # 提供拉丁 Sans/Serif，避免英文标点回落至 CJK 全角字形
      noto-fonts-cjk-sans
      noto-fonts-cjk-serif
      noto-fonts-color-emoji
      liberation_ttf # Office / 网页度量兼容字体（Arial / Times New Roman / Courier New）
      carlito # Calibri 度量兼容字体，防 Word 重排
      caladea # Cambria 度量兼容字体，防 Word 重排
    ];

    fontconfig.defaultFonts = {
      sansSerif = [
        "Noto Sans"
        "Noto Sans CJK SC"
      ];
      serif = [
        "Noto Serif"
        "Noto Serif CJK SC"
      ];
      monospace = [
        "JetBrainsMono Nerd Font"
        "Noto Sans Mono CJK SC"
      ];
    };
  };
}
