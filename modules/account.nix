{
  config,
  inputs,
  lib,
  ...
}:
{
  flake.homeModules.maxlarsson = {
    imports = [ config.flake.homeModules.cli ];

    # Read the Home Manager release notes before changing
    home.stateVersion = lib.mkDefault "25.05";

    programs.git.settings.user = {
      name = "Max Larsson";
      email = "maxslarsson@gmail.com";
    };
  };

  flake.darwinModules.maxlarsson = {
    imports = [ inputs.home-manager.darwinModules.home-manager ];

    system.primaryUser = lib.mkDefault "maxlarsson";

    users.users.maxlarsson = {
      name = "maxlarsson";
      home = "/Users/maxlarsson";
    };

    nixpkgs.config.allowUnfree = true;
    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
      users.maxlarsson = config.flake.homeModules.maxlarsson;
    };
  };

  flake.nixosModules.maxlarsson =
    { pkgs, ... }:
    {
      imports = [ inputs.home-manager.nixosModules.home-manager ];

      users.users.maxlarsson = {
        isNormalUser = true;
        extraGroups = [ "wheel" ];
        shell = pkgs.fish;
        initialPassword = lib.mkDefault "changeme";
        openssh.authorizedKeys.keys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMNKdFNPD9RV6/ja025GL6/rGQn3elCYnKHh1/HEUnDk professor"
        ];
      };

      services.openssh.settings = {
        PermitRootLogin = "no";
        AllowUsers = [ "maxlarsson" ];
        # changeme is public, so SSH must never accept a password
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
      home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;
        users.maxlarsson = config.flake.homeModules.maxlarsson;
      };
    };
}
