# jnixos

A single [NixOS module](macbook.nix) for an M1 MacBook running
[Aurora Minimal](https://github.com/aurora-silicon/nixos-aurora).
NixOS manages power, keyboard remapping, and Steam. Home Manager configures
Niri, Waybar, Fuzzel, Foot, and the desktop themes.

## Connect a running Mac

Clone over HTTPS as your normal user. Cloning and pulling this public
repository work without a GitHub login or an SSH key. If Git is missing,
run `nix shell nixpkgs#git` first.

```sh
git clone https://github.com/jsnelgro/jnixos.git ~/jnixos
cd ~/jnixos
diff -u /etc/nixos/macbook.nix macbook.nix
```

No output from `diff` means the files match. You're done. If they differ,
the lines marked `-` are from the installed copy and the lines marked `+`
are from Git. Keep any changes you made on the Mac before applying an update.

## Pull updates

The working copy lives in `~/jnixos`. The Mac still boots from the Aurora
flake in `/etc/nixos`. Pulling changes leaves the running system alone.

```sh
cd ~/jnixos
git pull --ff-only
diff -u /etc/nixos/macbook.nix macbook.nix
```

### Apply a reviewed change

Run these commands from `~/jnixos` after reviewing the diff. They back up
the installed module, copy only the new module, and build before switching.
The backup is replaced on each install.

```sh
sudo install -m 0600 /etc/nixos/macbook.nix /root/macbook.nix.previous &&
  sudo install -m 0644 macbook.nix /etc/nixos/macbook.nix &&
  sudo nixos-rebuild build --flake /etc/nixos#aurora &&
  sudo nixos-rebuild switch --flake /etc/nixos#aurora
```

If the build fails, the installed file has already changed. To restore the
previous file and reapply it, run this before another install.

```sh
sudo install -m 0644 /root/macbook.nix.previous /etc/nixos/macbook.nix &&
  sudo nixos-rebuild switch --flake /etc/nixos#aurora
```

## Desktop controls

| Action | How to use it |
| --- | --- |
| Find apps and system actions | Press ⌘ Space and start typing. |
| Switch between Auto and Dark | Press ⌃⌘T or click the theme icon in Waybar. |
| Choose a specific mode | Search for Set Auto Mode, Set Light Mode, or Set Dark Mode. |
| Check the current theme | Run `mac-theme status`. Auto follows the time zone's reference city offline. |
| Toggle gaming shortcuts | Search for Toggle Gaming Keys. ⌘ Space stays available in gaming mode. |

## Version control

Edit `macbook.nix` in the checkout. Test the change with the steps above,
then review what will be committed.

```sh
git add -- macbook.nix
git diff --cached
git commit -m "Adjust desktop preferences"
```

Local commits work offline. Publishing with `git push` requires GitHub
write access. You can also make changes from another signed-in device and
only pull on the Mac.

Keep account details, hardware identifiers, passwords, and keys out of
this public repository. The machine's `owner.nix`, `machine.nix`,
`flake.nix`, and `flake.lock` stay in `/etc/nixos`.

## Fresh install

Start with Aurora NixOS Minimal and complete first boot. Follow the
[setup comments at the top of the module](macbook.nix#L1-L38) to connect
Home Manager and the module to the installer-generated flake.
