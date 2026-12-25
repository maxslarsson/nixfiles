let
  settings = {
    extra-substituters = [
      "https://flick.cachix.org"
      "https://maxlarsson.cachix.org"
    ];
    extra-trusted-public-keys = [
      "flick.cachix.org-1:4R7YESm5GfARbswMaymNoyOPdmTj2LEiCw6UYhmrLoQ="
      "maxlarsson.cachix.org-1:tKxjQQ3CGNo+Ib1g5OI6p8Jt4npegqVP6xEhw1d5Bxc="
    ];
  };
in
{
  # Determinate's NixOS module also reads nix.settings
  flake.nixosModules.nix-settings.nix.settings = settings;

  flake.darwinModules.nix-settings =
    { config, lib, ... }:
    lib.mkMerge [
      (lib.mkIf config.determinateNix.enable { determinateNix.customSettings = settings; })
      (lib.mkIf config.nix.enable { nix.settings = settings; })
    ];
}
