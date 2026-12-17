{
  flake.modules.darwin.base =
    { lib, pkgs, ... }:
    {
      determinateNix.nixosVmBasedLinuxBuilder = {
        enable = true;
        # Not "linux-builder": nix-darwin's activation wipes /var/lib/linux-builder
        hostName = "linux-builder-vz";
        package = pkgs.darwin.linux-builder-vz;
        config = {
          virtualisation.cores = 8;
          virtualisation.darwin-builder = {
            memorySize = 20 * 1024;
            # The disk persists across boots, so the 20 GiB default fills up
            diskSize = 64 * 1024;
          };
        };
        # The guest runs x86_64-linux through Rosetta
        systems = [
          "aarch64-linux"
          "x86_64-linux"
        ];
        # No kvm: nested virtualization needs an M3, and this Mac is an M2
        supportedFeatures = [
          "benchmark"
          "big-parallel"
        ];
      };
      # Keep the Native Linux Builder, which the builder above turns off
      determinateNix.determinateNixd.builder.state = lib.mkForce "enabled";
      # The builder above sets these, which drops the extra- caches in binary-caches.nix.
      # An empty list leaves them out of nix.custom.conf.
      determinateNix.customSettings = {
        substituters = lib.mkForce [ ];
        trusted-public-keys = lib.mkForce [ ];
      };
    };
}
