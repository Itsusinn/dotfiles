{ pkgs, ... }:

{
  # libgamemodeauto 通过 dlopen("libgamemode.so") 加载客户端库，但 nixpkgs
  # 只给 gamemoded 加了 rpath。Steam Linux Runtime 会重置 LD_LIBRARY_PATH，
  # 容器内 dlopen 会失败，导致游戏进程无法注册到 GameMode。给预加载库补上
  # 自身 lib 目录的 rpath，不依赖运行环境里的 LD_LIBRARY_PATH。
  nixpkgs.overlays = [
    (_final: prev: {
      gamemode = prev.gamemode.overrideAttrs (old: {
        postFixup = (old.postFixup or "") + ''
          patchelf --set-rpath "$lib/lib" "$lib/lib/libgamemodeauto.so.0.0.0"
        '';
      });
    })
  ];

  programs.steam = {
    enable = true;
    extest.enable = true;
    extraCompatPackages = [ pkgs.proton-ge-bin ];
    gamescopeSession.enable = false;
  };
  programs.gamescope.enable = true;
  programs.gamemode = {
    enable = true;
    settings = {
      general = {
        renice = 10;
        ioprio = 0;
      };

      # card0 是 7900X 核显，card1 是 RX 7900 XTX 独显。
      # GPU 优化会强制独显进入 high 性能档，功耗和发热会上升，按 GameMode
      # 要求显式接受该风险。
      gpu = {
        apply_gpu_optimisations = "accept-responsibility";
        gpu_device = 1;
        amd_performance_level = "high";
      };
    };
  };
}
