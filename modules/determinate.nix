{ inputs, lib, ... }:
{
  flake.modules.darwin.base = {
    imports = [ inputs.determinate.darwinModules.default ];

    determinateNix.enable = lib.mkDefault true;

    # 24 GiB, up from the Native Linux Builder's default of 8 GiB
    determinateNix.determinateNixd.builder.memoryBytes = 24 * 1024 * 1024 * 1024;

    # Needs the case-sensitive store from the README's install command. On a case-insensitive
    # store, files whose names differ only in case would overwrite each other
    determinateNix.customSettings.use-case-hack = false;
  };

  # Off by default. A Linux host opts in with determinate.enable = true
  flake.modules.nixos.base = {
    imports = [ inputs.determinate.nixosModules.default ];

    determinate.enable = lib.mkDefault false;
  };
}
