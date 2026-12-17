{
  flake.modules.darwin.base =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      hostName = "linux-builder-vz";
      workingDirectory = "/var/lib/${hostName}";
      identityFile = "/etc/nix/builder_ed25519";

      builder = pkgs.darwin.linux-builder-vz.override {
        modules = [
          {
            networking.hostName = hostName;
            virtualisation.cores = 8;
            virtualisation.darwin-builder = {
              memorySize = 20 * 1024;
              diskSize = 64 * 1024;
            };
          }
        ];
      };
      guest = builder.nixosConfig.virtualisation;

      poweredOff = "guest stopped; next connection boots it again";

      # The store's disk only grows, so replace it with an empty sparse file at power-off
      resetDiskOnPowerOff = pkgs.writeShellApplication {
        name = "${hostName}-reset-disk";
        runtimeInputs = [ pkgs.coreutils ];
        # No errexit: vzvm aborts once its stderr closes, so the filter must outlive a failed command
        bashOptions = [
          "nounset"
          "pipefail"
        ];
        text = ''
          disk=${lib.escapeShellArg guest.vz.diskImage}
          while IFS= read -r line; do
            printf '%s\n' "$line"
            case $line in
              *${lib.escapeShellArg poweredOff}*)
                rm -f "$disk.new"
                truncate -s ${toString guest.diskSize}M "$disk.new" && mv -f "$disk.new" "$disk"
                ;;
            esac
          done
        '';
        # If vzvm rewords the line, fail the build instead of silently keeping the disk
        derivationArgs.postCheck = ''
          grep -qaF ${lib.escapeShellArg poweredOff} ${lib.getExe guest.vz.package} || {
            echo ${lib.escapeShellArg "vzvm no longer prints \"${poweredOff}\". Update modules/linux-builder.nix"} >&2
            exit 1
          }
        '';
      };

      startBuilder = pkgs.writeShellApplication {
        name = "${hostName}-start";
        runtimeInputs = [ pkgs.coreutils ];
        text = ''
          # vzvm skips the reset line when launchd stops it, so start from an empty disk
          rm -f ${guest.vz.diskImage}
          KEYS=$PWD/keys ${lib.getExe builder.add-keys}
          # Share the public key from here, not the store, where garbage collection could delete it
          install -D -m 444 keys/builder_ed25519.pub guest-keys/builder_ed25519.pub
          KEYS=$PWD/guest-keys ${lib.getExe builder.nixosConfig.system.build.vm} 2>&1 | ${lib.getExe resetDiskOnPowerOff}
        '';
      };
    in
    {
      assertions = [
        {
          assertion = workingDirectory != config.nix.linux-builder.workingDirectory;
          message = "The vz Linux builder can't use ${workingDirectory}: nix-darwin's activation deletes it while nix.linux-builder is off.";
        }
      ];

      system.activationScripts.preActivation.text = ''
        mkdir -p ${workingDirectory}
      '';

      launchd.daemons.${hostName} = {
        environment = {
          NIX_SSL_CERT_FILE = "/etc/nix/macos-keychain.crt";
          # The guest gets its CA certificates through TMPDIR, and macOS prunes /tmp
          TMPDIR = workingDirectory;
        };
        command = lib.getExe startBuilder;
        serviceConfig = {
          KeepAlive = true;
          RunAtLoad = true;
          WorkingDirectory = workingDirectory;
          StandardOutPath = "/var/log/${hostName}.log";
          StandardErrorPath = "/var/log/${hostName}.log";
        };
      };

      # vzvm listens on IPv4 only. "localhost" tries ::1 first, where any user could listen
      environment.etc."ssh/ssh_config.d/100-${hostName}.conf".text = ''
        Host ${hostName}
          User builder
          Hostname 127.0.0.1
          HostKeyAlias ${hostName}
          Port ${toString guest.darwin-builder.hostPort}
          IdentityFile ${identityFile}
      '';

      determinateNix = {
        distributedBuilds = true;
        customSettings.builders-use-substitutes = true;
        buildMachines = [
          {
            inherit hostName;
            sshUser = "builder";
            sshKey = identityFile;
            protocol = "ssh-ng";
            maxJobs = guest.cores;
            # x86_64-linux runs through Rosetta
            systems = [
              "aarch64-linux"
              "x86_64-linux"
            ];
            # No kvm: nested virtualization needs an M3, and this Mac is an M2
            supportedFeatures = [
              "benchmark"
              "big-parallel"
              "devnet"
              "uid-range"
            ];
            # nixpkgs' nixos/modules/profiles/keys/ssh_host_ed25519_key.pub
            publicHostKey = "c3NoLWVkMjU1MTkgQUFBQUMzTnphQzFsWkRJMU5URTVBQUFBSUpCV2N4Yi9CbGFxdDFhdU90RStGOFFVV3JVb3RpQzVxQkorVXVFV2RWQ2Igcm9vdEBuaXhvcwo=";
          }
        ];
      };
    };
}
