{ inputs, ... }:
{
  flake.darwinModules.maxlarsson = {
    imports = [ inputs.home-manager.darwinModules.home-manager ];

    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
    };
  };

  flake.nixosModules.maxlarsson = {
    imports = [ inputs.home-manager.nixosModules.home-manager ];

    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
    };
  };

  flake.homeModules.cli = {
    news.display = "silent";
    xdg.enable = true;

    # Let Home Manager install and manage itself.
    programs.home-manager.enable = true;
  };
}
