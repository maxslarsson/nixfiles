{ config, inputs, ... }:
{
  configurations.darwin.macbook.module = {
    imports = with config.flake.modules.darwin; [
      base
      personal
    ];

    # Because I am using Determinate Nixd
    nix.enable = false;
    nixpkgs.config.allowUnfree = true;
    nixpkgs.hostPlatform = "aarch64-darwin";

    # Used for backwards compatibility, read the changelog before changing
    system.stateVersion = 6;

    # Set Git commit hash for darwin-version.
    system.configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;

    system.primaryUser = "maxlarsson";

    home-manager.users.maxlarsson.imports = [ config.flake.modules.homeManager.ghostty ];

    home-manager.users.maxlarsson.programs.git.settings = {
      user.signingkey = "/Users/maxlarsson/.ssh/git_signing.pub";
      commit.gpgsign = true;
      tag.gpgsign = true;
    };
  };
}
