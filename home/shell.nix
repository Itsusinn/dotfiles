{ config, ... }:

{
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
    settings.show_banner = false;
  };

  programs.fish = {
    enable = true;
    interactiveShellInit = ''
      set -g fish_greeting
    '';
  };

  programs.direnv = {
    enable = true;
    enableFishIntegration = true;
    enableNushellIntegration = true;
  };
}
