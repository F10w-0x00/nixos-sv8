# modules/virtualisation.nix — 硬件虚拟化支持 (KVM + Libvirt + Virt-Manager)
# 提供硬件级虚拟化加速、UEFI 固件、虚拟 TPM 2.0 与 Virt-Manager 图形管理器
{ config, lib, pkgs, ... }:

{
  # ── 1. Libvirt 与 QEMU / KVM 守护进程（按需 Socket 激活，不拖慢开机） ──
  virtualisation.libvirtd = {
    enable = true;
    onBoot = "ignore";
    qemu = {
      package = pkgs.qemu_kvm; # 使用轻量级 KVM 专用构建（仅保留 x86/KVM，节省磁盘与带宽）
      swtpm.enable = true; # 启用虚拟 TPM 2.0 (swtpm)，支持 Windows 10/11 安全特性
    };
  };

  # 取消开机常驻拉起，改为由 libvirtd.socket 在使用 virsh / virt-manager 时按需启动
  systemd.services.libvirtd.wantedBy = lib.mkForce [ ];

  # ── 2. Virt-Manager 图形管理器（dconf 已在 appearance.nix 启用） ──
  programs.virt-manager.enable = true;

  # ── 3. SPICE USB 重定向支持 ─────────────────────────
  virtualisation.spiceUSBRedirection.enable = true;

  # ── 4. 用户组权限 ──────────────────────────────────
  # 赋予主用户管理虚拟机权限（免 sudo 启动与管理 KVM 虚拟机）
  users.users.${config.my.user}.extraGroups = [
    "libvirtd"
  ];

  # ── 5. 虚拟化配套客户端工具 ────────────────────────
  # 注：不常驻预装 virtio-win（每次上游更新会拉取 ~840MB ISO 并解压 1.5GB）；
  # 重装 Windows VM 时按需执行 `nix build --no-link --print-out-paths nixpkgs#virtio-win.src` 获取即可
  environment.systemPackages = with pkgs; [
    virt-viewer # SPICE / VNC 客户端
    spice # SPICE 协议核心
    spice-gtk # GTK SPICE 客户端支持库
  ];
}
