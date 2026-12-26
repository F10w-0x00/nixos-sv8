# modules/terminal.nix — 终端模拟器、Bash 交互增强与现代 CLI 套件
{ pkgs, ... }:

{
  programs.bash = {
    shellAliases = {
      ls = "eza --icons --group-directories-first";
      ll = "eza -la --icons --group-directories-first";
      la = "eza -a --icons --group-directories-first";
      lt = "eza --tree --level=2 --icons";
      cat = "bat --paging=never";
      rebuild = "sudo nixos-rebuild switch --flake ~/nixos-config#$(hostname)";
      tp = "trash-put";
      tl = "trash-list";
      tu = "trash-restore";
      te = "trash-empty";
    };

    # 上游 bash.nix 已用 [ -n "$PS1" ] 包裹 interactiveShellInit，无需重复判断交互式；
    # checkwinsize 在 NixOS /etc/bashrc 中默认未启用，须显式开启避免 DWM 平铺缩放后行宽错乱
    interactiveShellInit = ''
      export HISTCONTROL=ignoreboth:erasedups
      export HISTSIZE=10000
      export HISTFILESIZE=20000
      shopt -s histappend checkwinsize

      bind 'set completion-ignore-case on'
      bind 'set show-all-if-ambiguous on'
      bind '"\e[A": history-search-backward'
      bind '"\e[B": history-search-forward'

      if [[ "''${TERM:-}" == "alacritty" && -z "''${_FASTFETCH_SHOWN:-}''${NVIM:-}''${VSCODE_INJECTION:-}''${SSH_CONNECTION:-}''${IN_NIX_SHELL:-}" ]] && command -v fastfetch >/dev/null; then
        export _FASTFETCH_SHOWN=1
        fastfetch
      fi
    '';
  };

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

  # 上游 programs.fzf 开启后会自动将 pkgs.fzf 注入 systemPackages
  programs.fzf = {
    fuzzyCompletion = true;
    keybindings = true;
  };

  programs.zoxide.enable = true;

  environment.systemPackages = with pkgs; [
    alacritty
    ripgrep
    fd
    bat
    eza
    trash-cli
  ];

  # 每周清理 14 天前回收站旧文件，兼顾误删后悔药与 SSD 空间回收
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
