{
  config,
  inputs,
  lib,
  ...
}:
{
  options.configurations = {
    home = lib.mkOption {
      type = lib.types.lazyAttrsOf (
        lib.types.submodule {
          options = {
            system = lib.mkOption { type = lib.types.str; };
            module = lib.mkOption { type = lib.types.deferredModule; };
          };
        }
      );
    };
  };

  config.flake = {
    homeConfigurations = lib.mapAttrs (
      name:
      { system, module }:
      inputs.home-manager.lib.homeManagerConfiguration {
        pkgs = import inputs.nixpkgs {
          inherit system;
          config.allowUnfree = true;
        };
        modules = [
          module
          {
            programs.fish.shellAbbrs.update = "git -C ~/dev/nixfiles pull && nh home switch ~/dev/nixfiles#${name} --ask";
          }
        ];
      }
    ) config.configurations.home;
  };
}
