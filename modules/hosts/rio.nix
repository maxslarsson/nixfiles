{ config, inputs, ... }:
let
  inherit (config.flake) nixosModules;
in
{
  flake.nixosConfigurations.rio = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      inputs.disko.nixosModules.disko
      inputs.nixos-hardware.nixosModules.lenovo-thinkcentre-m80q-gen3
      nixosModules.headless
      nixosModules.maxlarsson
      nixosModules.nix-settings
      nixosModules.tailscale
      {
        nixpkgs.hostPlatform = "x86_64-linux";

        networking.hostName = "rio";
        time.timeZone = "America/New_York";

        system.stateVersion = "27.05";

        disko.devices.disk.main = {
          type = "disk";
          device = "/dev/nvme0n1";
          content = {
            type = "gpt";
            partitions = {
              ESP = {
                size = "1G";
                type = "EF00";
                content = {
                  type = "filesystem";
                  format = "vfat";
                  mountpoint = "/boot";
                  mountOptions = [ "umask=0077" ];
                };
              };
              luks = {
                size = "100%";
                content = {
                  type = "luks";
                  name = "cryptroot";
                  settings = {
                    allowDiscards = true;
                    crypttabExtraOpts = [
                      "tpm2-device=auto"
                      "tpm2-measure-pcr=yes"
                    ];
                  };
                  content = {
                    type = "filesystem";
                    format = "ext4";
                    mountpoint = "/";
                  };
                };
              };
            };
          };
        };

        boot.loader.systemd-boot = {
          enable = true;
          configurationLimit = 10;
        };

        # Intel microcode and the iGPU firmware
        hardware.enableRedistributableFirmware = true;
        hardware.graphics.enable = true;
        services.fwupd.enable = true;

        services.userborn.enable = true;

        services.tailscale.advertiseExitNode = true;

        home-manager.users.maxlarsson.programs.fish.shellAbbrs.update =
          "git -C ~/dev/nixfiles pull && nh os switch ~/dev/nixfiles#rio --ask";

        zramSwap.enable = true;

        # Collect garbage only when a build leaves less than 50 GiB free, and stop at 200 GiB
        nix.settings.min-free = 50 * 1024 * 1024 * 1024;
        nix.settings.max-free = 200 * 1024 * 1024 * 1024;
        nix.optimise.automatic = true;
      }
    ];
  };
}
