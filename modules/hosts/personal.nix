{ config, inputs, ... }:
let
  inherit (config.flake) homeModules;
in
{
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
