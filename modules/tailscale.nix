{
  flake.modules.nixos.base =
    { config, lib, ... }:
    {
      services.tailscale.enable = true;

      # preSwitchChecks, unlike activation scripts, never run at boot before tailscaled is up
      system.preSwitchChecks.tailscale = ''
        ${lib.getExe config.services.tailscale.package} status --peers=false >/dev/null 2>&1 ||
          echo "warning: Tailscale isn't connected. Run sudo tailscale up" >&2
      '';
    };

  flake.modules.darwin.base =
    { config, ... }:
    {
      # The status check runs as the user, because any admin can replace /Applications/Tailscale.app
      system.activationScripts.postActivation.text = ''
        if [ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' /Applications/Tailscale.app/Contents/Info.plist 2>/dev/null)" != io.tailscale.ipn.macsys ]; then
          echo "warning: the Standalone Tailscale app isn't installed. Download it from https://pkgs.tailscale.com/stable/#macos" >&2
        elif ! /usr/bin/sudo -u ${config.system.primaryUser} /Applications/Tailscale.app/Contents/MacOS/Tailscale status --peers=false >/dev/null 2>&1; then
          echo "warning: Tailscale isn't connected. Connect or sign in from its menu bar icon" >&2
        fi
      '';
    };
}
