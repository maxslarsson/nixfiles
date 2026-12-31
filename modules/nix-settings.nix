{ inputs, ... }:
let
  binaryCaches = {
    extra-substituters = [
      "https://flick.cachix.org"
      "https://maxlarsson.cachix.org"
    ];
    extra-trusted-public-keys = [
      "flick.cachix.org-1:4R7YESm5GfARbswMaymNoyOPdmTj2LEiCw6UYhmrLoQ="
      "maxlarsson.cachix.org-1:tKxjQQ3CGNo+Ib1g5OI6p8Jt4npegqVP6xEhw1d5Bxc="
    ];
  };

  # Shown by nixos-version and darwin-version
  configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;
in
{
  flake.nixosModules.nix-settings = {
    system = {
      inherit configurationRevision;

      autoUpgrade = {
        enable = true;
        # nixos-rebuild picks the configuration named after the host
        flake = "github:maxslarsson/nixfiles";
        dates = "Sun 04:00";
        # --upgrade only updates channels, and a flake build reads none
        upgrade = false;
        allowReboot = true;
      };
    };

    nix.settings = binaryCaches // {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
    };
  };

  flake.darwinModules.nix-settings = {
    imports = [ inputs.determinate.darwinModules.default ];

    system = { inherit configurationRevision; };

    determinateNix = {
      enable = true;
      customSettings = binaryCaches // {
        # Requires a case-sensitive store, see the README
        use-case-hack = false;
      };
    };
  };
}
