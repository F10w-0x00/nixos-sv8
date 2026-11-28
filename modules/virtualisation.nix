# modules/virtualisation.nix — 硬件虚拟化支持 (KVM + Libvirt + Virt-Manager)
# 提供硬件级虚拟化加速、UEFI 固件、虚拟 TPM 2.0、Virt-Manager 图形管理器与 VirtIO 驱动
{ lib, pkgs, ... }:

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
  users.users.flynn.extraGroups = [
    "libvirtd"
  ];

  # ── 5. 虚拟化配套客户端工具 ────────────────────────
  environment.systemPackages = with pkgs; [
    virt-viewer # SPICE / VNC 客户端
    spice # SPICE 协议核心
    spice-gtk # GTK SPICE 客户端支持库
    virtio-win # Windows VirtIO 驱动解压目录
    # 提供直接可挂载的 virtio-win.iso 软链接，位于 /run/current-system/sw/share/virtio-win/virtio-win.iso
    (runCommand "virtio-win-iso" { } ''
      mkdir -p $out/share/virtio-win
      ln -s ${pkgs.virtio-win.src} $out/share/virtio-win/virtio-win.iso
    '')
  ];
}
