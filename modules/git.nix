{
  flake.modules.homeManager.base = {
    programs.gh.enable = true;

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
