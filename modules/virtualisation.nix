# KVM / Libvirt / Virt-Manager 按需虚拟化（ADR-12）
{
  config,
  lib,
  pkgs,
  ...
}:

{
  virtualisation.libvirtd = {
    enable = true;
    # ADR-12: 上游默认 onBoot = "start"，改为 ignore 避免开机启动守护进程
    onBoot = "ignore";
    qemu = {
      # 仅保留 x86/KVM 构建，避免拉取全架构 qemu
      package = pkgs.qemu_kvm;
      swtpm.enable = true; # 为 Windows 10/11 VM 提供虚拟 TPM 2.0
    };
  };

  # ADR-12: 覆盖上游 wantedBy = [ "multi-user.target" ]，改由 libvirtd.socket 按需拉起
  systemd.services.libvirtd.wantedBy = lib.mkForce [ ];

  # 禁用 libvirt-guests：其关机钩子会执行 virsh 探测并在无 VM 运行时反向触发 libvirtd.socket 激活（运行中 VM 由用户手动关机）
  systemd.services.libvirt-guests.enable = false;

  programs.virt-manager.enable = true;
  virtualisation.spiceUSBRedirection.enable = true;

  users.users.${config.my.user}.extraGroups = [
    "libvirtd"
  ];

  # ADR-12: 不常驻预装 virtio-win（~1.5GB），重装 Windows VM 时按需 `nix build --no-link --print-out-paths nixpkgs#virtio-win.src`
  environment.systemPackages = [ pkgs.virt-viewer ];
}
