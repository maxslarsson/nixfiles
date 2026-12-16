{ config, ... }:
let
  # changeme. NixOS sets it only when it creates the account
  initialHashedPassword = "$y$j9T$O8qhW62LWJ93tmUSfAUYK/$yUrcR6xRgI3gO8E7OupqYjnoNUaQ..6/exPP8q.pAI4";
in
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
    { lib, pkgs, ... }:
    {
      users.users.maxlarsson = {
        isNormalUser = true;
        extraGroups = [ "wheel" ];
        shell = pkgs.fish;
        inherit initialHashedPassword;
      };

      # NixOS can't force a password change, so warn while the initial password is still set
      system.preSwitchChecks.initialPassword = ''
        if [ "$(${pkgs.getent}/bin/getent shadow maxlarsson | ${pkgs.coreutils}/bin/cut -d: -f2)" \
          = "${lib.escape [ "$" ] initialHashedPassword}" ]; then
          echo "warning: maxlarsson's password is still changeme. Run passwd" >&2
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
