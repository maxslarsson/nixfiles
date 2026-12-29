{
  flake.nixosModules.tailscale =
    { config, lib, ... }:
    let
      inherit (lib)
        boolToString
        getExe
        mkEnableOption
        mkIf
        ;
    in
    {
      options.services.tailscale.advertiseExitNode = mkEnableOption "advertising this machine as an exit node";

      config = {
        services.tailscale = {
          enable = true;
          useRoutingFeatures = mkIf config.services.tailscale.advertiseExitNode "server";
          extraSetFlags = [
            "--ssh=false"
            "--advertise-exit-node=${boolToString config.services.tailscale.advertiseExitNode}"
          ];
        };

        # Apply changed flags on every switch. Upstream only applies them when tailscaled starts
        # https://github.com/NixOS/nixpkgs/issues/570148
        systemd.services.tailscaled-set.wantedBy = [ "multi-user.target" ];

        # SSH is reachable from the tailnet only
        services.openssh.openFirewall = false;
        networking.firewall.interfaces.${config.services.tailscale.interfaceName}.allowedTCPPorts =
          mkIf config.services.openssh.enable config.services.openssh.ports;

        # preSwitchChecks, unlike activation scripts, never run at boot before tailscaled is up
        system.preSwitchChecks.tailscale = ''
          ${getExe config.services.tailscale.package} status --peers=false >/dev/null 2>&1 ||
            echo "warning: Tailscale isn't connected. Run sudo tailscale up" >&2
        '';
      };
    };

  flake.darwinModules.tailscale =
    { config, ... }:
    {
      # Runs as the user, because any admin can replace /Applications/Tailscale.app
      system.activationScripts.postActivation.text = ''
        /usr/bin/sudo -u ${config.system.primaryUser} /Applications/Tailscale.app/Contents/MacOS/Tailscale status --peers=false >/dev/null 2>&1 ||
          echo "warning: Tailscale isn't connected. Install it from https://tailscale.com/download/mac or sign in from its menu bar icon" >&2
      '';
    };
}
