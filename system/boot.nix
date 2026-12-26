{ lib, pkgs, ... }:

let
  mediaDir = "/run/media/ihsin";
  steamDiskUuid = "293423CBF3A8CFE1";
  steamMount = "${mediaDir}/${steamDiskUuid}";
in
{
  boot.kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest-lto-zen4;

  # Linux 7.1 起以 ntfs 提供 NTFS Plus，覆盖硬件扫描生成的 ntfs-3g。
  fileSystems."/home/ihsin/drive" = {
    fsType = lib.mkForce "ntfs";
    # Plasma 首次访问会触发自动挂载，完整 NTFS 检查会阻塞桌面启动。
    # 不在挂载前自动 fsck，需要时卸载后手动检查，或在 Windows 中运行 chkdsk。
    noCheck = true;
  };

  # Windows D: 盘（Steam 游戏库），挂载路径与 udisks 的默认路径保持一致。
  fileSystems.${steamMount} = {
    device = "/dev/disk/by-uuid/${steamDiskUuid}";
    fsType = "ntfs";
    options = [
      "x-systemd.automount"
      "noauto"
      "x-systemd.idle-timeout=10"
      "uid=1000"
      "gid=100"
    ];
    noCheck = true;
  };

  systemd.tmpfiles.rules = [
    "d ${mediaDir} 0755 ihsin users -"
    "d ${steamMount} 0755 ihsin users -"
  ];

  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.limine = {
    enable = true;
    secureBoot.enable = true;
    # 仅限制 EFI 分区中的启动菜单项，系统代保留时间由 just clean 管理。
    maxGenerations = 3;
    extraEntries = ''
      /Windows
        protocol: efi
        path: guid(398f9bc2-396b-4c68-ad96-773ceab84002):/EFI/Microsoft/Boot/bootmgfw.efi
    '';
    style = {
      wallpapers = [ ];
      interface = {
        resolution = "2560x1440";
        helpHidden = true;
        branding = "blackbox";
      };
    };
  };

  services.fstrim = {
    enable = true;
    interval = "weekly";
  };
}
