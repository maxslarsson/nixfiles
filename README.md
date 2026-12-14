# Nix Files

A [dendritic](https://github.com/mightyiam/dendritic) flake. Every `.nix` file under `modules/` is a [flake-parts](https://flake.parts) module, loaded by [import-tree](https://github.com/denful/import-tree) (paths containing `/_` are skipped).

Files are named by feature, not by configuration class. A feature contributes to every class it touches, e.g. `shell.nix` sets `flake.modules.darwin.base` and `flake.modules.homeManager.base`. A feature that needs a flake-parts module imports it itself, e.g. `formatter.nix` imports treefmt-nix's.

### Layout

- `flake.nix`: inputs, systems, and the flake-parts module for `flake.modules`
- `modules/configurations.nix`: declares `configurations.darwin.<name>`, `configurations.nixos.<name>`, and `configurations.home.<name>`, and generates `darwinConfigurations`, `nixosConfigurations`, and `homeConfigurations` from them (importing the nix-darwin and home-manager flake-parts modules)
- `modules/dev-shell.nix`: the dev shell for this repo
- `modules/formatter.nix`: [treefmt-nix](https://github.com/numtide/treefmt-nix) config for `nix fmt` and its flake check
- `modules/hosts/`: one file per machine (`macbook`, `hermes`), setting `configurations.darwin.<name>` or `configurations.nixos.<name>`
- `modules/users/`: one file per home (`personal`, `work`), setting `configurations.home.<name>`, plus its system account on hosts that create one
- `modules/ghostty.nix`: `homeManager.ghostty`, which stays out of `base` so that `hermes` doesn't get Ghostty or its font. `macbook` and the `personal` and `work` homes import it
- everything else: features that feed the `base` modules

The repo must be cloned to `~/dev/nixfiles`: `~/.config/nvim` links to `modules/neovim/nvim` in the checkout, so config edits apply without a rebuild.

### Applying

```sh
sudo darwin-rebuild switch --flake ~/dev/nixfiles#macbook
sudo nixos-rebuild switch --flake ~/dev/nixfiles#hermes
home-manager switch --flake ~/dev/nixfiles#work
```

On a Mac, install Determinate Nix with a case-sensitive store before the first switch. `modules/determinate.nix` sets `use-case-hack = false`, which is safe only on a case-sensitive store:

```sh
curl -fsSL https://install.determinate.systems/nix | sh -s -- install macos --case-sensitive --extra-conf 'use-case-hack = false'
```

After the first switch, the fish abbreviation `update` pulls and re-switches the same configuration with [nh](https://github.com/nix-community/nh). `configurations.nix` adds it to every configuration.

### Installing hermes

`hermes` is an Oracle Cloud VM. `modules/hosts/hermes.nix` imports nixpkgs' `virtualisation/oci-common.nix`, which mounts `/` from the filesystem labeled `nixos` and `/boot` from the one labeled `ESP`. A reinstall needs a disk with those labels. nixpkgs' `virtualisation/oci-image.nix` builds an Oracle Cloud image with that layout.

Build hermes's system on hermes, not on the Mac. The Mac's Linux builder cannot build the initrd, because the Mac's Nix store is case-insensitive.

Clone this repo to `~/dev/nixfiles` on hermes so that `update` works.

Sign Hermes Agent in to the Claude and ChatGPT subscriptions on hermes. Each command prints a URL to open in a browser on any machine:

```sh
hermes auth add anthropic --type oauth
hermes auth add openai-codex
```

The logins are stored in `/var/lib/hermes/.hermes/auth.json` and not in Nix, so a reinstall needs them again.
