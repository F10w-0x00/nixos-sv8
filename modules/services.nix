# modules/services.nix — 系统守护进程与硬件服务
{ lib, pkgs, ... }:

{
  networking.networkmanager.enable = true;

  hardware.bluetooth.enable = lib.mkDefault true;

  # rtkit 授予音频线程实时调度权限，防止 PipeWire 爆音
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };

  # fwupd 保持上游默认关闭：开机常驻扫描实测耗时 ~10.5s 且老机型无 LVFS 固件，按需 nix run nixpkgs#fwupd

  # xdg-desktop-portal >= 1.17 要求显式声明默认后端，否则触发构建警告
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config.common.default = "gtk";
  };

  services.udisks2.enable = true;

  # D-Bus 按需激活：为 Thunar 提供图形回收站（与 trash-cli 共用 ~/.local/share/Trash）、侧栏挂载与图片/PDF 缩略图
  services.gvfs.enable = true;
  services.tumbler.enable = true;

  # ── 5. 网络代理 (Clash Verge Rev，常驻系统代理服务) ────────
  # 以 root systemd 服务模式安全托管 TUN 模式与透明代理
  # programs.clash-verge = {
  #  enable = true;
  #  package = pkgs.symlinkJoin {
  #   name = "clash-verge-rev";
  #    paths = [ pkgs.clash-verge-rev ];
  #    nativeBuildInputs = [ pkgs.makeWrapper ];
  #    postBuild = ''
  #      wrapProgram $out/bin/clash-verge \
  #        --set WEBKIT_DISABLE_DMABUF_RENDERER 1
  #    '';
  #  };
  #  tunMode = false; # 禁用 GUI setcap 包装，避免触发 AT_SECURE 导致 WebKitGTK 沙盒白屏
  #  serviceMode = true; # 由 root systemd 服务安全托管 TUN 模式
  # };

  # 仅允许公钥认证（收紧上游 PermitRootLogin/PasswordAuthentication/KbdInteractiveAuthentication 默认值）
  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
    };
  };
}
