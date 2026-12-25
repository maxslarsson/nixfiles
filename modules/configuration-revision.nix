{ inputs, ... }:
let
  # Shown by nixos-version and darwin-version
  module.system.configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;
in
{
  flake.nixosModules.nix-settings = module;
  flake.darwinModules.nix-settings = module;
}
