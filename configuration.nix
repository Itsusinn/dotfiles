{ pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./system/boot.nix
    ./system/desktop.nix
    ./system/gaming.nix
    ./system/network.nix
  ];

  system.stateVersion = "26.05";
  time.timeZone = "Asia/Shanghai";

  nix = {
    settings = {
      auto-optimise-store = true;
      experimental-features = [ "nix-command" "flakes" ];
      extra-substituters = [
        "https://cache.lantian.pub/lantian"
        "https://cache.numtide.com"
      ];
      extra-trusted-public-keys = [
        "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      ];
    };
  };

  sops = {
    defaultSopsFile = ./secrets.yaml;
    age.keyFile = "/var/lib/sops-nix/key.txt";
  };

  users.users.ihsin = {
    isNormalUser = true;
    shell = pkgs.nushell;
    description = "iHsin";
    extraGroups = [ "networkmanager" "wheel" "gamemode" ];
    # 固定 rootless Podman 已使用的映射，保留现有容器文件的属主。
    subUidRanges = [ { startUid = 100000; count = 65536; } ];
    subGidRanges = [ { startGid = 100000; count = 65536; } ];
  };

  programs.gnupg.agent = {
    enable = true;
    settings = {
      # 签名后刷新空闲计时，最长缓存一天。
      default-cache-ttl = 8 * 60 * 60;
      max-cache-ttl = 24 * 60 * 60;
    };
  };

  # 允许 Pinentry 在 KDE 下显示“保存到密码管理器”选项。
  systemd.user.services.gpg-agent.environment.PINENTRY_KDE_USE_WALLET = "1";

  programs.neovim = {
    enable = true;
    defaultEditor = true;
  };
  nixpkgs.config.allowUnfree = true;
  nixpkgs.config.android_sdk.accept_license = true;
  environment.systemPackages = with pkgs; [
    git
    neovim
    wget
    just
    sbctl # security boot
    age # sops-nix 需要
    sops # 用于编辑加密文件
  ];
  environment.variables.EDITOR = "nvim";
  # GameMode 通过 pkexec 调整 CPU governor 时会检查登录 shell 是否在 /etc/shells。
  environment.shells = [ pkgs.nushell ];

  # 根文件系统是 tmpfs，磁盘 swapfile 必须放在 nvme1n1p2 的 /var 下。
  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 32 * 1024;
    }
  ];
  # 用 zswap 压缩缓存替代 zram：zram 与 zswap 同时启用会双重压缩，模块会断言冲突。
  boot.zswap = {
    enable = true;
    compressor = "zstd";
    maxPoolPercent = 20;
    shrinkerEnabled = true;
  };
  # 内存压力持续时杀掉最耗内存的 cgroup，避免整机抖动到桌面卡死。
  systemd.oomd = {
    enable = true;
    enableRootSlice = true;
    enableUserSlices = true;
    settings.OOM = {
      DefaultMemoryPressureLimit = "60%";
      DefaultMemoryPressureDurationSec = "20s";
      SwapUsedLimit = "90%";
    };
  };
  systemd.slices."-".sliceConfig = {
    ManagedOOMMemoryPressureLimit = "60%";
    ManagedOOMSwap = "kill";
  };
  systemd.slices."user".sliceConfig = {
    ManagedOOMMemoryPressureLimit = "60%";
    ManagedOOMSwap = "kill";
  };
  virtualisation.podman.enable = true;
}
