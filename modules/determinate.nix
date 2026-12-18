{ inputs, lib, ... }:
{
  flake.darwinModules.base = {
    imports = [ inputs.determinate.darwinModules.default ];
    determinateNix.enable = lib.mkDefault true;
    determinateNix.determinateNixd.builder.memoryBytes = 24 * 1024 * 1024 * 1024; # 24 GiB
    # Requires a case-sensitive store, see the README
    determinateNix.customSettings.use-case-hack = false;
  };

  flake.nixosModules.base = {
    imports = [ inputs.determinate.nixosModules.default ];
    determinate.enable = lib.mkDefault false;
  };
}
