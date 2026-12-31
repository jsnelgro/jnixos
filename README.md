# jnixos

A personal desktop for an M1 MacBook running [Aurora NixOS Minimal](https://github.com/aurora-silicon/nixos-aurora).
[flake.nix](flake.nix) connects Aurora and Home Manager. [macbook.nix](macbook.nix)
contains the system and desktop features, including Niri, Waybar, Steam and theming.
Home Manager uses Aurora's pinned nixpkgs.

## Start here

Complete Aurora Minimal's first boot and sign in as the account you created.
Keep these files in place on the Mac.

| File | What the flake reads |
| --- | --- |
| `/etc/nixos/machine.nix` | Disk and partition identities, installer profile and system state version |
| `/etc/nixos/owner.nix` | The account, hostname and first-boot settings |

Keep the working configuration in `/etc/nixos` as a fallback. This checkout
doesn't use its flake or the old copy of `macbook.nix`. No edits, symlinks
or file copies into `/etc/nixos` are needed.

### Get the checkout

Use your regular login for Git. Public HTTPS pulls work without GitHub
credentials. If Git is missing, run `nix shell nixpkgs#git` first.

For a fresh checkout, run

```sh
git clone https://github.com/jsnelgro/jnixos.git ~/jnixos
cd ~/jnixos
```

If you already have the old checkout, back it up before the first pull.
This release starts tracking `flake.nix` and `flake.lock`. Git can overwrite
previously ignored copies of those files.

```sh
cd ~/jnixos &&
  backup=$(mktemp -d "$HOME/jnixos-backup.XXXXXXXX") &&
  cp -a "$HOME/jnixos" "$backup/" &&
  echo "Backup saved in $backup" &&
  git pull --ff-only
```

If Git reports conflicting changes or unrelated histories, stop and review
the backup. Keep any local customizations. Avoid force-resetting your copy.

### First boot from this repo

Review the checkout first. Aurora's owner file can be readable only by root,
so use `sudo` for NixOS here. The first build checks the full system without
activating it. The second command selects it for the next boot.

```sh
cd ~/jnixos &&
  sudo nixos-rebuild build --no-link --no-write-lock-file --flake .#aurora &&
  sudo nixos-rebuild boot --no-write-lock-file --flake .#aurora
```

A warning about skipping lock file writes for `machine` and `owner` is expected.
Reboot only after both succeed. If either fails, keep the current generation
running. You can choose a previous generation by pressing Esc at GRUB.

The flake detects the single normal account in Aurora Minimal's generated
`owner.nix`. On a multi-user system, select the account with
`macbook.user = "your-login";` in the local owner module before building.
Keep the checkout at `~/jnixos` under that account so Aurora can find it.

## Everyday use

Pull as your normal user, review the changes and apply them when ready.

```sh
cd ~/jnixos
git pull --ff-only
sudo nixos-rebuild switch --no-write-lock-file --flake .#aurora
```

Use `test` in place of `switch` to try a change without changing the boot
default. After booting the version from this repo, run `sudo aurora-update`
for channel updates. The flake sets `aurora.update.flake` to the checkout
and retains `channel-testing` and Aurora's history checks. The updater
changes this checkout's lock file and switches the system. For details,
see [Aurora updates](https://github.com/aurora-silicon/nixos-aurora/blob/main/docs/updates.md).

### Lock file and privacy

The public [flake.lock](flake.lock) pins Aurora, Home Manager and all their
dependencies. The rebuild commands above read the two local modules without
saving their paths and hashes in Git. Both modules enter the local Nix store.
Keep password hashes and secrets outside them.

`sudo aurora-update` writes the lock file and may add the two local hashes.
Review `git diff -- flake.lock` before committing updates. After changing either
installer file or reinstalling Aurora, refresh any saved hashes before rebuilding.

```sh
cd ~/jnixos
sudo nix flake update machine owner --refresh
```

Stage desktop changes with `git add -- macbook.nix`. Keep the contents of
`owner.nix` and `machine.nix` out of the public repository. Pushing requires
GitHub write access.

## Desktop controls

| Action | How to use it |
| --- | --- |
| Find apps and system actions | Press ⌘ Space and start typing. |
| Switch between Auto and Dark | Press ⌃⌘T or click the theme icon in Waybar. |
| Choose a specific mode | Search for Set Auto Mode, Set Light Mode, or Set Dark Mode. |
| Check the current theme | Run `mac-theme status`. Auto follows the time zone's reference city offline. |
| Toggle gaming shortcuts | Search for Toggle Gaming Keys. ⌘ Space stays available in gaming mode. |
