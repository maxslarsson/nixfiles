{ inputs, ... }:
{
  imports = [ inputs.treefmt-nix.flakeModule ];

  perSystem.treefmt = {
    projectRootFile = "flake.nix";
    programs.nixfmt.enable = true;
    programs.stylua.enable = true;
    programs.prettier.enable = true;
    programs.statix.enable = true;
    programs.deadnix.enable = true;
    programs.actionlint.enable = true;
    programs.zizmor.enable = true;
  };
}
