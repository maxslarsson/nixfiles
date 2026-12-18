{
  flake.modules.homeManager.base = {
    programs.gh = {
      enable = true;
      # gh only adds its default aliases when config.yml is missing, and Home Manager writes one
      settings.aliases.co = "pr checkout";
    };

    programs.git = {
      enable = true;
      lfs.enable = true;

      settings = {
        pull.rebase = true;
        rebase.autoStash = true;
        rerere.enabled = true;
        merge.tool = "nvimdiff";

        # Sign with an SSH key. Hosts opt in by setting user.signingkey, commit.gpgsign, and tag.gpgsign
        gpg.format = "ssh";
      };

      ignores = [
        ".direnv"
        ".envrc"
        ".DS_Store"
        "ehthumbs.db"
        "Icon\r\r"
        "Thumbs.db"
      ];
    };

    programs.lazygit.enable = true;
  };
}
