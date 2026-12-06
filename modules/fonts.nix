# modules/fonts.nix — 系统字体、Latin/CJK 回退与 Fcitx5 中文输入法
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

  # 上游 fcitx5-with-addons 已自动内置 fcitx5-gtk、qt5/qt6 插件与 fcitx5-configtool，此处仅声明中文引擎、离线词库与皮肤
  # 保持 ignoreUserConfig = false（默认），系统级配置写入 /etc/xdg/fcitx5 供首次开箱即用，同时保留图形面板修改与 ~/.local/share/fcitx5 自造词持久化
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      addons = with pkgs; [
        qt6Packages.fcitx5-chinese-addons
        fcitx5-pinyin-zhwiki
        (catppuccin-fcitx5.override { withRoundedCorners = true; })
      ];

      settings = {
        globalOptions = {
          # DWM 已占用 Super+Space 切布局，统一使用 Ctrl+Space 切换中英，避免快捷键冲突
          "Hotkey/TriggerKeys"."0" = "Control+space";
          # 各窗口独立维护中英状态，避免从聊天切回终端/Neovim 时误带入中文状态
          Behavior = {
            ActiveByDefault = false;
            ShareInputState = "No";
          };
        };

        inputMethod = {
          "Groups/0" = {
            Name = "Default";
            "Default Layout" = "us";
            DefaultIM = "pinyin";
          };
          "Groups/0/Items/0" = {
            Name = "keyboard-us";
            Layout = "";
          };
          "Groups/0/Items/1" = {
            Name = "pinyin";
            Layout = "";
          };
          GroupOrder."0" = "Default";
        };

        addons = {
          classicui.globalSection = {
            # 与 Alacritty / Dunst (#89b4fa) 统一采用 Catppuccin Mocha Blue，并随 Xft.dpi / 外接屏自动缩放
            Theme = "catppuccin-mocha-blue";
            DarkTheme = "catppuccin-mocha-blue";
            Font = "Noto Sans CJK SC 11";
            "Vertical Candidate List" = false;
            PerScreenDPI = true;
          };

          pinyin.globalSection = {
            PageSize = 7;
            PreeditInApplication = true;
            EmojiEnabled = true;
            # 默认纯离线保证低延迟与隐私；需云拼音可在 fcitx5-configtool 中随时开启
            CloudPinyinEnabled = false;
          };
        };
      };
    };
  };

  # 补齐上游 fcitx5.nix 未设置的 SDL2 变量，使 Tauon 与游戏等 SDL 应用正常调用输入法
  environment.variables.SDL_IM_MODULE = "fcitx";
}
