# modules/dev.nix — 开发工具链与运行时环境
{ pkgs, ... }:

{
  # 支持直接运行未针对 Nix 打包的动态链接二进制；上游 nix-ld.nix 默认已包含 stdenv.cc.cc/zlib/openssl/curl 等基础库
  programs.nix-ld.enable = true;

  programs.git.enable = true;

  # 上游 direnv.nix 默认开启 nix-direnv 集成
  programs.direnv.enable = true;

  # 统一 OpenJDK 25 与全局 JAVA_HOME，与 Maven / Gradle 9 / Neovim jdtls 共用单一 JDK 闭包
  programs.java = {
    enable = true;
    package = pkgs.jdk25;
  };

  environment.systemPackages = with pkgs; [
    gcc
    gdb
    gnumake
    cmake
    cargo
    rustc
    clippy # Neovim rust_analyzer 配置 check.command = "clippy" 必需
    python3
    uv
    ruff
    go
    (maven.override { jdk_headless = jdk25; }) # 对齐 programs.java，避免拉入第二份 JDK
    gradle_9
    nodejs
    pnpm
    typescript
    tsx
  ];
}
