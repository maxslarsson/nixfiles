{
  flake.modules.darwin.base =
    { lib, pkgs, ... }:
    let
      hostName = "linux-builder-vz";
      # Not /var/lib/linux-builder: nix-darwin's activation deletes it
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

      # The store's disk only grows, so replace it with an empty sparse file at power-off
      resetDiskOnPowerOff = pkgs.writeShellScript "${hostName}-reset-disk" ''
        disk=${guest.vz.diskImage}
        while IFS= read -r line; do
          printf '%s\n' "$line"
          case $line in
            *"guest stopped; next connection boots it again"*)
              ${pkgs.coreutils}/bin/rm -f "$disk.new"
              ${pkgs.coreutils}/bin/truncate -s ${toString guest.diskSize}M "$disk.new"
              ${pkgs.coreutils}/bin/mv -f "$disk.new" "$disk"
              ;;
          esac
        done
      '';
    in
    {
      system.activationScripts.preActivation.text = ''
        mkdir -p ${workingDirectory}
      '';

      launchd.daemons.${hostName} = {
        environment.NIX_SSL_CERT_FILE = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";
        # create-builder shares certs with the guest through TMPDIR, and macOS prunes /tmp
        script = ''
          set -o pipefail
          export TMPDIR=/run/org.nixos.${hostName}
          rm -rf $TMPDIR
          mkdir -p $TMPDIR
          trap "rm -rf $TMPDIR" EXIT
          # vzvm skips the reset line when launchd stops it, so start from an empty disk
          rm -f ${guest.vz.diskImage}
          ${lib.getExe builder} 2>&1 | ${resetDiskOnPowerOff}
        '';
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
            ];
            # nixpkgs' nixos/modules/profiles/keys/ssh_host_ed25519_key.pub
            publicHostKey = "c3NoLWVkMjU1MTkgQUFBQUMzTnphQzFsWkRJMU5URTVBQUFBSUpCV2N4Yi9CbGFxdDFhdU90RStGOFFVV3JVb3RpQzVxQkorVXVFV2RWQ2Igcm9vdEBuaXhvcwo=";
          }
        ];
      };
    };
}
