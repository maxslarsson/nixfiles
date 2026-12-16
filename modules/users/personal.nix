{ config, ... }:
{
  flake.modules.homeManager.personal = {
    imports = [ config.flake.modules.homeManager.base ];

    # Read the Home Manager release notes before changing
    home.stateVersion = "25.05";

    programs.git.settings.user = {
      name = "Max Larsson";
      email = "maxslarsson@gmail.com";
    };
  };

  flake.modules.darwin.personal = {
    users.users.maxlarsson = {
      name = "maxlarsson";
      home = "/Users/maxlarsson";
    };
    home-manager.users.maxlarsson = config.flake.modules.homeManager.personal;
  };

  flake.modules.nixos.personal =
    { pkgs, ... }:
    {
      users.users.maxlarsson = {
        isNormalUser = true;
        extraGroups = [ "wheel" ];
        shell = pkgs.fish;
        initialPassword = "changeme";
      };

      # changeme is public, so SSH must never accept a password
      services.openssh.settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
      };

      # NixOS can't force a password change. It records day 1 as the last change for accounts it creates
      system.preSwitchChecks.initialPassword = ''
        if ${pkgs.gnugrep}/bin/grep -q '^maxlarsson:[^:]*:1:' /etc/shadow; then
          echo "warning: maxlarsson has never changed its password. Run passwd" >&2
        fi
      '';

      home-manager.users.maxlarsson = config.flake.modules.homeManager.personal;
    };

  configurations.home.personal = {
    system = "aarch64-darwin";
    module = {
      imports = with config.flake.modules.homeManager; [
        personal
        ghostty
      ];

      home = {
        username = "maxlarsson";
        homeDirectory = "/Users/maxlarsson";
      };

      programs.git.settings = {
        user.signingkey = "/Users/maxlarsson/.ssh/git_signing.pub";
        commit.gpgsign = true;
        tag.gpgsign = true;
      };
    };
  };
}
