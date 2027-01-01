{ config, inputs, ... }:
let
  inherit (config.flake) nixosModules;
in
{
  flake.nixosConfigurations.rio = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      inputs.disko.nixosModules.disko
      inputs.lanzaboote.nixosModules.lanzaboote
      inputs.nixos-hardware.nixosModules.lenovo-thinkcentre-m80q-gen3
      nixosModules.maxlarsson
      nixosModules.nix-settings
      nixosModules.tailscale
      (
        { config, pkgs, ... }:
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

          # lanzaboote takes its generation limit and editor setting from here too
          boot.loader.systemd-boot = {
            enable = !config.boot.lanzaboote.enable;
            configurationLimit = 10;
            editor = false;
          };

          # Secure Boot has to be off to install NixOS. The README says how to turn it on afterwards
          boot.lanzaboote = {
            enable = false;
            pkiBundle = "/var/lib/sbctl";
            bootCounting.initialTries = config.boot.loader.systemd-boot.bootCounting.tries;
            autoGenerateKeys.enable = true;
            autoEnrollKeys.enable = true;
          };
          environment.systemPackages = [ pkgs.sbctl ];

          # Intel microcode and the iGPU firmware
          hardware.enableRedistributableFirmware = true;
          hardware.graphics.enable = true;
          services.fwupd.enable = true;

          services.userborn.enable = true;

          # The emergency shell needs a root password, which rio doesn't have, so keep booting toward SSH
          systemd.enableEmergencyMode = false;

          services.openssh.enable = true;
          services.tailscale.advertiseExitNode = true;

          home-manager.users.maxlarsson.programs.fish.shellAbbrs.update =
            "git -C ~/dev/nixfiles pull && nh os switch ~/dev/nixfiles#rio --ask";

          zramSwap.enable = true;

          # Collect garbage only when a build leaves less than 50 GiB free, and stop at 200 GiB
          nix.settings.min-free = 50 * 1024 * 1024 * 1024;
          nix.settings.max-free = 200 * 1024 * 1024 * 1024;
          nix.optimise.automatic = true;
        }
      )
    ];
  };
}
