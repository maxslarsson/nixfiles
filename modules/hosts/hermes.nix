{ config, inputs, ... }:
let
  inherit (config.flake.modules) nixos;
in
{
  configurations.nixos.hermes.module =
    {
      config,
      modulesPath,
      pkgs,
      ...
    }:
    let
      hermes = config.services.hermes-agent;

      # Hermes keeps auth.json 0600 and its home 0700, so the CLI must run as the service user
      hermesCli = pkgs.writeShellScriptBin "hermes" ''
        exec sudo -u ${hermes.user} env HOME=${hermes.stateDir} HERMES_HOME=${hermes.stateDir}/.hermes ${hermes.package}/bin/hermes "$@"
      '';
    in
    {
      imports = [
        nixos.base
        nixos.personal
        inputs.hermes-agent.nixosModules.default
        # virtio drivers, serial console, OCI's NTP server, / and /boot by label, growing / with the volume
        (modulesPath + "/virtualisation/oci-common.nix")
      ];

      nixpkgs.hostPlatform = "aarch64-linux";
      nixpkgs.config.allowUnfree = true;
      nixpkgs.overlays = [ inputs.hermes-agent.overlays.default ];

      networking.hostName = "hermes";
      time.timeZone = "America/New_York";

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

      # oci-common.nix mounts /boot without options. Keep the ESP readable by root only
      fileSystems."/boot".options = [ "umask=0077" ];

      services.openssh = {
        enable = true;
        openFirewall = false;
        settings.PermitRootLogin = "no";
        settings.AllowUsers = [ "maxlarsson" ];
      };
      # sshd listens on every interface, but the firewall only lets SSH in over the tailnet
      networking.firewall.interfaces.${config.services.tailscale.interfaceName}.allowedTCPPorts = [ 22 ];

      users.users.maxlarsson.openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMNKdFNPD9RV6/ja025GL6/rGQn3elCYnKHh1/HEUnDk oracle_cloud_server"
      ];

      services.hermes-agent = {
        enable = true;
        # defaultDependencyGroups replaces the full package's groups, and Hermes can't install a missing one at runtime into the read-only store
        package = pkgs.hermes-agent.override {
          defaultDependencyGroups = [
            "telegram"
            "anthropic"
            "stt-whisper"
          ];
        };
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

      environment.systemPackages = [ hermesCli ];

      home-manager.users.maxlarsson = {
        imports = [ inputs.rex.homeManagerModules.default ];
        services.rex = {
          enable = true;
          tailscale = {
            enable = true;
            hostname = "${config.networking.hostName}-rex";
            allowTailnetMembers = true;
            advertiseTags = [ "tag:rex" ];
          };
        };
        programs.rex = {
          enable = true;
          sshGuard = false;
        };
      };

      users.users.maxlarsson.linger = true;

      # Delete generations older than 30 days and dedupe the store, weekly
      nix.gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 30d";
      };
      nix.optimise.automatic = true;

      # Sunday 04:00 New York time follows that night's update-flake-lock.yml. Reboots only for kernel or initrd changes
      system.autoUpgrade = {
        enable = true;
        flake = "github:maxslarsson/nixfiles#hermes";
        dates = "Sun 04:00";
        # --upgrade only runs nix-channel --update, and a flake build reads no channels
        upgrade = false;
        allowReboot = true;
      };

      # No swap partition. Compressed RAM swap keeps large builds from being OOM-killed
      zramSwap.enable = true;
    };
}
