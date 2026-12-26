{
  config,
  lib,
  pkgs,
  ...
}:

{
  i18n.defaultLocale = "zh_CN.UTF-8";

  i18n.extraLocaleSettings = lib.genAttrs [
    "LC_ADDRESS"
    "LC_IDENTIFICATION"
    "LC_MEASUREMENT"
    "LC_MONETARY"
    "LC_NAME"
    "LC_NUMERIC"
    "LC_PAPER"
    "LC_TELEPHONE"
    "LC_TIME"
  ] (_: config.i18n.defaultLocale);

  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5.addons = [ pkgs.kdePackages.fcitx5-chinese-addons ];
  };

  services.displayManager.sddm = {
    enable = true;
    wayland.enable = true;
  };
  services.desktopManager.plasma6.enable = true;

  # RustDesk 在 SDDM 登录前启动，用户输入账户密码后进入 Plasma。
  services.rustdesk-drm = {
    enable = true;
    user = "ihsin";
  };

  services.xserver.xkb = {
    layout = "cn";
    variant = "";
  };

  services.printing.enable = true;

  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  programs.firefox.enable = true;
  programs.obs-studio = {
    enable = true;
    plugins = [ pkgs.obs-studio-plugins.wlrobs ];
  };

  fonts = {
    enableDefaultPackages = true;
    packages = with pkgs; [
      sarasa-gothic
      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-cjk-serif
      noto-fonts-color-emoji
      nerd-fonts.fira-code
      nerd-fonts.jetbrains-mono
    ];
    fontconfig = {
      defaultFonts = {
        monospace = [
          "JetBrainsMono Nerd Font"
          "Sarasa Mono SC"
        ];
        sansSerif = [
          "Noto Sans CJK SC"
          "Sarasa Gothic SC"
        ];
        serif = [
          "Noto Serif CJK SC"
          "Sarasa Gothic SC"
        ];
        emoji = [ "Noto Color Emoji" ];
      };
      enable = true;
    };
  };
}
