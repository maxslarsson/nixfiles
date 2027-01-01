{ inputs, ... }:
{
  flake.nixosModules.secure-boot =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (config.boot.loader.systemd-boot) bootCounting;
    in
    {
      imports = [ inputs.lanzaboote.nixosModules.lanzaboote ];

      # lanzaboote installs systemd-boot itself, but takes its generation limit and editor setting from here
      boot.loader.systemd-boot = {
        enable = lib.mkForce false;
        editor = false;
      };

      boot.lanzaboote = {
        enable = true;
        pkiBundle = "/var/lib/sbctl";
        autoGenerateKeys.enable = true;
        autoEnrollKeys.enable = true;
        bootCounting.initialTries = lib.mkIf bootCounting.enable bootCounting.tries;
      };

      environment.systemPackages = [ pkgs.sbctl ];
    };
}
