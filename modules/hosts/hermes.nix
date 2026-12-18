{ config, inputs, ... }:
let
  inherit (config.flake) nixosModules;
in
{
  flake.nixosConfigurations.hermes = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      (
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
            nixosModules.base
            nixosModules.personal
            inputs.hermes-agent.nixosModules.default
            (modulesPath + "/virtualisation/oci-common.nix")
          ];

          nixpkgs.hostPlatform = "aarch64-linux";
          nixpkgs.config.allowUnfree = true;
          nixpkgs.overlays = [ inputs.hermes-agent.overlays.default ];

          networking.hostName = "hermes";
          time.timeZone = "America/New_York";

          fonts.fontconfig.enable = false;
          xdg.icons.enable = false;
          xdg.sounds.enable = false;
          xdg.autostart.enable = false;
          xdg.mime.enable = false;
          home-manager.users.maxlarsson.xdg.mime.enable = false;

          documentation.info.enable = false;
          documentation.doc.enable = false;

          system.stateVersion = "27.05";

          system.configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;

          # bootctl also installs the removable fallback EFI/BOOT/BOOTAA64.EFI, which OCI firmware boots
          boot.loader.systemd-boot.enable = true;
          boot.loader.systemd-boot.configurationLimit = 4;

          fileSystems."/boot".options = [ "umask=0077" ];

          services.openssh = {
            enable = true;
            openFirewall = false;
            settings.PermitRootLogin = "no";
            settings.AllowUsers = [ "maxlarsson" ];
          };
          networking.firewall.interfaces.${config.services.tailscale.interfaceName}.allowedTCPPorts = [ 22 ];

          users.users.maxlarsson.openssh.authorizedKeys.keys = [
            "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMNKdFNPD9RV6/ja025GL6/rGQn3elCYnKHh1/HEUnDk oracle_cloud_server"
          ];

          services.hermes-agent = {
            enable = true;
            package = pkgs.hermes-agent.override {
              defaultDependencyGroups = [
                "telegram"
                "anthropic"
                "stt-whisper"
              ];
            };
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
            programs.fish.shellAbbrs.update = "git -C ~/dev/nixfiles pull && nh os switch ~/dev/nixfiles#hermes --ask";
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

          nix.gc = {
            automatic = true;
            dates = "weekly";
            options = "--delete-older-than 30d";
          };
          nix.optimise.automatic = true;

          zramSwap.enable = true;
        }
      )
    ];
  };
}
