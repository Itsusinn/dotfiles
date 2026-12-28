{ lib, pkgs, ... }:

let
  memoryPressureLimit = "60%";
in
{
  imports = [
    ./hardware-configuration.nix
    ./system/ai.nix
    ./system/boot.nix
    ./system/desktop.nix
    ./system/gaming.nix
    ./system/network.nix
  ];

  system.stateVersion = "26.05";
  time.timeZone = "Asia/Shanghai";

  nix.settings = {
    auto-optimise-store = true;
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    extra-substituters = [
      "https://cache.lantian.pub/lantian"
      "https://cache.numtide.com"
      "https://fork-git-flake.cachix.org"
    ];
    extra-trusted-public-keys = [
      "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      "fork-git-flake.cachix.org-1:eGXL0NI1ALtyerG+XH//PjtAK9zIwo38fPKCwmWkL5c="
    ];
  };

  nixpkgs.config = {
    allowUnfree = true;
    android_sdk.accept_license = true;
  };

  environment.systemPackages = with pkgs; [
    git
    wget
    just
    sbctl # Secure Boot
    age
    sops
  ];

  programs.neovim = {
    enable = true;
    defaultEditor = true;
  };

  sops = {
    defaultSopsFile = ./secrets.yaml;
    age.keyFile = "/var/lib/sops-nix/key.txt";
  };

  users.users.ihsin = {
    isNormalUser = true;
    shell = pkgs.fish;
    description = "iHsin";
    extraGroups = [
      "networkmanager"
      "wheel"
      "gamemode"
    ];
    # 固定 rootless Podman 已使用的映射，保留现有容器文件的属主。
    subUidRanges = [
      {
        startUid = 100000;
        count = 65536;
      }
    ];
    subGidRanges = [
      {
        startGid = 100000;
        count = 65536;
      }
    ];
  };
  virtualisation.podman.enable = true;

  # 启用系统级 Fish 支持并自动注册到 /etc/shells（GameMode 通过 pkexec 调整 CPU governor 时会校验登录 shell）。
  programs.fish.enable = true;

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

  # 32 GiB 磁盘交换文件，使用 zswap 作为压缩缓存。
  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 32 * 1024;
    }
  ];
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
      DefaultMemoryPressureLimit = memoryPressureLimit;
      DefaultMemoryPressureDurationSec = "20s";
      SwapUsedLimit = "90%";
    };
  };
  systemd.slices = lib.genAttrs [ "-" "user" ] (_: {
    sliceConfig = {
      ManagedOOMMemoryPressureLimit = memoryPressureLimit;
      ManagedOOMSwap = "kill";
    };
  });
}
