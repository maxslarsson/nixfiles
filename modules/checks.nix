{ config, lib, ... }:
let
  inherit (config.flake) darwinConfigurations nixosConfigurations homeConfigurations;

  darwinChecks = lib.concatMapAttrs (name: darwin: {
    "darwin-${name}" = darwin.system;
  }) darwinConfigurations;

  nixosChecks = lib.concatMapAttrs (name: nixos: {
    "nixos-${name}" = nixos.config.system.build.toplevel;
  }) nixosConfigurations;

  homeChecks = lib.concatMapAttrs (name: home: {
    "home-${name}" = home.activationPackage;
  }) homeConfigurations;

  configurationChecks = darwinChecks // nixosChecks // homeChecks;
in
{
  perSystem =
    { system, ... }:
    {
      checks = lib.filterAttrs (_: drv: drv.system == system) configurationChecks;
    };
}
