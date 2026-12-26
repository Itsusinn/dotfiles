{ config, lib, pkgs, pkgs-unstable, llm-agents, ... }:

{
  home.username = "ihsin";
  home.homeDirectory = "/home/ihsin";

  # 设置鼠标指针大小以及字体 DPI
  xresources.properties = {
    "Xcursor.size" = 16;
    "Xft.dpi" = 172;
  };

  # MangoHud 游戏性能监控（显示器为 2560x1440@240Hz，帧率上限按需调整）
  home.file.".config/MangoHud/MangoHud.conf".text = ''
    fps
    frametime
    frame_timing
    gpu_stats
    # 只监控独立显卡 RX 7900 XTX，隐藏 Ryzen 核显
    pci_dev=0000:03:00.0
    gpu_temp
    gpu_power
    gpu_core_clock
    gpu_mem_clock
    vram
    cpu_stats
    cpu_temp
    cpu_power
    ram
    wine
    gamemode

    position=top-left
    font_size=20
    background_alpha=0.35
    text_outline
    toggle_hud=Shift_R+F12
    fps_limit=236
  '';

  home.packages = with pkgs; [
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
    # Gaming
    prismlauncher
    mangohud
    teamspeak6-client

    # Development Tools
    bubblewrap # Codex 沙箱依赖 bwrap
    gh
    cc-switch
    llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.antigravity-cli
    llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.dsh
    # 替换 Orca 自行下载的 opencode2/codex 运行时
    llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.opencode2
    llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.codex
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

  # 限制 Baloo 索引范围：只索引常用个人目录，跳过隐藏目录/缓存和整个家目录扫描
  home.activation.configureBaloo = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${pkgs.kdePackages.kconfig}/bin/kwriteconfig6 --file baloofilerc \
      --group General --key folders --type string ${
        lib.escapeShellArg (lib.concatStringsSep ","
          (map (dir: "${config.home.homeDirectory}/${dir}")
            [ "Desktop" "Documents" "Downloads" "Pictures" "Music" "Videos" ]))
      }
    run ${pkgs.kdePackages.kconfig}/bin/kwriteconfig6 --file baloofilerc \
      --group General --key 'index hidden folders' --type bool false
  '';

  # 开机自动启动桌面应用（KDE Plasma / XDG autostart）
  xdg.configFile = {
    # 使用英文 XDG 用户目录；locale 保持 zh_CN，避免登录时被 xdg-user-dirs-update 改回中文名
    "user-dirs.dirs".text = ''
      XDG_DESKTOP_DIR="$HOME/Desktop"
      XDG_DOWNLOAD_DIR="$HOME/Downloads"
      XDG_TEMPLATES_DIR="$HOME/Templates"
      XDG_PUBLICSHARE_DIR="$HOME/Public"
      XDG_DOCUMENTS_DIR="$HOME/Documents"
      XDG_MUSIC_DIR="$HOME/Music"
      XDG_PICTURES_DIR="$HOME/Pictures"
      XDG_VIDEOS_DIR="$HOME/Videos"
      XDG_PROJECTS_DIR="$HOME/Projects"
    '';
    "user-dirs.locale".text = "zh_CN";
    "autostart/orca-ide.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=Orca
      Exec=${pkgs.orca-ide}/bin/orca-ide
      Icon=orca-ide
      Terminal=false
      X-GNOME-Autostart-enabled=true
    '';
    "autostart/cc-switch.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=CC Switch
      Exec=${pkgs.cc-switch}/bin/cc-switch
      Icon=cc-switch
      Terminal=false
      StartupWMClass=cc-switch
      X-GNOME-Autostart-enabled=true
    '';
  };

  # systemd-oomd 杀掉 cgroup 后通过桌面通知告知用户。
  # systemd 262 的 org.freedesktop.oom1 暴露 Manager.Killed(cgroup, reason)，
  # 这是“杀完后”的信号，覆盖 root slice（系统服务）和 user slice（用户应用）。
  # 用 gdbus monitor 监听系统总线；busctl monitor 因 BecomeMonitor 权限被拒，
  # dbus-monitor 会回退 eavesdrop，均不采用。
  systemd.user.services.oomd-notify = {
    Unit = {
      Description = "Notify desktop user when systemd-oomd kills a cgroup";
    };
    Service = {
      Type = "simple";
      ExecStart = lib.getExe (
        pkgs.writeShellApplication {
          name = "oomd-notify";
          runtimeInputs = [
            pkgs.glib
            pkgs.libnotify
          ];
          text = builtins.readFile ./scripts/oomd-notify.sh;
        }
      );
      Restart = "always";
      RestartSec = 2;
    };
    Install.WantedBy = [ "default.target" ];
  };

  # git 相关配置
  programs.git = {
    enable = true;
    signing = {
      format = "openpgp";
      key = "<${config.programs.git.settings.user.email}>";
      signByDefault = true;
    };
    settings = {
      user = {
        name = "iHsin";
        email = "sun@ihsin.dev";
      };
      credential."https://github.com".helper = "!gh auth git-credential";
    };
  };

  programs.starship = {
    enable = true;
    enableNushellIntegration = true;
    enableFishIntegration = true;
    settings = {
      add_newline = false;
      aws.disabled = true;
      gcloud.disabled = true;
      line_break.disabled = true;
    };
  };
  programs.nushell = {
    enable = true;
    loadSessionVariables = true;
    plugins = with pkgs.nushellPlugins; [];
    settings = {
      show_banner = false;
    };
  };
  programs.fish = {
    enable = true;
  };
  programs.direnv = {
    enable = true;
    enableNushellIntegration = true;
  };
  home.stateVersion = "26.05";
}
