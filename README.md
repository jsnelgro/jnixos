# jnixos · Hyprland trial

Hyprland and stock Niri share one Home Manager profile on an M1 MacBook running
[Aurora NixOS Minimal](https://github.com/aurora-silicon/nixos-aurora).
The desktop lives in [macbook.nix](macbook.nix). Aurora manages the hardware,
accounts, bootloader, system packages and update channel.

## Try it from an existing jnixos installation

Keep the existing import in `/etc/nixos/owner.nix`. From a clean checkout, run

```sh
cd ~/jnixos
git fetch origin
git switch hyprland
git pull --ff-only
./deploy boot
```

Reboot after the build succeeds. At the text login, sign in normally for
Hyprland or press **F3** to select stock Niri for that login. Log out with
⌘ Shift Q to try the other session. The branch shares your theme, bar,
shortcuts, app launcher, lock screen and Steam setup between desktops.
Only Hyprland starts Hyprshell.

To leave the trial, run the following and reboot after a successful build.

```sh
cd ~/jnixos
git switch main
./deploy boot
```

If the trial fails to boot, press Esc at GRUB and select the previous
generation. Deploy `main` again to restore the files in `/etc/nixos/jnixos`
before using `aurora-update`. Switching Git branches alone only changes the
working copy.

## One-time setup

Start with Aurora Minimal after first boot. Keep its generated
`/etc/nixos/flake.nix`, `flake.lock`, `machine.nix` and account settings.
Use your normal account for Git. For a fresh checkout, run

```sh
git clone --branch hyprland https://github.com/jsnelgro/jnixos.git ~/jnixos
cd ~/jnixos
```

For an existing checkout, run `cd ~/jnixos && git pull --ff-only` instead.
If you copied the installer files into the checkout before this repo tracked
`flake.nix` and `flake.lock`, back up the directory first.

**Coming from the earlier setup?** If you manually added Home Manager,
`./macbook.nix` and `macbook.user` to the system flake, undo those additions
before enabling this import. Keep Aurora's own modules, inputs and overlays.
Remove any previous custom `aurora.update.flake` override so Aurora uses
`/etc/nixos#aurora`. If you only used the standalone checkout, the original
system flake already works as is.

Run `id -un` to get your login, then `sudoedit /etc/nixos/owner.nix`.
Add **one line** inside the existing module, replacing `your-login`.
If there is an `imports` list, append the parenthesized expression to it.

```nix
imports = [ (import ./jnixos { user = "your-login"; }) ];
```

Keep the original user, wheel membership, hostname and first-boot settings.
From the checkout, build the system and select it for the next boot.

```sh
./deploy boot
```

Reboot only after the command succeeds. For recovery, press Esc at GRUB and
choose the previous generation.

## Everyday use

```sh
cd ~/jnixos
git pull --ff-only
./deploy
```

Review changes before deploying. [deploy](deploy) installs the working copies
of three tracked files in `/etc/nixos/jnixos` and runs
`sudo nixos-rebuild switch --flake /etc/nixos#aurora`. Edit them in Git.
The next deploy replaces the installed copies.

| File | Role |
| --- | --- |
| [default.nix](default.nix) | Connects Home Manager to your local account |
| [macbook.nix](macbook.nix) | System and desktop features |
| [flake.lock](flake.lock) | Supplies the Home Manager revision and hash |

The module uses Aurora's nixpkgs. The system lock stays at
`/etc/nixos/flake.lock`. Use `sudo aurora-update` for Aurora channel updates.
No custom flake flags are needed. The standalone [flake.nix](flake.nix)
remains available for existing users and is not deployed.

Use `./deploy build` to build without activating, `./deploy test` to try
the system until reboot, or `./deploy boot` to select the next boot. All
three install the module files first. If a build fails, correct or revert
the change in your checkout and deploy again before the next Aurora update.

Keep the installer modules and credentials private. If you previously ran
`git init` inside `/etc/nixos`, the outer flake may omit new untracked files.
Preserve any local work and restore the original non-Git installer directory
before using this workflow. Git belongs in `~/jnixos`.

## Hyprland trackpad

| Gesture | Action |
| --- | --- |
| Scroll with two fingers | Classic scrolling. Move down to scroll down the page. |
| Rest three fingers, then move | Drag files, select text or drag a title bar without clicking. |
| Hold ⌘ and drag three fingers | Move a window from anywhere inside it. |
| Swipe four fingers horizontally | Pan through columns in the scrolling layout. |
| Swipe four fingers vertically | Toggle the workspace overview on release. |

Switch workspaces with Ctrl+Left or Ctrl+Right in apps. Use Ctrl+Option+Left
or Ctrl+Option+Right on an empty workspace.

Hyprland uses native libinput three-finger drag and its built-in
`scroll_move` gesture. **Ctrl+Up** also toggles the Hyprshell overview.
It shows workspace layouts with app icons and titles. The overview does
not follow your fingers like Niri's. HyprExpo requires compositor hooks
that are unavailable on ARM64. No compositor plugins or local gesture
patches are used.

The Niri fallback uses its upstream three-finger swipes for columns and
workspaces, and four fingers vertically for overview. Two-finger scrolling
is classic in both sessions. The patched Niri setup stays on `main`.

This branch targets Aurora's Hyprland 0.57.2 and Hyprshell 4.10.11.
To check a running Hyprland session, use `hyprctl configerrors`,
`hyprctl getoption input:touchpad:drag_3fg` (expected value 1) and
`systemctl --user status hyprshell mac-keys-bridge`. The bridge stops
intentionally while Gaming Keys is on.

## Desktop controls

| Action | How to use it |
| --- | --- |
| Find apps and system actions | Press ⌘ Space and start typing. |
| Switch between Auto and Dark | Press ⌃⌘T or click the theme icon in Waybar. |
| Choose a specific mode | Search for Set Auto Mode, Set Light Mode, or Set Dark Mode. |
| Check the current theme | Run `mac-theme status`. Auto follows the time zone's reference city offline. |
| Toggle gaming shortcuts | Search for Toggle Gaming Keys. ⌘ Space stays available in gaming mode. |
