{
  flake.nixosModules.tailscale =
    { config, lib, ... }:
    {
      services.tailscale.enable = true;
      services.tailscale.extraSetFlags = [ "--ssh=false" ];

      # SSH is reachable from the tailnet only
      services.openssh.openFirewall = false;
      networking.firewall.interfaces.${config.services.tailscale.interfaceName}.allowedTCPPorts =
        lib.mkIf config.services.openssh.enable config.services.openssh.ports;

      # preSwitchChecks, unlike activation scripts, never run at boot before tailscaled is up
      system.preSwitchChecks.tailscale = ''
        ${lib.getExe config.services.tailscale.package} status --peers=false >/dev/null 2>&1 ||
          echo "warning: Tailscale isn't connected. Run sudo tailscale up" >&2
      '';
    };

  flake.nixosModules.tailscale-exit-node = {
    services.tailscale.useRoutingFeatures = "server";
    services.tailscale.extraSetFlags = [ "--advertise-exit-node" ];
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
