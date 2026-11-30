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

    programs.ghostty.settings.macos-titlebar-style = "hidden";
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
      };
      home-manager.users.maxlarsson = config.flake.modules.homeManager.personal;
    };

  configurations.home.personal = {
    system = "aarch64-darwin";
    module = {
      imports = [ config.flake.modules.homeManager.personal ];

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
