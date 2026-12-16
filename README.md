# nixfiles

Nix config for my machines, all built from one flake.

- `macbook` is my Mac, on nix-darwin.
- `hermes` is a NixOS VM on Oracle Cloud. It runs [Hermes Agent](https://github.com/NousResearch/hermes-agent) on Claude Opus with a GPT fallback, plus a Rex terminal server.
- `personal` and `work` are standalone home-manager configs, for my Mac and a Linux machine at work.

Every machine gets fish with the tide prompt, Neovim, lazygit, Claude Code, and Codex, plus Ghostty where there's a screen. `macbook` and `hermes` share one tailnet. The Mac also gets Determinate Nix, Touch ID for sudo, and a pile of macOS defaults. It's all Gruvbox.

The layout follows the [dendritic pattern](https://github.com/mightyiam/dendritic). Every `.nix` file in `modules/` is a flake-parts module. Most configure one feature, like `git.nix` or `macos.nix`, for every machine that uses it. `modules/hosts/` and `modules/users/` define the machines.

## Setup

Clone to `~/dev/nixfiles`. Neovim reads its config from the checkout, so edits apply without a rebuild.

```sh
sudo darwin-rebuild switch --flake ~/dev/nixfiles#macbook
sudo nixos-rebuild switch --flake ~/dev/nixfiles#hermes
home-manager switch --flake ~/dev/nixfiles#work
```

After the first switch, `update` pulls and switches again.

On a new Mac, install Determinate Nix with a case-sensitive store before the first switch. `modules/determinate.nix` turns off `use-case-hack`, which is only safe on that kind of store.

```sh
curl -fsSL https://install.determinate.systems/nix | sh -s -- install macos --case-sensitive --extra-conf 'use-case-hack = false'
```

On a new Mac, install the [Standalone Tailscale app from Tailscale's package server](https://pkgs.tailscale.com/stable/#macos) and sign in. Avoid the App Store version. Nix doesn't install it, so each switch prints a warning until the app is installed and signed in.

Nix doesn't set the `maxlarsson` password. Both sudo and the serial console need it. On a new hermes, run `passwd maxlarsson` as root before the first switch or boot into this config. Once that config is active, no account can use sudo without the password, because root's password is locked. Use a different password from the Mac's.

On a new hermes, sign Hermes Agent in. The logins live in `/var/lib/hermes/.hermes/auth.json`, outside Nix.

```sh
hermes auth add anthropic --type oauth
hermes auth add openai-codex
```

On a new hermes, run `sudo tailscale up`, open the URL it prints, and sign in to the same tailnet as the Mac. Then disable key expiry for hermes in the Tailscale admin console. Otherwise the server drops off the tailnet when its node key expires, after 180 days by default.
