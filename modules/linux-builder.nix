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

      # A vz guest gets its device tree from Virtualization.framework, so copy just the kernel's Image and leave its dtbs behind
      kernelImageOnly =
        kernel:
        let
          image = pkgs.runCommand "${kernel.name}-image" { } ''
            install -D -m 444 ${kernel}/${kernel.target} $out/${kernel.target}
          '';
        in
        kernel
        // {
          inherit (image) outPath;
          # boot.kernelPackages re-applies kernelPatches with override, which would bring back the whole store path
          override = args: kernelImageOnly (kernel.override args);
        };

      builder = pkgs.darwin.linux-builder-vz.override {
        modules = [
          (
            { modulesPath, pkgs, ... }:
            {
              networking.hostName = hostName;
              virtualisation.cores = 8;
              virtualisation.darwin-builder = {
                memorySize = 20 * 1024;
                diskSize = 64 * 1024;
              };

              # Leave out what a build machine never uses
              imports = [ (modulesPath + "/profiles/minimal.nix") ];
              documentation.man.enable = false;
              fonts.fontconfig.enable = false;
              networking.firewall.enable = false;
              programs.nano.enable = false;
              security.sudo.enable = false;
              services.lvm.enable = false;
              system.switch.enable = false;

              hardware.deviceTree.enable = false;
              boot.kernelPackages = pkgs.linuxPackages.extend (
                _: prev: { kernel = kernelImageOnly prev.kernel; }
              );
            }
          )
        ];
      };
      guest = builder.nixosConfig.virtualisation;

      poweredOff = "guest stopped; next connection boots it again";

      # The store's disk only grows, so replace it with an empty sparse file at power-off
      resetDiskOnPowerOff = pkgs.writeShellApplication {
        name = "${hostName}-reset-disk";
        runtimeInputs = [ pkgs.coreutils ];
        # No errexit: if the filter exits, vzvm aborts at its next log line, so a failed command must not end it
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
        text = ''
          # vzvm skips the reset line when launchd stops it, so start from an empty disk
          rm -f ${guest.vz.diskImage}
          KEYS=$PWD/keys ${lib.getExe builder.add-keys}
          # nixpkgs' run-builder shares this key from the Nix store, where garbage collection can delete it
          mkdir -p guest-keys
          install -m 444 keys/builder_ed25519.pub guest-keys/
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
            supportedFeatures = lib.remove "kvm" (
              builder.nixosConfig.nix.settings.system-features
              ++ builder.nixosConfig.nix.settings.extra-system-features
            );
            # nixpkgs' nixos/modules/profiles/keys/ssh_host_ed25519_key.pub
            publicHostKey = "c3NoLWVkMjU1MTkgQUFBQUMzTnphQzFsWkRJMU5URTVBQUFBSUpCV2N4Yi9CbGFxdDFhdU90RStGOFFVV3JVb3RpQzVxQkorVXVFV2RWQ2Igcm9vdEBuaXhvcwo=";
          }
        ];
      };
    };
}
