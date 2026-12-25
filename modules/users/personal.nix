{ config, inputs, ... }:
let
  inherit (config.flake) homeModules;
in
{
  flake.homeModules.maxlarsson = {
    imports = [ config.flake.homeModules.cli ];

    # Read the Home Manager release notes before changing
    home.stateVersion = "25.05";

    programs.git.settings.user = {
      name = "Max Larsson";
      email = "maxslarsson@gmail.com";
    };
  };

  flake.darwinModules.maxlarsson = {
    system.primaryUser = "maxlarsson";

    users.users.maxlarsson = {
      name = "maxlarsson";
      home = "/Users/maxlarsson";
    };

    nixpkgs.config.allowUnfree = true;
    home-manager.users.maxlarsson = config.flake.homeModules.maxlarsson;
  };

  flake.nixosModules.maxlarsson =
    { pkgs, ... }:
    {
      users.users.maxlarsson = {
        isNormalUser = true;
        extraGroups = [ "wheel" ];
        shell = pkgs.fish;
        initialPassword = "changeme";
        openssh.authorizedKeys.keys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMNKdFNPD9RV6/ja025GL6/rGQn3elCYnKHh1/HEUnDk professor"
        ];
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

      nixpkgs.config.allowUnfree = true;
      home-manager.users.maxlarsson = config.flake.homeModules.maxlarsson;
    };

  flake.homeConfigurations.personal = inputs.home-manager.lib.homeManagerConfiguration {
    pkgs = import inputs.nixpkgs {
      system = "aarch64-darwin";
      config.allowUnfree = true;
    };
    modules = [
      homeModules.maxlarsson
      homeModules.ghostty
      {
        home = {
          username = "maxlarsson";
          homeDirectory = "/Users/maxlarsson";
        };

        programs.git.settings = {
          user.signingkey = "/Users/maxlarsson/.ssh/git_signing.pub";
          commit.gpgsign = true;
          tag.gpgsign = true;
        };

        programs.fish.shellAbbrs.update = "git -C ~/dev/nixfiles pull && nh home switch ~/dev/nixfiles#personal --ask";
      }
    ];
  };
}
