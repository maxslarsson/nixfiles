{ inputs, ... }:
{
  flake.darwinModules.base = {
    imports = [ inputs.home-manager.darwinModules.home-manager ];

    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
    };
  };

  flake.nixosModules.base = {
    imports = [ inputs.home-manager.nixosModules.home-manager ];

    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
    };
  };

  flake.homeModules.base = {
    news.display = "silent";
    xdg.enable = true;

    # Let Home Manager install and manage itself.
    programs.home-manager.enable = true;
  };
}
