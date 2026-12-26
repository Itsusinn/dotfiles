{
  pkgs,
  pkgs-unstable,
  llm-agents,
  ...
}:

let
  agentPackages = llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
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
