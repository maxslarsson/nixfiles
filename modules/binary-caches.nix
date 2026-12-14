let
  # Public caches, so pulling needs no auth token. extra- keeps the default cache.nixos.org
  settings = {
    extra-substituters = [ "https://flick.cachix.org" ];
    extra-trusted-public-keys = [ "flick.cachix.org-1:4R7YESm5GfARbswMaymNoyOPdmTj2LEiCw6UYhmrLoQ=" ];
  };
in
{
  # Determinate's NixOS module still reads nix.settings, so Linux needs no branch
  flake.modules.nixos.base.nix.settings = settings;

  flake.modules.darwin.base =
    { config, lib, ... }:
    lib.mkMerge [
      (lib.mkIf config.determinateNix.enable { determinateNix.customSettings = settings; })
      (lib.mkIf (!config.determinateNix.enable) { nix.settings = settings; })
    ];
}
