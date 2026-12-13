let
  # Public caches, so pulling needs no auth token. extra- keeps the default cache.nixos.org
  settings = {
    extra-substituters = [ "https://flick.cachix.org" ];
    extra-trusted-public-keys = [ "flick.cachix.org-1:4R7YESm5GfARbswMaymNoyOPdmTj2LEiCw6UYhmrLoQ=" ];
  };
in
{
  flake.modules.nixos.base.nix.settings = settings;
  flake.modules.darwin.base.determinateNix.customSettings = settings;
}
