let
  settings = {
    extra-substituters = [ "https://flick.cachix.org" ];
    extra-trusted-public-keys = [ "flick.cachix.org-1:4R7YESm5GfARbswMaymNoyOPdmTj2LEiCw6UYhmrLoQ=" ];
  };
in
{
  # Determinate's NixOS module also reads nix.settings
  flake.nixosModules.base.nix.settings = settings;

  flake.darwinModules.base =
    { config, lib, ... }:
    lib.mkMerge [
      (lib.mkIf config.determinateNix.enable { determinateNix.customSettings = settings; })
      (lib.mkIf config.nix.enable { nix.settings = settings; })
    ];
}
