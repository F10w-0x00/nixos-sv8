# modules/terminal.nix — 现代化轻量终端与 Shell 体验
# 包含：声明式 Bash 补全与历史优化、Starship 极速提示符、fzf / zoxide 与 Rust 现代 CLI 套件
{ pkgs, ... }:

{
  # ── 1. Bash 交互手感与实用别名 ────────────────
  programs.bash = {
    completion.enable = true;

    shellAliases = {
      ls = "eza --icons --group-directories-first";
      ll = "eza -la --icons --group-directories-first";
      la = "eza -a --icons --group-directories-first";
      lt = "eza --tree --level=2 --icons";
      cat = "bat --paging=never";
      rebuild = "sudo nixos-rebuild switch --flake ~/nixos-config#$(hostname)";
      # 回收站快捷管理（替代手动 rm -rf ~/.local/share/Trash）
      tp = "trash-put";
      tl = "trash-list";
      tu = "trash-restore";
      te = "trash-empty";
    };

    interactiveShellInit = ''
      # 历史记录去重与扩充
      export HISTCONTROL=ignoreboth:erasedups
      export HISTSIZE=10000
      export HISTFILESIZE=20000
      shopt -s histappend checkwinsize

      # 仅在交互式终端绑定 Readline 手感增强（Tab 忽略大小写 + 上下键按前缀搜历史）
      if [[ $- == *i* ]]; then
        bind 'set completion-ignore-case on'
        bind 'set show-all-if-ambiguous on'
        bind '"\e[A": history-search-backward'
        bind '"\e[B": history-search-forward'
      fi
    '';
  };

  # ── 2. Starship 极速提示符 (Catppuccin 简洁风) ──
  programs.starship = {
    enable = true;
    settings = {
      add_newline = false;
      format = "$directory$git_branch$git_status$python$nix_shell$cmd_duration$character";

      directory = {
        truncation_length = 3;
        style = "bold #89b4fa";
      };
      git_branch = {
        symbol = " ";
        style = "bold #cba6f7";
      };
      git_status = {
        style = "bold #f38ba8";
      };
      python = {
        symbol = " ";
        style = "bold #f9e2af";
      };
      nix_shell = {
        symbol = " ";
        style = "bold #94e2d5";
      };
      cmd_duration = {
        min_time = 2000;
        style = "bold #fab387";
      };
      character = {
        success_symbol = "[❯](bold #a6e3a1) ";
        error_symbol = "[❯](bold #f38ba8) ";
      };
    };
  };

  # ── 3. fzf 模糊搜索 (Ctrl+R / Ctrl+T) 与 zoxide 智能跳转 ──
  programs.fzf = {
    fuzzyCompletion = true;
    keybindings = true;
  };

  programs.zoxide = {
    enable = true;
    enableBashIntegration = true;
  };

  # ── 4. Rust 现代 CLI 效率套件 ─────────────────
  environment.systemPackages = with pkgs; [
    alacritty
    fzf
    ripgrep # rg: 极速递归全文搜索
    fd      # fd: 极速文件查找
    bat       # bat: 语法高亮版 cat
    eza       # eza: 带 Nerd Font 图标的现代 ls
    trash-cli # 命令行安全回收站管理 (tp/tl/tu/te)
  ];

  # ── 5. 回收站自动定期清理（每周清理 14 天前旧垃圾，保留 14 天后悔药） ──
  systemd.user.services.trash-clean = {
    description = "Clean Trash items older than 14 days";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.trash-cli}/bin/trash-empty 14";
    };
  };

  systemd.user.timers.trash-clean = {
    description = "Weekly Trash cleanup timer";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "weekly";
      Persistent = true;
    };
  };
}
