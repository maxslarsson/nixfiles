{
  flake.darwinModules.maxlarsson.programs = {
    zsh.enable = true;
    fish.enable = true;
  };

  flake.nixosModules.maxlarsson.programs.fish.enable = true;

  flake.homeModules.cli =
    { pkgs, ... }:
    {
      xdg.enable = true;
      home.file.".hushlogin".text = "";

      programs.fish = {
        enable = true;
        interactiveShellInit = ''
          set fish_greeting # Disable greeting
          set -g fish_key_bindings fish_vi_key_bindings # Enable VIM keybinds
          set -g fish_color_command green
          set -g fish_color_error red
          ${pkgs.any-nix-shell}/bin/any-nix-shell fish | source # Use fish in nix-shell and nix develop
        '';
        shellAbbrs = {
          c = "clear";
          l = "ls -alh";
          v = "nvim";
          gg = "lazygit";
          gst = "git status";
          gss = "git status -s";
          ga = "git add";
          gaa = "git add --all";
          gc = "git commit -v";
          gcm = "git commit -m";
          gd = "git diff";
          gsw = "git switch";
          gswc = "git switch --create";
          gl = "git pull";
          gp = "git push";
          glog = "git log --oneline --decorate --graph";
        };
        functions.mdcd = "mkdir -p $argv; and cd $argv[-1]";
        # Starship's empty right prompt costs a second process per prompt.
        shellInitLast = "functions -e fish_right_prompt";
        plugins = with pkgs.fishPlugins; [
          # Gruvbox theme
          {
            name = "gruvbox";
            inherit (gruvbox) src;
          }
        ];
      };

      programs.starship = {
        enable = true;
        enableTransience = true;
        settings = {
          add_newline = false;
          format = "$hostname$directory$git_branch$git_state$nix_shell$cmd_duration$jobs$line_break$character";
          git_branch = {
            format = "[$branch]($style) ";
            style = "bright-green";
          };
          hostname.format = "[$hostname]($style) ";
          nix_shell = {
            format = "[$symbol]($style) ";
            symbol = "❄️";
          };
        };
      };
    };
}
