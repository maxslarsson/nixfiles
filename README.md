# nixfiles

Nix config for my machines, all built from one flake.

- `professor` is my Mac, on nix-darwin.
- `tokyo` is a NixOS VM on Oracle Cloud. It runs [Hermes Agent](https://github.com/NousResearch/hermes-agent) on Claude Opus with a GPT fallback, plus a Rex terminal server.
- `rio` is a headless Lenovo ThinkCentre M80q Gen 3 on NixOS. It runs Claude Code, experiments, and x86_64 builds.
- `work` is a standalone home-manager config for a Linux machine at work.

Every machine gets fish with a Starship prompt, Neovim, lazygit, Claude Code, and Codex, plus Ghostty where there's a screen. `professor`, `tokyo`, and `rio` share one tailnet. The Mac also gets Determinate Nix, Touch ID for sudo, and a pile of macOS defaults. It's all Gruvbox.

The Mac runs nixpkgs' Linux builder VM as the remote builder `linux-builder-vz`. It boots on the first build or `sudo ssh linux-builder-vz`, powers off after 10 idle minutes, and then gives its store's disk space back to macOS. Every Linux build goes to it. Determinate's Native Linux Builder is off, so a Linux build fails when the VM can't run it instead of falling back to a 1-CPU builder.

The layout follows the [dendritic pattern](https://github.com/mightyiam/dendritic). Every `.nix` file in `modules/` is a flake-parts module. Most configure one feature, like `git.nix` or `macos.nix`, for every machine that uses it. `modules/hosts/` has one file for each machine, named after its configuration.

Files in `modules/` add their settings to the shared modules below. A machine or home imports each module whose rule it meets.

| Module                                                    | Import it when                                                        | What it sets up                                                                                                    |
| --------------------------------------------------------- | --------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------ |
| `nixosModules.maxlarsson`, `darwinModules.maxlarsson`     | I log in to the machine.                                              | My account, its shell, and `homeModules.maxlarsson` through Home Manager                                           |
| `nixosModules.nix-settings`, `darwinModules.nix-settings` | I run Nix on the machine.                                             | Binary caches, Nix features, the configuration revision, a weekly upgrade on NixOS, and Determinate Nix on the Mac |
| `darwinModules.macos`                                     | The Mac should behave the way I like. It needs `maxlarsson`.          | Touch ID for sudo, the Dock, Finder, keyboard, and other macOS defaults                                            |
| `nixosModules.headless`                                   | Nobody is at the machine's keyboard.                                  | SSH, reboots after upgrades, going back to the last system that booted, and no emergency shell                     |
| `nixosModules.secure-boot`                                | Secure Boot is on, or I'm turning it on after installing NixOS.       | lanzaboote, creating and enrolling the Secure Boot keys, and `sbctl`                                               |
| `nixosModules.tailscale`, `darwinModules.tailscale`       | The machine is on my tailnet. On a Mac, it needs `maxlarsson`.        | Tailnet-only SSH and an optional exit node on NixOS, and a warning when disconnected                               |
| `darwinModules.linux-builder`                             | The Mac runs its Linux builds in a local VM. It needs `nix-settings`. | The VM and the build machine entry                                                                                 |
| `homeModules.cli`                                         | I work in the home. `homeModules.maxlarsson` already imports it.      | Fish, Neovim, Git, and command-line tools, with no Git identity                                                    |
| `homeModules.maxlarsson`                                  | Never directly. The system `maxlarsson` modules import it.            | `cli` and my Git identity                                                                                          |
| `homeModules.ghostty`                                     | The home is on a machine with a screen.                               | Ghostty and its font                                                                                               |

The Linux builder's guest imports none of them. It only accepts builds over SSH as `builder`, and the Mac already has the caches.

A setting for one machine goes in that machine's file. Any other setting goes in the module whose subject it matches. Add a module only when a setting matches none of them and a machine could do without it.

## Setup

Clone to `~/dev/nixfiles`. Neovim reads its config from the checkout, so edits apply without a rebuild.

```sh
sudo darwin-rebuild switch --flake ~/dev/nixfiles#professor
sudo nixos-rebuild switch --flake ~/dev/nixfiles#tokyo
sudo nixos-rebuild switch --flake ~/dev/nixfiles#rio
home-manager switch --flake ~/dev/nixfiles#work
```

After the first switch, `update` pulls and switches again.

tokyo and rio also switch to GitHub's `main` every Sunday at 04:00, or at the next boot if they were off. That undoes any configuration change you switched to but didn't merge. They reboot themselves when the kernel or initrd changes. If the new system fails to boot three times, the boot loader goes back to the one before it. Until you enroll rio's TPM, such a reboot leaves rio offline at the disk passphrase prompt.

On a new Mac, install Determinate Nix with a case-sensitive store before the first switch. `modules/nix-settings.nix` turns off `use-case-hack`, which is only safe on that kind of store.

```sh
curl -fsSL https://install.determinate.systems/nix | sh -s -- install macos --case-sensitive --extra-conf 'use-case-hack = false'
```

On a new Mac, install Rosetta before the first switch. The Linux builder runs x86_64 builds through it and won't start without it.

```sh
softwareupdate --install-rosetta --agree-to-license
```

On a new Mac, install the [Tailscale app from Tailscale's download page](https://tailscale.com/download/mac) and sign in. Nix doesn't install it, so each switch prints a warning until the app is installed and connected.

A new NixOS host creates `maxlarsson` with the password `changeme`. sudo and the serial console both ask for it, so run `passwd` after the first login. Each switch warns until you do. Use a different password from the Mac's.

tokyo and rio are exit nodes, because they set `services.tailscale.advertiseExitNode`. On a new one, run `sudo systemctl start tailscaled-set.service` after the first `sudo tailscale up`. The first `tailscale up` clears the exit node setting, and this service applies it again. If you skip it, the host isn't offered as an exit node until the next switch or boot. Then open the Machines page of the Tailscale admin console. From the host's menu, select **Edit exit node**, check **Allow exit node routing**, and select **Save**.

On a new tokyo, sign Hermes Agent in. The logins live in `/var/lib/hermes/.hermes/auth.json`, outside Nix.

```sh
hermes auth add anthropic --type oauth
hermes auth add openai-codex
```

On a new tokyo, run `sudo tailscale up`, open the URL it prints, and sign in to the same tailnet as the Mac. Then disable key expiry for tokyo in the Tailscale admin console. Otherwise the server drops off the tailnet when its node key expires, after 180 days by default.

On a new rio, attach a monitor and keyboard. In the firmware setup, turn Secure Boot off and set the machine to power on after a power loss. Then boot the NixOS installer from USB.

The first command below erases the whole disk, Windows included. Run `lsblk` before it and check that the disk is `/dev/nvme0n1`. disko asks you to choose a disk encryption passphrase. Keep it after the install. rio asks for it at every boot until you enroll the TPM, and again if the TPM is cleared.

```sh
sudo nix --extra-experimental-features "nix-command flakes" run github:nix-community/disko/latest -- --mode destroy,format,mount --flake github:maxslarsson/nixfiles#rio
sudo nixos-install --flake github:maxslarsson/nixfiles#rio --no-root-passwd
```

Unplug the USB stick, reboot, type the passphrase, and log in as `maxlarsson`. Change the password.

```sh
passwd
```

While you leave Secure Boot off, skip the Secure Boot and TPM steps below. If you enroll the TPM with Secure Boot off, it also releases the disk key to an OS that someone boots from a USB stick.

To turn Secure Boot on, put it into Setup Mode in the firmware setup and boot rio. In `modules/hosts/rio.nix`, import `nixosModules.secure-boot` and remove `enable = true` from `boot.loader.systemd-boot`, because lanzaboote installs systemd-boot itself. Merge the change to `main` before you switch. Otherwise the Sunday upgrade goes back to `main`'s unsigned boot files, which Secure Boot refuses to start. After the switch, check that rio created its Secure Boot keys and prepared them for the firmware. Both services must print `active`.

```sh
systemctl is-active generate-sb-keys.service prepare-sb-auto-enroll.service
```

Reboot. systemd-boot shows a countdown, enrolls the keys, and reboots again. Type the passphrase, log in, and check that the `Secure Boot` line says `enabled (user)`. If it says `disabled`, turn Secure Boot on in the firmware setup and check again.

```sh
bootctl status
```

Only then enroll the TPM, because enrolling the keys changes the Secure Boot state that the TPM checks. Then join the tailnet. The tailnet policy must define `tag:server` before `tailscale up` can use it.

```sh
sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7+15:sha256=0000000000000000000000000000000000000000000000000000000000000000 /dev/disk/by-partlabel/disk-main-luks
sudo tailscale up --advertise-tags=tag:server
```

From then on, the TPM unlocks the disk at boot, but only while Secure Boot is on with these keys. If someone turns Secure Boot off or boots another OS, the disk stays locked without the passphrase. The zeros are the value of PCR 15 before any disk is unlocked. They stop someone from booting rio with a disk of their own and then asking the TPM for the key to yours. A normal boot still asks for your login. This stops someone who steals rio and tries another OS, but not a skilled attacker with time and the hardware. There is no firmware password, so anyone can wipe rio by turning Secure Boot off in the firmware setup and booting an installer.

A BIOS update, a Secure Boot database update, or clearing the TPM can bring the passphrase prompt back. If it does, type the passphrase, check `bootctl status`, remove the old TPM enrollment, and enroll the TPM again.

```sh
sudo systemd-cryptenroll --wipe-slot=tpm2 /dev/disk/by-partlabel/disk-main-luks
sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7+15:sha256=0000000000000000000000000000000000000000000000000000000000000000 /dev/disk/by-partlabel/disk-main-luks
```

The keys of tagged nodes don't expire, so the key expiry step for tokyo doesn't apply.
