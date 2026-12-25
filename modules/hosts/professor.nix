{ config, inputs, ... }:
let
  inherit (config.flake) darwinModules;
in
{
  flake.darwinConfigurations.professor = inputs.nix-darwin.lib.darwinSystem {
    modules = [
      darwinModules.linux-builder
      darwinModules.macos
      darwinModules.maxlarsson
      darwinModules.nix-settings
      darwinModules.tailscale
      {
        nixpkgs.config.allowUnfree = true;
        nixpkgs.hostPlatform = "aarch64-darwin";

        networking.hostName = "professor";
        networking.computerName = "Max’s MacBook Pro"; # Shown in AirDrop

        # Used for backwards compatibility, read the changelog before changing
        system.stateVersion = 6;

        system.primaryUser = "maxlarsson";

        home-manager.users.maxlarsson.imports = [ config.flake.homeModules.ghostty ];

        home-manager.users.maxlarsson.programs.git.settings = {
          user.signingkey = "/Users/maxlarsson/.ssh/git_signing.pub";
          commit.gpgsign = true;
          tag.gpgsign = true;
        };

        home-manager.users.maxlarsson.programs.fish.shellAbbrs.update =
          "git -C ~/dev/nixfiles pull && nh darwin switch ~/dev/nixfiles#professor --ask";
      }
    ];
  };
}
