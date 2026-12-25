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
      (
        { pkgs, ... }:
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

          boot.lanzaboote = {
            enable = true;
            pkiBundle = "/var/lib/sbctl";
            configurationLimit = 10;
            autoGenerateKeys.enable = true;
            autoEnrollKeys.enable = true;
            settings.editor = false;
          };
          environment.systemPackages = [ pkgs.sbctl ];

          # Intel microcode and the iGPU firmware
          hardware.enableRedistributableFirmware = true;
          hardware.graphics.enable = true;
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

          # Collect garbage only when a build leaves less than 50 GiB free, and stop at 200 GiB
          nix.settings.min-free = 50 * 1024 * 1024 * 1024;
          nix.settings.max-free = 200 * 1024 * 1024 * 1024;
          nix.optimise.automatic = true;

          zramSwap.enable = true;
        }
      )
    ];
  };
}
