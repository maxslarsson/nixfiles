{ config, inputs, ... }:
{
  flake.homeConfigurations.work = inputs.home-manager.lib.homeManagerConfiguration {
    pkgs = import inputs.nixpkgs {
      system = "x86_64-linux";
      config.allowUnfree = true;
    };
    modules = [
      {
        imports = with config.flake.homeModules; [
          base
          ghostty
        ];

        home = {
          # Read the Home Manager release notes before changing
          stateVersion = "25.05";
          username = "mlarsson";
          homeDirectory = "/home/mlarsson";

          sessionPath = [
            "$HOME/go/bin"
            "$HOME/.local/share/dx/bin"
          ];

          # Bedrock requires this for auto permission mode to be available
          sessionVariables.CLAUDE_CODE_ENABLE_AUTO_MODE = 1;
        };

        # user.signingkey is set outside this flake
        programs.git.settings = {
          commit.gpgsign = true;
          tag.gpgsign = true;
        };

        programs.fish.shellAbbrs.update = "git -C ~/dev/nixfiles pull && nh home switch ~/dev/nixfiles#work --ask";
      }
    ];
  };
}
