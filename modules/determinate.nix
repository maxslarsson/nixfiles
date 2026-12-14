{ inputs, lib, ... }:
{
  flake.modules.darwin.base = {
    imports = [ inputs.determinate.darwinModules.default ];

    determinateNix.enable = lib.mkDefault true;

    # 24 GiB
    determinateNix.determinateNixd.builder.memoryBytes = 24 * 1024 * 1024 * 1024;

    # Requires a case-sensitive store, see the README
    determinateNix.customSettings.use-case-hack = false;
  };

  flake.modules.nixos.base = {
    imports = [ inputs.determinate.nixosModules.default ];

    determinate.enable = lib.mkDefault false;
  };
}
