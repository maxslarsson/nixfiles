{ config, inputs, ... }:
{
  configurations.darwin.macbook.module = {
    imports = with config.flake.modules.darwin; [
      base
      personal
    ];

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

    # Activation unloads any daemon whose plist changed, so a store path here would kill this job mid-switch
    # Replace with system.autoUpgrade if https://github.com/nix-darwin/nix-darwin/pull/1682 lands
    launchd.daemons.darwin-auto-upgrade.serviceConfig = {
      ProgramArguments = [
        "/bin/sh"
        "-c"
        "/bin/wait4path /nix/store && /bin/date && exec /run/current-system/sw/bin/darwin-rebuild switch --refresh --flake github:maxslarsson/nixfiles#macbook"
      ];
      StartCalendarInterval = [
        {
          Hour = 4;
          Minute = 0;
        }
      ];
      StandardOutPath = "/var/log/darwin-auto-upgrade.log";
      StandardErrorPath = "/var/log/darwin-auto-upgrade.log";
    };
  };
}
