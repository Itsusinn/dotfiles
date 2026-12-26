{
  description = "NixOS system configuration flake";

  # 声明外部依赖
  inputs = {
    # NixOS 包管理器核心仓库
    nixpkgs = {
      url = "github:NixOS/nixpkgs/nixos-26.11";
    };

    # Home Manager - 用户环境管理工具
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";  # 使用与系统相同版本的 nixpkgs
    };

    # sops-nix - 机密管理工具
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";

    itsusinn-nixpkgs = {
      url = "github:Itsusinn/itsusinn-nixpkgs";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # 独立的 unstable nixpkgs，用于单独引入需要较新版本的包。
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    # llm-agents.nix - AI coding agent 的 Nix 包集合（dsh 等）
    # 不 follows 稳定版 nixpkgs：该 flake 只针对自己的 nixpkgs-unstable 测试，
    # 保持独立输入还能直接命中 Numtide 的二进制缓存。
    llm-agents.url = "github:numtide/llm-agents.nix";
  };

  # 系统配置输出
  outputs = inputs@{ self, nixpkgs, home-manager, sops-nix, nix-cachyos-kernel, itsusinn-nixpkgs, llm-agents, ... }: {
    # NixOS 系统配置
    nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";  # 系统架构
      modules = [
        (
          { pkgs, ... }:
          {
            nixpkgs.overlays = [
              nix-cachyos-kernel.overlays.pinned
              itsusinn-nixpkgs.overlays.default
            ];
          }
        )
        # 基础系统配置
        ./configuration.nix

        # sops-nix 模块
        sops-nix.nixosModules.sops

        # 个人软件仓库提供的系统模块
        itsusinn-nixpkgs.nixosModules.fake-windows
        itsusinn-nixpkgs.nixosModules.rustdesk-drm

        # Home Manager 配置
        home-manager.nixosModules.home-manager
        {
          home-manager = {
            useGlobalPkgs = true;
            useUserPackages = true;
            users.ihsin = import ./home.nix;
            backupFileExtension = "backup";
            # 向 home.nix 传递 flake inputs
            extraSpecialArgs = {
              inherit llm-agents;
              pkgs-unstable = inputs.nixpkgs-unstable.legacyPackages.x86_64-linux;
            };
          };
        }

      ];
    };
  };
}
