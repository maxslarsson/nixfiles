{ config, inputs, ... }:
{
  configurations.nixos.hermes.module =
    nixosArgs@{ modulesPath, pkgs, ... }:
    let
      hermes = nixosArgs.config.services.hermes-agent;
    in
    {
      imports = [
        config.flake.modules.nixos.base
        config.flake.modules.nixos.personal
        inputs.disko.nixosModules.disko
        inputs.hermes-agent.nixosModules.default
        # virtio drivers for the OCI KVM guest
        (modulesPath + "/profiles/qemu-guest.nix")
      ];

      nixpkgs.hostPlatform = "aarch64-linux";
      nixpkgs.config.allowUnfree = true;

      networking.hostName = "hermes";

      # No display, so no fonts, icon or sound themes, desktop autostart, or MIME database
      fonts.fontconfig.enable = false;
      xdg.icons.enable = false;
      xdg.sounds.enable = false;
      xdg.autostart.enable = false;
      xdg.mime.enable = false;
      home-manager.users.maxlarsson.xdg.mime.enable = false;

      # Used for backwards compatibility, read the changelog before changing
      system.stateVersion = "27.05";

      # Set Git commit hash for nixos-version.
      system.configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;

      # bootctl also installs the removable fallback EFI/BOOT/BOOTAA64.EFI, which OCI firmware boots
      boot.loader.systemd-boot.enable = true;
      boot.loader.efi.canTouchEfiVariables = false;

      # OCI serial console, for recovery
      boot.kernelParams = [ "console=ttyAMA0,115200" ];

      disko.devices.disk.main = {
        device = "/dev/sda";
        type = "disk";
        content = {
          type = "gpt";
          partitions = {
            ESP = {
              size = "512M";
              type = "EF00";
              content = {
                type = "filesystem";
                format = "vfat";
                mountpoint = "/boot";
                mountOptions = [ "umask=0077" ];
              };
            };
            root = {
              size = "100%";
              content = {
                type = "filesystem";
                format = "ext4";
                mountpoint = "/";
              };
            };
          };
        };
      };

      services.openssh = {
        enable = true;
        settings.PasswordAuthentication = false;
        settings.KbdInteractiveAuthentication = false;
      };

      users.users.maxlarsson.openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMNKdFNPD9RV6/ja025GL6/rGQn3elCYnKHh1/HEUnDk oracle_cloud_server"
      ];

      services.hermes-agent = {
        enable = true;
        # A runtime path, so bot tokens stay out of the world-readable store
        environmentFiles = [ "/var/lib/hermes/env" ];
        settings = {
          model = {
            provider = "anthropic";
            default = "claude-opus-5-5";
          };
          fallback_providers = [
            {
              provider = "openai-codex";
              model = "gpt-6.2-astra";
            }
          ];
        };
      };

      # Hermes keeps auth.json 0600 and its home 0700, so the CLI must run as the service user
      environment.systemPackages = [
        (pkgs.writeShellScriptBin "hermes" ''
          exec sudo -u ${hermes.user} env HOME=${hermes.stateDir} HERMES_HOME=${hermes.stateDir}/.hermes ${hermes.package}/bin/hermes "$@"
        '')
      ];

      # The account has no password, so SSH keys are the only auth
      security.sudo.wheelNeedsPassword = false;

      nix.settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        # Lets nixos-rebuild --target-host copy closures from the Mac
        trusted-users = [ "@wheel" ];
      };

      # Delete generations older than 30 days and dedupe the store, weekly
      nix.gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 30d";
      };
      nix.optimise.automatic = true;

      # No swap partition. Compressed RAM swap keeps large builds from being OOM-killed
      zramSwap.enable = true;

      # Switch to main on GitHub daily. Kernel updates apply on the next manual reboot
      system.autoUpgrade = {
        enable = true;
        flake = "github:maxslarsson/nixfiles#hermes";
        dates = "04:00";
        randomizedDelaySec = "45min";
      };
    };
}
