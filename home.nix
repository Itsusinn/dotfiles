{
  pkgs,
  pkgs-unstable,
  agentPackages,
  forkGitPackages,
  ...
}:

let
  # 默认关闭 Wine Wayland 驱动并固定 120 DPI，同时允许通过环境变量手动覆盖。
  # 修正 link_launcher 对自身路径的解析，确保桌面快捷方式也指向包装后的入口。
  forkGit = pkgs.symlinkJoin {
    name = "fork";
    paths = [ forkGitPackages.default ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      if [ -L "$out/bin" ]; then
        rm "$out/bin"
        mkdir -p "$out/bin"
        for f in "${forkGitPackages.default}/bin"/*; do
          ln -s "$f" "$out/bin/$(basename "$f")"
        done
      fi
      rm "$out/bin/fork"
      install -m 755 "${forkGitPackages.default}/bin/fork" "$out/bin/.fork-unwrapped"
      substituteInPlace "$out/bin/.fork-unwrapped" \
        --replace-fail 'package="''${package%/bin/fork}"' 'package="''${package%/bin/.fork-unwrapped}"'
      makeWrapper "$out/bin/.fork-unwrapped" "$out/bin/fork" \
        --set-default FORK_WAYLAND 0 \
        --set-default FORK_DPI 120
    '';
  };
in
{
  imports = [
    ./home/desktop.nix
    ./home/shell.nix
  ];

  home.username = "ihsin";
  home.homeDirectory = "/home/ihsin";
  home.stateVersion = "26.05";

  home.packages = with pkgs; [
    # 桌面应用
    gitkraken
    forkGit
    vscode
    google-chrome
    qq
    kook
    proton-ge
    spotify
    telegram-desktop
    haruna
    android-studio
    blender
    orca-ide
    kdePackages.bluedevil

    # 游戏与语音
    prismlauncher
    mangohud
    teamspeak6-client

    # 开发工具与 AI 助手
    bubblewrap # Codex 沙箱依赖 bwrap
    gh
    cc-switch
    agentPackages.antigravity-cli
    agentPackages.dsh
    # 替换 Orca 自行下载的 opencode2/codex 运行时
    agentPackages.opencode2
    agentPackages.codex

    # 工具链、容器与网络
    nodejs_24
    pnpm
    lsof
    podman-compose
    distrobox
    gcc
    gnumake
    rustup
    cmake
    tcpdump
    pkgs-unstable.sccache
    zulu25
    cloudflared
  ];
}
