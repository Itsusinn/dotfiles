{
  description = "NixOS configuration for iHsin-Blackbox";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    itsusinn-nixpkgs = {
      url = "github:Itsusinn/itsusinn-nixpkgs";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # 保留上游测试过的 nixpkgs 版本，以复用 Numtide 的二进制缓存。
    llm-agents.url = "github:numtide/llm-agents.nix";

    # 保留上游锁定的 nixpkgs 版本，以复用补丁 Wine 的 Cachix 二进制缓存。
    fork-git-flake.url = "github:ben-page/fork_git_flake";
  };

  outputs =
    inputs@{ nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs-unstable = inputs.nixpkgs-unstable.legacyPackages.${system};
    in
    {
      nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = {
          inherit pkgs-unstable;
        };

        modules = [
          {
            nixpkgs.overlays = [
              inputs.nix-cachyos-kernel.overlays.pinned
              inputs.itsusinn-nixpkgs.overlays.default
            ];
          }

          ./configuration.nix
          inputs.sops-nix.nixosModules.sops
          inputs.itsusinn-nixpkgs.nixosModules.fake-windows
          inputs.itsusinn-nixpkgs.nixosModules.rustdesk-drm

          inputs.home-manager.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              users.ihsin = import ./home.nix;
              backupFileExtension = "backup";
              extraSpecialArgs = {
                inherit pkgs-unstable;
                agentPackages = inputs.llm-agents.packages.${system};
                forkGitPackages = inputs.fork-git-flake.packages.${system};
              };
            };
          }
        ];
      };
    };
}
