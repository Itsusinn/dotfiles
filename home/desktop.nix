{
  config,
  lib,
  pkgs,
  ...
}:

let
  kwriteconfig = lib.getExe' pkgs.kdePackages.kconfig "kwriteconfig6";
  balooFolders = lib.concatMapStringsSep "," (dir: "${config.home.homeDirectory}/${dir}") [
    "Desktop"
    "Documents"
    "Downloads"
    "Pictures"
    "Music"
    "Videos"
  ];

  oomdNotify = pkgs.writeShellApplication {
    name = "oomd-notify";
    runtimeInputs = [
      pkgs.glib
      pkgs.libnotify
    ];
    text = builtins.readFile ../scripts/oomd-notify.sh;
  };
in
{
  # 设置鼠标指针大小以及字体 DPI
  xresources.properties = {
    "Xcursor.size" = 16;
    "Xft.dpi" = 172;
  };

  # RX 7900 XTX，显示器为 2560x1440@240Hz。
  home.file.".config/MangoHud/MangoHud.conf".text = builtins.readFile ./MangoHud.conf;

  xdg.configFile = {
    # 保持 zh_CN，避免 xdg-user-dirs-update 在登录时把英文目录名改回中文。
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

    # 登录 Plasma 后自动启动。
    "autostart/orca-ide.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=Orca
      Exec=${lib.getExe pkgs.orca-ide}
      Icon=orca-ide
      Terminal=false
      X-GNOME-Autostart-enabled=true
    '';
    "autostart/cc-switch.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=CC Switch
      Exec=${lib.getExe pkgs.cc-switch}
      Icon=cc-switch
      Terminal=false
      StartupWMClass=cc-switch
      X-GNOME-Autostart-enabled=true
    '';
  };

  # 只让 Baloo 索引常用目录，跳过隐藏目录和缓存。
  home.activation.configureBaloo = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${kwriteconfig} --file baloofilerc \
      --group General --key folders --type string ${lib.escapeShellArg balooFolders}
    run ${kwriteconfig} --file baloofilerc \
      --group General --key 'index hidden folders' --type bool false
  '';

  # 通过 gdbus 订阅系统总线的 Manager.Killed，覆盖系统服务和用户应用。
  # 普通用户没有 busctl monitor 所需的 BecomeMonitor 权限。
  systemd.user.services.oomd-notify = {
    Unit.Description = "Notify desktop user when systemd-oomd kills a cgroup";
    Service = {
      Type = "simple";
      ExecStart = lib.getExe oomdNotify;
      Restart = "always";
      RestartSec = 2;
    };
    Install.WantedBy = [ "default.target" ];
  };
}
