{
  flake.modules.darwin.base.programs = {
    zsh.enable = true;
    fish.enable = true;
  };

  flake.modules.nixos.base.programs.fish.enable = true;

  flake.modules.homeManager.base =
    { lib, pkgs, ... }:
    {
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
        plugins = with pkgs.fishPlugins; [
          # Gruvbox theme
          {
            name = "gruvbox";
            inherit (gruvbox) src;
          }
          # Prompt
          {
            name = "tide";
            inherit (tide) src;
          }
        ];
      };

      # `tide` is a fish function, so call it via fish. TERM=dumb silences its `clear`.
      home.activation.configureTide = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run ${pkgs.fish}/bin/fish -c '
          set -gx TERM dumb
          tide configure --auto \
            --style=Lean \
            --prompt_colors="16 colors" \
            --show_time=No \
            --lean_prompt_height="Two lines" \
            --prompt_connection=Disconnected \
            --prompt_spacing=Compact \
            --icons="Few icons" \
            --transient=Yes
        '
      '';
    };
}
