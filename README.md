# nixfiles

Nix config for my machines, all built from one flake.

- `macbook` is my Mac, on nix-darwin.
- `hermes` is a NixOS VM on Oracle Cloud. It runs [Hermes Agent](https://github.com/NousResearch/hermes-agent) on Claude Opus with a GPT fallback, plus a Rex terminal server.
- `rio` is a headless Lenovo ThinkCentre M80q Gen 3 on NixOS. It runs Claude Code, experiments, and x86_64 builds.
- `personal` and `work` are standalone home-manager configs, for my Mac and a Linux machine at work.

Every machine gets fish with a Starship prompt, Neovim, lazygit, Claude Code, and Codex, plus Ghostty where there's a screen. `macbook`, `hermes`, and `rio` share one tailnet. The Mac also gets Determinate Nix, Touch ID for sudo, and a pile of macOS defaults. It's all Gruvbox.

The Mac runs nixpkgs' Linux builder VM as the remote builder `linux-builder-vz`. It boots on the first build or `sudo ssh linux-builder-vz`, powers off after 10 idle minutes, and then gives its store's disk space back to macOS. Every Linux build goes to it. Determinate's Native Linux Builder is off, so a Linux build fails when the VM can't run it instead of falling back to a 1-CPU builder.

The layout follows the [dendritic pattern](https://github.com/mightyiam/dendritic). Every `.nix` file in `modules/` is a flake-parts module. Most configure one feature, like `git.nix` or `macos.nix`, for every machine that uses it. `modules/hosts/` and `modules/users/` define the machines.

## Setup

Clone to `~/dev/nixfiles`. Neovim reads its config from the checkout, so edits apply without a rebuild.

```sh
sudo darwin-rebuild switch --flake ~/dev/nixfiles#macbook
sudo nixos-rebuild switch --flake ~/dev/nixfiles#hermes
sudo nixos-rebuild switch --flake ~/dev/nixfiles#rio
home-manager switch --flake ~/dev/nixfiles#work
```

After the first switch, `update` pulls and switches again.

On a new Mac, install Determinate Nix with a case-sensitive store before the first switch. `modules/determinate.nix` turns off `use-case-hack`, which is only safe on that kind of store.

```sh
curl -fsSL https://install.determinate.systems/nix | sh -s -- install macos --case-sensitive --extra-conf 'use-case-hack = false'
```

On a new Mac, install Rosetta before the first switch. The Linux builder runs x86_64 builds through it and won't start without it.

```sh
softwareupdate --install-rosetta --agree-to-license
```

On a new Mac, install the [Tailscale app from Tailscale's download page](https://tailscale.com/download/mac) and sign in. Nix doesn't install it, so each switch prints a warning until the app is installed and connected.

A new NixOS host creates `maxlarsson` with the password `changeme`. sudo and the serial console both ask for it, so run `passwd` after the first login. Each switch warns until you do. Use a different password from the Mac's.

On a new hermes, sign Hermes Agent in. The logins live in `/var/lib/hermes/.hermes/auth.json`, outside Nix.

```sh
hermes auth add anthropic --type oauth
hermes auth add openai-codex
```

On a new hermes, run `sudo tailscale up`, open the URL it prints, and sign in to the same tailnet as the Mac. Then disable key expiry for hermes in the Tailscale admin console. Otherwise the server drops off the tailnet when its node key expires, after 180 days by default.

On a new rio, attach a monitor and keyboard. In the firmware setup, turn off Secure Boot and set the machine to power on after a power loss. Then boot the NixOS installer from USB.

The first command below erases the whole disk, Windows included. Run `lsblk` before it and check that the disk is `/dev/nvme0n1`. disko asks you to choose a disk encryption passphrase. Keep it after the install, because clearing the TPM brings the passphrase prompt back.

```sh
sudo nix --extra-experimental-features "nix-command flakes" run github:nix-community/disko/latest -- --mode destroy,format,mount --flake github:maxslarsson/nixfiles#rio
sudo nixos-install --flake github:maxslarsson/nixfiles#rio --no-root-passwd
```

Reboot, type the passphrase, and log in as `maxlarsson`. Then change the password, enroll the TPM, and join the tailnet. The tailnet policy must define `tag:server` before `tailscale up` can use it.

```sh
passwd
sudo systemd-cryptenroll --tpm2-device=auto /dev/disk/by-partlabel/disk-main-luks
sudo tailscale up --advertise-tags=tag:server
```

From then on, the TPM unlocks the disk by itself at every boot. The enrollment binds to no PCRs, which is the default. Encryption therefore protects a drive that is removed from rio, not a stolen rio. The keys of tagged nodes don't expire, so the key expiry step for hermes doesn't apply.
