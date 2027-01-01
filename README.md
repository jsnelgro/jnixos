# jnixos

Niri, Home Manager, Steam and desktop theming for an M1 MacBook running
[Aurora NixOS Minimal](https://github.com/aurora-silicon/nixos-aurora).
The desktop lives in [macbook.nix](macbook.nix). Aurora manages the hardware,
accounts, bootloader, system packages and update channel.

## One-time setup

Start with Aurora Minimal after first boot. Keep its generated
`/etc/nixos/flake.nix`, `flake.lock`, `machine.nix` and account settings.
Use your normal account for Git. For a fresh checkout, run

```sh
git clone https://github.com/jsnelgro/jnixos.git ~/jnixos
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

## Browsers

Firefox opens links by default. Use **⌘ Space → Helium** for Chromium-based
testing. Both browsers use the same tab and developer tools shortcuts.

To check an Xbox controller, open [Gamepad Tester](https://hardwaretester.com/gamepad)
in Helium and press **A**. Moving the right stick should change axes 2 and 3.
The left and right triggers should change B6 and B7.

Helium uses the [official ARM64 Linux release](https://github.com/imputnet/helium-linux/releases/latest).
For security updates, bump the version and the ARM64 tarball hash together in
`helium.home` in [macbook.nix](macbook.nix) and redeploy. Aurora updates
leave this pin unchanged.

## Automatic time zone

When you connect to a network, GeoClue asks [BeaconDB](https://beacondb.net/)
for a city-level estimate based on your public IP. Nearby Wi-Fi identifiers
and cellular data are excluded. BeaconDB's [privacy notice](https://beacondb.net/privacy/)
describes its access logs. The Mac maps the estimate to a time zone locally
and keeps the last zone while offline.

Hover over the clock to see the zone and UTC offset, or run
`timedatectl show -p Timezone --value` for its full name. **Auto** recalculates
daylight using the zone's reference city when the zone changes. Manually
selected Light or Dark stays selected.

A VPN or a network routed through another region can give the wrong zone.
To retry after reconnecting, run `sudo systemctl restart automatic-timezoned`.
For manual control, set `macbook.automaticTimeZone = false;` in your NixOS
configuration and redeploy. You can then use `sudo timedatectl set-timezone`
with a zone from `timedatectl list-timezones`.

## Audio outputs

WirePlumber prefers plugged-in wired headphones, then the MacBook speakers,
then HDMI or USB-C DisplayPort. With the speakers selected, connecting a
monitor keeps audio on the Mac. Plugging in headphones switches to the jack.
Unplugging them restores the previous available output.

To use a monitor for sound, click the volume icon and choose it under
**Output Devices**. WirePlumber remembers explicit choices ahead of automatic
priorities. If a previously selected monitor keeps taking over, select
**MacBook Pro Speakers** there once with headphones unplugged.

Aurora manages speaker protection and stores the tuning on the Mac.
If the speakers stay silent on a fresh install, follow
[Aurora's speaker setup](https://aurorasilicon.org/nixos-aurora/docs/speakerguardd-v2/)
while online. A working setup needs no repeat tuning after deploying.

## Play the Akai MPK261

With the desktop logged in, connect the MPK261 over USB, turn it on and
play. It also works if the keyboard is already connected when you log in.
Sound goes to the current PipeWire output. The synth sleeps after notes
fade and stops on unplug. After the Mac wakes, it reconnects automatically
as soon as the keyboard is available. Each connection, including wake,
starts on **047 · Synth Pad**.

Press **Program Change** on the keyboard, choose the plain Program Change
page, highlight **Program Number** with the up/down buttons and turn the
**Value** dial. Numbers 000–127 select the [KR-106](https://kayrock.org/kr106/)
factory sounds. The MPK's **Preset** button changes controller mappings.

| Program | Sound |
| --- | --- |
| 000 | Brass |
| 004 | Moving Strings |
| 014 | E Piano I |
| 031 | Synth Bass I |
| 047 | Synth Pad |
| 074 | Orchestral Pad |

The six-voice synth responds to velocity, pitch bend, modulation and a
sustain pedal. Keys and Program Change work on any channel of USB A or B.
The following extras use the MPK261's LiveLite controller mapping.

| Control | Action |
| --- | --- |
| Rewind / Fast Forward | Previous / next sound, wrapping at either end |
| Stop | Release all notes and sustain |
| K1–K4 | Filter cutoff, resonance, envelope amount and filter modulation |
| K5–K8 | Sub oscillator, noise, pulse width and LFO rate |
| F1 | Synth volume |
| F2–F5 | Attack, decay, sustain and release |

If the keyboard was connected during the first deploy, reconnect it once.
If it goes silent later, check the output volume. To reconnect just the
synth without unplugging the keyboard, run `systemctl --user restart mpk261.path`.
For diagnostics, run `systemctl --user status mpk261.path mpk261.service`.
If `/dev/snd/mpk261` is missing, try a powered USB hub.
[Akai documents an M1 USB issue on older firmware](https://support.akaipro.com/en/support/solutions/articles/69000831517-akai-pro-mpk249-and-mpk261-updating-firmware-for-m1-compatibility).
To use the controller without the automatic synth, set `macbook.mpk261 = false;`
in your NixOS configuration and redeploy.

## Window controls

Hold **Caps Lock** and press **Space** to open **Window Controls**.
Type an action or a key to filter the list. Return runs the selection
and Esc closes it. The same menu is in **⌘ Space** and the top bar.

Keep Caps held. **W/A/S/D** point up, left, down and right. **Shift**
moves the selection and **Option** resizes it.

| While holding Caps | What happens |
| --- | --- |
| W / A / S / D | Focus a neighbor. At the edge, focus continues onto the next display. |
| Shift + A / D | Move the whole column left or right. |
| Shift + W / S | Move the window up or down within its stack. |
| Option + A / D | Make the column narrower or wider in 5% steps. |
| Option + W / S | Make the window taller or shorter in 5% steps. |
| Arrow keys | Go straight to the display in that direction. |
| Shift + arrow keys | Send just the focused window to that display and follow it. |
| Q / E | Join the column on the left or right. If already stacked, split out in that direction. |
| R / Shift + R | Cycle through half, two-thirds and full width, or restore automatic height. |
| C / V | Center the window or toggle between floating and tiled. |
| M / F | Toggle maximum column width or fullscreen. |

For example, **Caps + Shift + ↑** sends a window to the screen above
the MacBook. **Caps + ↓** returns focus to the laptop, leaving the window
above. To bring it back instead, use **Caps + Shift + ↓** while it has focus.

For free positioning, press **Caps + V**. Shift + WASD now nudges the
floating window and Option + WASD resizes it, still with Caps held.
Hold a direction to keep moving or resizing.

The existing ⌘ shortcuts still work. **Toggle Gaming Keys** restores
normal Caps Lock and releases the Caps shortcuts until you switch back.

## Displays

With the MacBook open and one external display active, the first login
centers the external display above the laptop. If you connect it after
login, press **⌘ Space** and open **Displays** to set the initial layout.
Move the pointer up through the shared edge to reach the external screen.

To rearrange screens, open **Displays**, drag the rectangles so their edges
touch, then click **Apply** and **Keep**. You can also use the bar's
**Menu → Displays**. No rebuild is needed.

Niri reads the layout from `~/.config/niri/monitor.kdl` in both normal and
gaming mode. It stays local across rebuilds. The automatic placement only
runs when that file is absent. If you change ports or monitors, use
**Displays** to adjust the saved positions.

## Trackpad

| Gesture | Action |
| --- | --- |
| Scroll with two fingers | Classic scrolling. Move down to scroll down the page. |
| Rest three fingers, then move | Drag files or select text without clicking. |
| Drag a title bar with three fingers | Move the window in any direction, including sideways. |
| Hold ⌘ and drag three fingers | Move a window from anywhere inside it. |
| Swipe four fingers horizontally | Scroll through Niri columns. |
| Swipe four fingers vertically | Open or close the overview. |

Switch workspaces with Ctrl+Left or Ctrl+Right in apps. Use Ctrl+Option+Left
or Ctrl+Option+Right on an empty workspace.

Mouse drags on title bars also move windows. Tiled windows resist a
short pull before detaching. Holding a drag at the left or right screen
edge still scrolls to let you drop a window into an off-screen column.

Niri 26.04 needs a small patch for these gestures. The first deploy and
any patch changes rebuild Niri locally. **Log out and back in** to start
the new compositor. If Aurora ships another Niri version, the build warns
and uses its stock gestures until the patch is reviewed. Classic scrolling
stays enabled.

## Desktop controls

| Action | How to use it |
| --- | --- |
| Find apps and system actions | Press ⌘ Space and start typing. |
| Open Neovim | Run `nvim` in a terminal. |
| Switch between Auto and Dark | Press ⌃⌘T or click the theme icon in Waybar. |
| Choose a specific mode | Search for Set Auto Mode, Set Light Mode, or Set Dark Mode. |
| Check the current theme | Run `mac-theme status`. Auto follows the time zone's reference city offline. |
| Toggle gaming shortcuts | Search for Toggle Gaming Keys. ⌘ Space stays available in gaming mode. |
