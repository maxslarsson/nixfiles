{
  flake.modules.nixos.base.nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    # Lets nixos-rebuild --target-host copy closures from the Mac
    trusted-users = [ "@wheel" ];
  };
}
