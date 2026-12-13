{ inputs, ... }:
{
  flake.modules.darwin.base = {
    imports = [ inputs.determinate.darwinModules.default ];

    # 24 GiB, up from the Native Linux Builder's default of 8 GiB
    determinateNix.determinateNixd.builder.memoryBytes = 24 * 1024 * 1024 * 1024;
  };
}
