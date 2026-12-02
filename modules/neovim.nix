# modules/neovim.nix — 声明式专业 Neovim IDE 环境
# 包含：Catppuccin Mocha 主题、全预编译 Treesitter、Blink.cmp、全栈 LSP、Conform 格式化、Git 与现代导航
# 所有插件与语言服务器均由 Nix 预构建注入，零 Mason 报错、离线秒开、跨主机 100% 可复现
{ pkgs, ... }:

let
  # 将仓库 dotfiles/nvim/lua 打包为标准 Vim 运行时包，随系统声明式生效（无需手动建软链）
  nvimUserConfig = pkgs.runCommandLocal "nvim-user-config" { } ''
    mkdir -p $out
    cp -r ${../dotfiles/nvim}/lua $out/lua
  '';

  # 预编译常用 38 门语言 Treesitter 语法与高亮查询（零运行时编译）
  treesitterWithGrammars = pkgs.vimPlugins.nvim-treesitter.withPlugins (
    p:
    with p;
    [
      bash
      c
      cmake
      comment
      cpp
      css
      diff
      dockerfile
      git_config
      gitcommit
      gitignore
      go
      gomod
      gosum
      gowork
      html
      java
      javadoc
      javascript
      json
      lua
      luadoc
      make
      markdown
      markdown_inline
      nix
      python
      query
      regex
      rust
      sql
      toml
      tsx
      typescript
      vim
      vimdoc
      xml
      yaml
    ]
  );
in
{
  # ── 1. Neovim 主程序与声明式插件栈 ─────────────
  programs.neovim = {
    enable = true;
    defaultEditor = true; # 设为全局默认 EDITOR=nvim
    viAlias = false;      # 保留原生 vim 作为独立轻量救援编辑器
    vimAlias = false;

    configure = {
      customLuaRC = builtins.readFile ../dotfiles/nvim/init.lua;

      packages.myVimPackage = with pkgs.vimPlugins; {
        start = [
          nvimUserConfig

          # 主题与界面
          catppuccin-nvim
          nvim-web-devicons
          snacks-nvim
          lualine-nvim
          bufferline-nvim
          which-key-nvim
          render-markdown-nvim
          live-preview-nvim
          nvim-colorizer-lua

          # 文件浏览、搜索、跳转与会话
          plenary-nvim
          nui-nvim
          neo-tree-nvim
          oil-nvim
          telescope-nvim
          telescope-fzf-native-nvim
          flash-nvim
          aerial-nvim
          persistence-nvim

          # 语法树与结构导航
          treesitterWithGrammars
          nvim-treesitter-context
          nvim-treesitter-textobjects

          # 极速补全、代码片段与 LSP
          blink-cmp
          friendly-snippets
          nvim-lspconfig
          lazydev-nvim
          trouble-nvim

          # 格式化、Git 与编辑增强
          conform-nvim
          gitsigns-nvim
          diffview-nvim
          nvim-autopairs
          nvim-surround
          todo-comments-nvim
        ];
      };
    };
  };

  # ── 2. 配套 LSP 语言服务器、格式化器与 Git TUI ──
  # (ripgrep / fd / ruff / gcc / rustc / cargo / go / jdk25 / nodejs / typescript / xclip 已由 base/terminal/desktop 模块提供)
  environment.systemPackages = with pkgs; [
    # C / C++
    clang-tools # clangd (LSP) + clang-format

    # Rust
    rust-analyzer
    rustfmt

    # Python (搭配 base.nix 中的 ruff)
    basedpyright

    # Go (搭配 base.nix 中的 go)
    gopls
    gofumpt

    # Java (与 base.nix 的 programs.java / Maven / Gradle 9 共用 jdk25)
    jdt-language-server

    # TypeScript / JavaScript (搭配 base.nix 中的 nodejs / typescript / pnpm / tsx)
    typescript-language-server

    # Nix (编辑本仓库 nixos-config 专用)
    nil
    nixfmt

    # Lua (编辑 Neovim 配置专用)
    lua-language-server
    stylua

    # Shell / Bash (编辑 scripts/dwm/*.sh 专用)
    bash-language-server
    shfmt
    shellcheck

    # Markdown (Obsidian 风格 Rust PKM LSP，支持双链/标题补全/跨文档跳转)
    markdown-oxide

    # CMake / Docker / SQL
    neocmakelsp
    dockerfile-language-server
    sqls

    # 通用配置文件与前端格式
    taplo                        # TOML LSP + 格式化
    yaml-language-server         # YAML LSP
    vscode-langservers-extracted # JSON / HTML / CSS LSP
    prettier                     # JSON / YAML / Markdown / Web 格式化

    # 终端 Git 专业图形界面（可在 Neovim 内按 <leader>gg 浮窗呼出）
    lazygit
  ];
}
