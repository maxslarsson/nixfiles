{ config, inputs, ... }:
let
  inherit (config.flake) darwinModules;
  configuration = {
    nixpkgs.config.allowUnfree = true;
    nixpkgs.hostPlatform = "aarch64-darwin";

    # Used for backwards compatibility, read the changelog before changing
    system.stateVersion = 6;

    # Set Git commit hash for darwin-version.
    system.configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;

    system.primaryUser = "maxlarsson";

    home-manager.users.maxlarsson.imports = [ config.flake.homeModules.ghostty ];

    home-manager.users.maxlarsson.programs.git.settings = {
      user.signingkey = "/Users/maxlarsson/.ssh/git_signing.pub";
      commit.gpgsign = true;
      tag.gpgsign = true;
    };

    home-manager.users.maxlarsson.programs.fish.shellAbbrs.update =
      "git -C ~/dev/nixfiles pull && nh darwin switch ~/dev/nixfiles#macbook --ask";
  };
in
{
  flake.darwinConfigurations.macbook = inputs.nix-darwin.lib.darwinSystem {
    modules = [
      darwinModules.base
      darwinModules.linux-builder
      darwinModules.personal
      darwinModules.tailscale
      configuration
    ];
  };
}
