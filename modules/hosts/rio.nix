{ config, inputs, ... }:
let
  inherit (config.flake) nixosModules;
in
{
  flake.nixosConfigurations.rio = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      inputs.disko.nixosModules.disko
      inputs.lanzaboote.nixosModules.lanzaboote
      inputs.nixos-hardware.nixosModules.common-cpu-intel
      nixosModules.base
      nixosModules.personal
      nixosModules.tailscale
      {
        nixpkgs.hostPlatform = "x86_64-linux";
        nixpkgs.config.allowUnfree = true;

        networking.hostName = "rio";
        time.timeZone = "America/New_York";

        system.stateVersion = "27.05";

        system.configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;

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
                    # Falls back to the passphrase until systemd-cryptenroll adds the TPM, see the README
                    crypttabExtraOpts = [
                      "tpm2-device=auto"
                      # Unlocking any disk changes PCR 15, so a swapped-in disk can't ask the TPM for the real key
                      "tpm2-measure-pcr=yes"
                    ];
                  };
                  content = {
                    type = "btrfs";
                    subvolumes =
                      let
                        mountOptions = [
                          "compress=zstd:1"
                          "noatime"
                        ];
                      in
                      {
                        "/root" = {
                          inherit mountOptions;
                          mountpoint = "/";
                        };
                        # Separate, so snapshots of / don't keep deleted store paths on disk
                        "/nix" = {
                          inherit mountOptions;
                          mountpoint = "/nix";
                        };
                      };
                  };
                };
              };
            };
          };
        };

        boot.lanzaboote = {
          enable = true;
          pkiBundle = "/var/lib/sbctl";
          configurationLimit = 10;
          autoGenerateKeys.enable = true;
          autoEnrollKeys.enable = true;
          settings.editor = false;
        };

        # Intel microcode and the iGPU firmware
        hardware.enableRedistributableFirmware = true;
        hardware.graphics.enable = true;
        # By default nixos-hardware also installs the driver for older Intel GPUs
        hardware.intelgpu.vaapiDriver = "intel-media-driver";
        services.fwupd.enable = true;

        services.userborn.enable = true;

        # The emergency shell needs a root password, which rio doesn't have, so keep booting toward SSH
        systemd.enableEmergencyMode = false;

        services.openssh = {
          enable = true;
          settings.PermitRootLogin = "no";
          settings.AllowUsers = [ "maxlarsson" ];
        };

        users.users.maxlarsson.openssh.authorizedKeys.keys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMNKdFNPD9RV6/ja025GL6/rGQn3elCYnKHh1/HEUnDk oracle_cloud_server"
        ];

        home-manager.users.maxlarsson.programs.fish.shellAbbrs.update =
          "git -C ~/dev/nixfiles pull && nh os switch ~/dev/nixfiles#rio --ask";

        # Btrfs only notices corrupted data when something reads it, so read everything monthly
        services.btrfs.autoScrub.enable = true;

        # Collect garbage only when a build leaves less than 50 GiB free. Nix aims for 200 GiB free,
        # but it counts uncompressed sizes, so on Btrfs it stops earlier
        nix.settings.min-free = 50 * 1024 * 1024 * 1024;
        nix.settings.max-free = 200 * 1024 * 1024 * 1024;
        nix.optimise.automatic = true;

        zramSwap.enable = true;
      }
    ];
  };
}
