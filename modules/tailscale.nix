{
  flake.modules.nixos.base = {
    services.tailscale.enable = true;
  };

  flake.modules.darwin.base = {
    system.activationScripts.postActivation.text = ''
      if [ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' /Applications/Tailscale.app/Contents/Info.plist 2>/dev/null)" != io.tailscale.ipn.macsys ]; then
        echo "warning: the Standalone Tailscale app isn't installed. Download it from https://pkgs.tailscale.com/stable/#macos" >&2
      fi
    '';
  };
}
