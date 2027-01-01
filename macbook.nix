# Aurora Minimal · M1 MacBook · NixOS + Home Manager
#
# The import in Aurora's owner.nix supplies the login. default.nix connects
# Home Manager and this module. Keep the installer files in /etc/nixos.
# See README.md for first boot, updates and recovery from ~/jnixos.
#
# Maintenance and sign-in
#   Weekly cleanup retains eight system generations including the current
#   one, plus any newer than the active profile. Only the system profile is
#   pruned. Store optimisation runs on AC. Aurora updates stay manual.
#   To enroll Touch ID run fprintd-enroll after password login. At the lock
#   screen press Return, then touch the sensor. Set macbook.touchID = false
#   for password-only unlock if the fingerprint prompt slows you down.
#
# Appearance
#   The system finds its time zone from the public IP via BeaconDB. Set
#   macbook.automaticTimeZone = false to keep the zone under manual control.
#   Auto calculates daylight at the time zone's reference city offline.
#   Check the zone with timedatectl. Zones without a city use 07:00–19:00.
#   Ctrl+Cmd+T or the bar icon switches Auto ◐ ↔ Dark ☾. From Light ☀ it
#   goes to Dark. Hover to see the current mode and the palette in use.
#   Cmd+Space > Set Auto Mode, Set Light Mode, Set Dark Mode or Toggle Auto / Dark.
#   mac-theme accepts auto, light, dark, toggle and status. Your choice
#   persists across logins. Switching needs no rebuild or network access.
#   Swaylock picks up the wallpaper and indicator colors on each new lock.
#
# Cmd+Space searches applications and actions together. Type Calculator,
# Displays, Emoji, Clipboard History, Do Not Disturb, Night Tint, Gaming Keys,
# Process Monitor, Keyboard Shortcuts, or System Controls, then press Return.
# In gaming mode use Cmd+Space and select Toggle Gaming Keys to switch back.
# The top bar's Menu also works. Aurora GameMode runs independently.
#
# Shortcuts (Cmd is Super, Option is Alt)
#   Cmd+Space           Search              Ctrl+Cmd+T         Auto / Dark
#   Cmd+Return          Open Foot           Cmd+Shift+H        Home folder
#   Cmd+Tab             App picker (Return) Cmd+grave          Same app windows
#   Option+Tab          All windows         Space in Files     Preview
#   Cmd+Q / Cmd+W       Close app / tab     Cmd+Ctrl+Q         Lock screen
#   Cmd+M / Cmd+H       Hide window / app   Cmd+Shift+M        Show Hidden
#   Cmd+Option+M        Move back to Main   Cmd+Ctrl+F         Fullscreen
#   Ctrl+Up             Overview            Ctrl+Left / Right  Change space in apps
#   Ctrl+Option+Left / Right                Change space even on an empty desktop
#   Caps+Space          Window controls     Caps+W/A/S/D       Focus by direction
#   Caps+Shift+W/A/S/D  Move                Caps+Option+W/A/S/D Resize
#   Caps+arrows         Focus display       Add Shift          Send window
#   Cmd+Ctrl+arrows     Focus tiles         Add Shift          Move tiles
#   Cmd+Ctrl+R          Cycle widths        Cmd+Ctrl+V         Float / tile
#   Cmd+Shift+3 / 4 / 5 Capture screen / selection / window
#   Cmd+arrows          Line / document     Option+Left/Right  Word
#   Cmd+C / V           Copy / paste        Ctrl+C in Foot     Interrupt
#   Cmd+Shift+Q         End the session after confirmation
#
# Emoji, calculator and clipboard results are copied. Paste with Cmd+V.
# Cmd+Shift+V goes to the app as Ctrl+Shift+V, as does Cmd+Option+Shift+V.
# Clipboard history lives in the session runtime directory. Untagged
# secrets may be saved. Use Menu > Clear history or set macbook.clipboardItems = 0.
# Night tint can affect screenshots.
#
# Steam downloads Valve's client on first launch. Select the bundled
# Aurora-Proton in each Windows game's Properties > Compatibility.
#
# https://aurorasilicon.org/nixos-aurora/docs/modules/
# https://aurorasilicon.org/nixos-aurora/docs/gaming/
{ config, lib, ... }:

let
  inherit (lib) mkOption types;
  cfg = config.macbook;
  inherit (cfg) theme clipboardItems;
  modes = [ "dark" "light" ];
  forModes = f: lib.genAttrs modes (mode: f mode theme.${mode});
  fallbackMode = if theme.defaultMode == "light" then "light" else "dark";
  fallback = theme.${fallbackMode};
  active = ".local/state/macbook-theme/current";

  # A palette can be overridden one color at a time from owner.nix.
  palette = defaults: lib.mapAttrs (key: default: mkOption {
    inherit default;
    type = if lib.elem key [ "gtk" "icons" ] then types.str
           else types.strMatching "[0-9a-fA-F]{6}";
  }) defaults;

  # User-facing options. Each default can be overridden in owner.nix.
  preferences = {
    user = mkOption {
      type = types.nonEmptyStr;
      description = "Aurora login created at first boot";
    };
    generations = mkOption { type = types.addCheck types.int (n: n >= 2); default = 8; };
    touchID = mkOption { type = types.bool; default = true; };
    mpk261 = mkOption {
      type = types.bool;
      default = true;
      description = "Play a KR-106 from a connected Akai MPK261 during the desktop session.";
    };
    automaticTimeZone = mkOption {
      type = types.bool;
      default = true;
      description = "Update the system time zone using IP geolocation on network changes.";
    };
    clipboardItems = mkOption { type = types.ints.unsigned; default = 50; };
    theme = {
      defaultMode = mkOption { type = types.enum ([ "auto" ] ++ modes); default = "auto"; };
      systemAccent = mkOption {
        type = types.enum [ "blue" "teal" "green" "yellow" "orange" "red" "pink" "purple" "slate" ];
        default = "teal";
      };
      dark = palette {
        gtk = "Adwaita-dark";
        icons = "Papirus-Dark";
        background = "111820"; surface = "18212c"; panel = "151e29";
        text = "e3ebf4"; muted = "a4b6c8"; accent = "8ddbc9";
        selection = "304451"; border = "435360";
        warning = "f9c67f"; critical = "ff938d";
      };
      light = palette {
        gtk = "Adwaita";
        icons = "Papirus-Light";
        background = "edf2f5"; surface = "ffffff"; panel = "f8fbfc";
        text = "182635"; muted = "506478"; accent = "006b5e";
        selection = "d6eee9"; border = "acc0ca";
        warning = "8e5100"; critical = "b12939";
      };
    };
  };

  # Shared constructors for the user modules.
  command = hm: name: "${hm.home.profileDirectory}/bin/mac-${name}";
  action = name: icon: exec: keywords: {
    inherit name icon exec;
    categories = [ "Utility" ];
    settings.Keywords = lib.concatStringsSep ";" keywords + ";";
  };
  sessionService = description: exec: {
    Unit = {
      Description = description;
      PartOf = [ "graphical-session.target" ];
      After = [ "niri.service" ];
      ConditionEnvironment = "NIRI_SOCKET";
    };
    Service = {
      ExecStart = exec;
      Slice = "session.slice";
      Restart = "on-failure";
      RestartSec = 2;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  # Each named feature below is a top-level module. Nix merges its deferred
  # NixOS and Home Manager contributions before either profile is evaluated.
  features = {
    profile = { config, ... }:
      let userProfile = config.home; in {
        nixos = { config, pkgs, ... }: {
          assertions = [
            {
              assertion = config.aurora.desktop == "minimal" && pkgs.stdenv.hostPlatform.isAarch64;
              message = "This profile targets Aurora Minimal on Apple Silicon.";
            }
            {
              assertion = config.users.users.${cfg.user}.isNormalUser or false;
              message = "Set macbook.user to the Aurora login you created at first boot.";
            }
          ];
          home-manager = {
            useGlobalPkgs = true;
            useUserPackages = true;
            users.${cfg.user}.imports = [ userProfile ];
          };
        };

        home = {
          # The installer owns the NixOS state version. This one governs
          # Home Manager defaults for a new profile and stays fixed on updates.
          home.stateVersion = lib.mkDefault "26.11";
          xdg.enable = true;
        };
      };

    maintenance.nixos = { config, ... }:
      let inherit (cfg) generations; in {
        # Bound the boot menu and prune only the system profile before weekly GC.
        # Plain nix-collect-garbage then removes only unreachable store paths.
        boot.loader.grub.configurationLimit = generations;
        nix = {
          gc = { automatic = true; dates = "weekly"; persistent = true; randomizedDelaySec = "30min"; };
          optimise.automatic = true; # NixOS already sets idle priority and ConditionACPower
        };
        systemd.services.nix-gc = {
          preStart = ''
            ${config.nix.package}/bin/nix-env --profile /nix/var/nix/profiles/system \
              --delete-generations +${toString generations}
          '';
          serviceConfig = { Nice = 19; IOSchedulingClass = "idle"; };
        };
      };

    timeZone.nixos = { config, ... }: lib.mkIf cfg.automaticTimeZone {
      # GeoClue estimates the city. automatic-timezoned maps it to an IANA
      # zone locally and asks timedated to update /etc/localtime.
      services.automatic-timezoned.enable = true;
      systemd.services.automatic-timezoned.serviceConfig = {
        Restart = "on-failure";
        RestartSec = "30s";
      };
      services.geoclue2 = {
        # The NixOS module already starts an agent for the time-zone service.
        enableDemoAgent = false;
        whitelistedAgents = [ "geoclue-demo-agent" ];
        enableWifi = false;
        enableNmea = false;
        enable3G = false;
        enableCDMA = false;
        enableModemGPS = false;
        submitData = false;
      };
      # GeoClue 2.8 needs an explicit IP method. The NixOS module only
      # writes the provider URL under [wifi] when Wi-Fi lookups are enabled.
      environment.etc."geoclue/geoclue.conf".text = lib.mkAfter ''
        [ip]
        enable=true
        method=ichnaea
        url=${config.services.geoclue2.geoProviderUrl}
      '';
    };

    laptop.nixos = { config, ... }: {
      services.power-profiles-daemon.enable = true;
      environment.etc."aurora/power-modes.conf".text = "low_power_mode = battery\n";
      # Same compressed swap policy as Aurora's desktop images on a swapless Mac.
      zramSwap = lib.mkIf (config.swapDevices == [ ]) {
        enable = true;
        memoryPercent = 100;
        memoryMax = 8 * 1024 * 1024 * 1024;
      };
      # Mirror Aurora's graphical profiles. Leave Niri and the desktop daemons
      # in session.slice, outside the application pressure policy.
      systemd.user.slices.app.sliceConfig = {
        ManagedOOMMemoryPressure = "kill";
        ManagedOOMSwap = "kill";
      };
    };

    audio.nixos = {
      # Aurora handles speaker tuning, protection and headphone jack events.
      aurora.speakers.stack = lib.mkDefault "sgv2";

      # The jack (1100) and protected speakers (1000) should both beat a
      # display. Change only automatic routing, leaving manual choices intact.
      services.pipewire.wireplumber.extraConfig."90-macbook-outputs" = {
        "monitor.alsa.rules" = [
          {
            matches = [ {
              "media.class" = "Audio/Sink";
              "api.alsa.card.name" = "~^Apple (HDMI|(USB-C )?DisplayPort).*";
            } ];
            actions.update-props."priority.session" = 800;
          }
        ];
      };
    };

    # One session-local instrument. The USB MIDI node is only a presence
    # signal. ALSA's sequencer shares the keys, and PipeWire owns the speakers.
    instrument = {
      nixos = { ... }: lib.mkIf cfg.mpk261 {
        boot.kernelModules = [ "snd-seq-midi" ];
        services.udev.extraRules = ''
          SUBSYSTEM=="sound", KERNEL=="midiC*D0", ATTRS{idVendor}=="09e8", ATTRS{idProduct}=="0025", TAG+="systemd", SYMLINK+="snd/mpk261"
        '';
      };
      home = { pkgs, ... }:
        let
          # Pin the header-only engine because the parameter indices are private
          # to this release. Same source as nixpkgs' kr106, without the JUCE UI.
          kr106 = pkgs.fetchFromGitHub {
            owner = "kayrockscreenprinting";
            repo = "ultramaster_kr106";
            tag = "v2.5.13";
            fetchSubmodules = true;
            hash = "sha256-R0nvtdhhrT+ucpBSsWjJEUCInd4/0jDammlUsaCgL6M=";
          };
          source = pkgs.writeText "mpk261.cpp" ''
            // SPDX-License-Identifier: GPL-3.0-only
            #include <alsa/asoundlib.h>
            #include <filesystem>
            #include <DSP/KR106_DSP.h>
            #include <KR106_Presets_JUCE.h>

            constexpr int rate = 48000, frames = 128;

            struct Instrument {
                KR106DSP<float> dsp{6};
                int program = 47; // A68 Synth Pad

                Instrument() {
                    dsp.SetOversample(2);
                    dsp.Reset(rate, frames);
                    dsp.SetParam(43, 1); // 106 mode
                    dsp.SetParam(0, 2.0 / 12); // pitch wheel, ±2 semitones
                    dsp.mIgnoreVelocity = false;
                    dsp.mMasterVol = dsp.mMasterVolSmooth = 0.08f;
                    select(program);
                }

                void select(int number) {
                    program = (number + 128) % 128;
                    const int *p = kFactoryPresets[128 + program].values;
                    // KR-106's second bank has 7-bit sliders, stepped HPF and switches.
                    // Leave performance controls (wheels, pedal, volume) untouched.
                    for (int i = 3; i <= 19; ++i) {
                        float v = p[i] / 127.f;
                        if (i == 5) v = kr106::Voice<float>::dcoLfoDepth106_inverseTaper(v);
                        if (i == 6) v = std::min(1.f, p[i] / 105.f);
                        if (i == 9) v = p[i];
                        dsp.SetParam(i, v);
                    }
                    for (int i = 23; i <= 35; ++i)
                        if (i != 30 && i != 31) dsp.SetParam(i, p[i]);
                }

                void control(unsigned cc, int value) {
                    float v = std::clamp(value, 0, 127) / 127.f;
                    // LiveLite knobs: cutoff, resonance, filter envelope, filter LFO,
                    // sub, noise, pulse width, LFO rate. Faders 1–5: level and ADSR.
                    constexpr int knobs[] = {10, 11, 12, 13, 7, 8, 6, 3};
                    if (cc >= 22 && cc <= 29) dsp.SetParam(knobs[cc - 22], v);
                    if (cc >= 13 && cc <= 16) dsp.SetParam(cc + 3, v);
                    switch (cc) {
                        case 1: dsp.SetParam(42, 0.6f * v); dsp.ControlChange(1, v); break;
                        case 7: case 12: dsp.mMasterVol = 0.16f * v * v; break;
                        case 64: dsp.SetParam(21, value >= 64); break;
                        case 74: dsp.SetParam(10, v); break;
                        case 71: dsp.SetParam(11, v); break;
                        case 115: if (value >= 64) select(program - 1); break;
                        case 116: if (value >= 64) select(program + 1); break;
                        case 117: if (value < 64) break; [[fallthrough]];
                        case 120: case 123: dsp.SetParam(21, 0); dsp.AllNotesOff(); break;
                    }
                }

                void midi(const snd_seq_event_t &event) {
                    const auto &n = event.data.note;
                    const auto &c = event.data.control;
                    switch (event.type) {
                        case SND_SEQ_EVENT_PORT_UNSUBSCRIBED:
                            // ALSA can remove a port while the USB device is still present.
                            // Exiting lets mpk261.path check for the current card again.
                            if (event.source.client == SND_SEQ_CLIENT_SYSTEM) exit(0);
                            break;
                        case SND_SEQ_EVENT_NOTEON:
                            if (n.velocity) { dsp.NoteOn(n.note, n.velocity); break; }
                            [[fallthrough]];
                        case SND_SEQ_EVENT_NOTEOFF: dsp.NoteOff(n.note); break;
                        case SND_SEQ_EVENT_CONTROLLER: control(c.param, c.value); break;
                        case SND_SEQ_EVENT_PGMCHANGE: select(c.value); break;
                        case SND_SEQ_EVENT_PITCHBEND: dsp.SetParam(36, c.value / 8192.f); break;
                    }
                }

                void render(float *stereo) {
                    float left[frames], right[frames];
                    float *out[] = {left, right};
                    dsp.ProcessBlock(nullptr, out, 2, frames);
                    for (int i = 0; i < frames * 2; ++i) {
                        float x = out[i % 2][i / 2];
                        // Leave quiet passages alone and soften unusually loud chords.
                        float excess = std::abs(x) - 0.6f;
                        if (excess > 0) x = std::copysign(0.6f + 0.3f * std::tanh(excess / 0.3f), x);
                        stereo[i] = std::isfinite(x) ? x : 0.f;
                    }
                }
            };

            int check(int result) {
                if (result < 0) {
                    fprintf(stderr, "MPK261: %s\n", snd_strerror(result));
                    exit(1);
                }
                return result;
            }

            // Subscribe through the sequencer so PipeWire can share the same keyboard.
            snd_seq_t *keyboard() {
                std::error_code ec;
                auto device = std::filesystem::read_symlink("/dev/snd/mpk261", ec).filename();
                if (ec) check(-ec.value());
                int card;
                if (sscanf(device.c_str(), "midiC%dD0", &card) != 1) exit(1);
                snd_seq_t *seq;
                check(snd_seq_open(&seq, "default", SND_SEQ_OPEN_INPUT, 0));
                check(snd_seq_set_client_name(seq, "MPK261 Synth"));
                int port = check(snd_seq_create_simple_port(seq, "Keys",
                    SND_SEQ_PORT_CAP_WRITE | SND_SEQ_PORT_CAP_SUBS_WRITE | SND_SEQ_PORT_CAP_NO_EXPORT,
                    SND_SEQ_PORT_TYPE_MIDI_GENERIC | SND_SEQ_PORT_TYPE_APPLICATION));
                snd_seq_client_info_t *client;
                snd_seq_client_info_alloca(&client);
                snd_seq_client_info_set_client(client, -1);
                while (snd_seq_query_next_client(seq, client) >= 0) {
                    if (snd_seq_client_info_get_card(client) != card) continue;
                    int id = snd_seq_client_info_get_client(client);
                    check(snd_seq_connect_from(seq, port, id, 0)); // USB A
                    snd_seq_connect_from(seq, port, id, 1); // USB B if present
                    return seq;
                }
                fprintf(stderr, "Waiting for MPK261 MIDI ports\n");
                exit(1); // systemd retries if USB enumeration is still in progress
            }

            int main() {
                snd_seq_t *seq = keyboard();
                snd_pcm_t *audio;
                check(snd_pcm_open(&audio, "pipewire", SND_PCM_STREAM_PLAYBACK, 0));
                check(snd_pcm_set_params(audio, SND_PCM_FORMAT_FLOAT_LE,
                    SND_PCM_ACCESS_RW_INTERLEAVED, 2, rate, 1, 10667));
                Instrument synth;
                float stereo[2 * frames];
                int tail = 0;
                for (;;) {
                    // Block on MIDI while idle. Keep a second of chorus tail after release.
                    snd_seq_event_t *event;
                    if (!tail) {
                        do {
                            check(snd_seq_event_input(seq, &event));
                            synth.midi(*event);
                        } while (synth.dsp.mKeysDown.none());
                        check(snd_seq_nonblock(seq, 1));
                        check(snd_pcm_prepare(audio));
                        tail = rate / frames;
                    }
                    for (int i = 0; i < 256; ++i) {
                        int r = snd_seq_event_input(seq, &event);
                        if (r == -EAGAIN) break;
                        check(r);
                        synth.midi(*event);
                    }
                    synth.render(stereo);
                    for (int pos = 0; pos < frames;) {
                        int n = snd_pcm_writei(audio, stereo + 2 * pos, frames - pos);
                        if (n <= 0) check(snd_pcm_recover(audio, n ? n : -EIO, 1));
                        else pos += n;
                    }
                    for (int i = 0; i < synth.dsp.mActiveVoices; ++i)
                        if (synth.dsp.GetVoice(i)->GetBusy()) tail = rate / frames;
                    if (!--tail) {
                        check(snd_pcm_drop(audio));
                        check(snd_seq_nonblock(seq, 0));
                    }
                }
            }
          '';
          synth = pkgs.runCommandCC "mpk261-synth" {
            buildInputs = [ pkgs.alsa-lib ];
            meta.license = lib.licenses.gpl3Only;
          } ''
            mkdir -p "$out/bin"
            "$CXX" -std=c++17 -O3 -I${kr106}/Source ${source} -lasound -o "$out/bin/mpk261-synth"
          '';
        in lib.mkIf cfg.mpk261 {
          # USB can keep the same device node across suspend while the MIDI
          # subscription or PipeWire stream goes stale. Stop the old synth
          # with its watcher, then let PathExists handle even a late USB return.
          services.swayidle.events.after-resume =
            "${pkgs.systemd}/bin/systemctl --user --no-block restart mpk261.path";

          # PathExists covers both hotplug and a keyboard present before login.
          systemd.user.paths.mpk261 = {
            Unit = {
              Description = "Watch for the Akai MPK261";
              PartOf = [ "graphical-session.target" ];
              PropagatesStopTo = [ "mpk261.service" ];
            };
            Path.PathExists = "/dev/snd/mpk261";
            Install.WantedBy = [ "graphical-session.target" ];
          };
          systemd.user.services.mpk261 = {
            Unit = {
              Description = "Akai MPK261 · Ultramaster KR-106";
              PartOf = [ "graphical-session.target" ];
              BindsTo = [ "dev-snd-mpk261.device" ];
              After = [ "dev-snd-mpk261.device" "pipewire.service" "wireplumber.service" ];
            };
            Service = {
              ExecStart = "${synth}/bin/mpk261-synth";
              Environment = [ "PIPEWIRE_LATENCY=128/48000" ];
              Restart = "on-failure";
              RestartSec = "2s";
              NoNewPrivileges = true;
            };
          };
        };
    };

    applications = {
      nixos = { pkgs, ... }: {
        programs.firefox.enable = true;
        services.blueman.enable = true;
        services.gvfs.enable = true;
        services.gnome.sushi.enable = true;
        fonts.packages = with pkgs; [ inter jetbrains-mono noto-fonts-color-emoji ];
      };

      home = { pkgs, ... }: {
        home.packages = with pkgs; [
          file-roller papers loupe gnome-text-editor nautilus neovim
          playerctl brightnessctl pavucontrol libnotify wl-clipboard
        ];
        programs.btop.enable = true;
        home.sessionVariables = {
          NIXOS_OZONE_WL = "1";
          TERMINAL = "foot";
        };
        xdg.mimeApps.enable = true;
        xdg.mimeApps.defaultApplications = {
          "inode/directory" = "org.gnome.Nautilus.desktop";
          "application/pdf" = "org.gnome.Papers.desktop";
          "text/plain" = "org.gnome.TextEditor.desktop";
          "text/markdown" = "org.gnome.TextEditor.desktop";
          "x-scheme-handler/steam" = "steam.desktop";
        } // lib.genAttrs [ "text/html" "x-scheme-handler/http" "x-scheme-handler/https" ]
          (_: "firefox.desktop")
          // lib.genAttrs [ "image/png" "image/jpeg" "image/webp" "image/avif" "image/gif" "image/svg+xml" ]
            (_: "org.gnome.Loupe.desktop")
          // lib.genAttrs [ "application/zip" "application/x-tar" "application/x-7z-compressed"
                           "application/x-compressed-tar" "application/x-xz-compressed-tar" ]
            (_: "org.gnome.FileRoller.desktop");
      };
    };

    # Aurora's nixpkgs doesn't package Helium yet. Use the upstream ARM64 build.
    helium.home = { pkgs, ... }:
      let
        version = "0.23.4.1";
        helium = pkgs.stdenv.mkDerivation {
          pname = "helium-bin";
          inherit version;
          src = pkgs.fetchurl {
            url = "https://github.com/imputnet/helium-linux/releases/download/${version}/helium-${version}-arm64_linux.tar.xz";
            hash = "sha256-OnyFcFCY4c+exTlobpVKfqtKsaY5QC0fG9nlJBC7QQ8=";
          };
          nativeBuildInputs = with pkgs; [ autoPatchelfHook wrapGAppsHook3 ];
          buildInputs = with pkgs; [
            stdenv.cc.cc.lib alsa-lib at-spi2-core cairo cups dbus expat glib
            libgbm libx11 libxcb libxcomposite libxdamage libxext libxfixes
            libxkbcommon libxrandr nspr nss pango udev gsettings-desktop-schemas
          ];
          # Chromium loads these at runtime, outside its linked dependencies.
          runtimeDependencies = map lib.getLib (with pkgs; [
            gtk3 gtk4 libdrm libglvnd libpulseaudio libva libxcursor pciutils
            pipewire speechd-minimal wayland
          ]);
          dontStrip = true;
          installPhase = ''
            runHook preInstall
            install -Dm644 helium.desktop "$out/share/applications/helium.desktop"
            install -Dm644 product_logo_256.png "$out/share/icons/hicolor/256x256/apps/helium.png"
            substituteInPlace "$out/share/applications/helium.desktop" \
              --replace-fail 'Exec=helium' "Exec=$out/bin/helium"
            substituteInPlace helium-wrapper \
              --replace-fail 'CHROME_VERSION_EXTRA="custom"' 'CHROME_VERSION_EXTRA="NixOS"'

            # Use GTK on Niri and the system Vulkan loader for the Apple GPU.
            rm libqt{5,6}_shim.so libvulkan.so.1 chromedriver
            mkdir -p "$out/bin" "$out/lib/helium"
            cp -a . "$out/lib/helium/"
            ln -s ${lib.getLib pkgs.vulkan-loader}/lib/libvulkan.so.1 "$out/lib/helium/"
            ln -s "$out/lib/helium/helium-wrapper" "$out/bin/helium"
            runHook postInstall
          '';
          preFixup = ''
            gappsWrapperArgs+=(--suffix PATH : "${lib.makeBinPath [ pkgs.coreutils pkgs.xdg-utils ]}")
          '';
          doInstallCheck = true;
          installCheckPhase = ''"$out/bin/helium" --version'';
          meta = { mainProgram = "helium"; platforms = [ "aarch64-linux" ]; };
        };
      in { home.packages = [ helium ]; };

    # Seed only the positions. After the first save, Displays owns monitor.kdl.
    displays.home = { config, osConfig, pkgs, ... }:
      let
        niri = "${osConfig.programs.niri.package}/bin/niri";
        initialLayout = pkgs.writeShellScript "mac-initial-layout" ''
          set -euo pipefail
          file=${lib.escapeShellArg "${config.xdg.configHome}/niri/monitor.kdl"}
          [[ ! -e $file && ! -L $file ]] || exit 0

          # Niri reports logical dimensions after scaling and rotation.
          # Center both screens on the wider one with their edges touching.
          layout=$(${niri} msg -j outputs | ${pkgs.jq}/bin/jq -r '
            [.[] | select(.logical != null)] | select(length == 2)
            | (.[] | select(.name | startswith("eDP-"))) as $panel
            | (.[] | select(.name | startswith("eDP-") | not)) as $top
            | ([$panel.logical.width, $top.logical.width] | max) as $width
            | def place($y):
                (($width - .logical.width) / 2 | floor) as $x
                | "output \(.name | tojson) { position x=\($x) y=\($y); }";
            ($top | place(0)), ($panel | place($top.logical.height))')
          [[ -n $layout ]] || exit 0

          # Publish atomically, without replacing a layout saved in the meantime.
          tmp=$(mktemp "$file.XXXXXX")
          trap 'rm -f "$tmp"' EXIT
          printf '%s\n' "$layout" > "$tmp"
          ${niri} validate --config "$tmp"
          ln -T "$tmp" "$file"
          ${niri} msg action load-config-file
        '';
        displays = pkgs.writeShellScriptBin "mac-displays" ''
          # The external screen may have been plugged in after login.
          ${initialLayout} || true
          exec ${pkgs.nwg-displays}/bin/nwg-displays
        '';
      in {
        wayland.windowManager.niri.extraConfig = lib.mkAfter ''
          spawn-at-startup "${initialLayout}"
        '';
        home.packages = [ displays ];
        xdg.desktopEntries.mac-displays = action "Displays" "video-display"
          "${displays}/bin/mac-displays" [ "monitors" "arrange" "position" "screen" "resolution" "scale" ];
      };

    # NixOS owns the display manager, compositor and portal integration.
    # Home Manager owns the layout, shortcuts and the second gaming layout.
    niri = {
      nixos = { config, pkgs, ... }: {
        programs.niri.enable = true;
        # Niri 26.04 hardcodes the swipe counts. Reuse its direction threshold
        # and native animations, and let libinput handle button-down dragging.
        # Disable view panning for pointer-initiated title-bar moves, so a
        # horizontal three-finger drag moves the window just like Cmd+drag.
        # A new upstream version should never block an Aurora system update.
        programs.niri.package =
          if pkgs.niri.version != "26.04" then
            lib.warn "Review the trackpad patch for Niri ${pkgs.niri.version}. Using stock gestures." pkgs.niri
          else pkgs.niri.overrideAttrs (old: {
            patches = (old.patches or []) ++ [
              (pkgs.writeText "niri-macbook-trackpad.patch" ''
                --- a/Cargo.toml
                +++ b/Cargo.toml
                @@ -76 +76 @@
                -input = { version = "0.10.0", features = ["libinput_1_21"] }
                +input = { version = "0.10.0", features = ["libinput_1_28"] }
                --- a/src/input/mod.rs
                +++ b/src/input/mod.rs
                @@ -3747,8 +3747,2 @@
                -        if event.fingers() == 3 {
                +        if event.fingers() == 4 {
                             self.niri.gesture_swipe_3f_cumulative = Some((0., 0.));
                -
                -            // We handled this event.
                -            return;
                -        } else if event.fingers() == 4 {
                -            self.niri.layout.overview_gesture_begin();
                -            self.niri.queue_redraw_all();
                @@ -3814,2 +3808,2 @@
                -                if let Some(output) = self.niri.output_under_cursor() {
                +                if self.niri.output_under_cursor().is_some() {
                                     if cx.abs() > cy.abs() {
                @@ -3833,5 +3827,4 @@
                                     } else {
                -                        self.niri
                -                            .layout
                -                            .workspace_switch_gesture_begin(&output, true);
                +                        self.niri.layout.overview_gesture_begin();
                +                        self.niri.queue_redraw_all();
                                     }
                @@ -4686,2 +4679,7 @@
                         let _ = device.config_tap_set_enabled(c.tap);
                +        if device.config_3fg_drag_get_finger_count() >= 3 {
                +            let _ = device.config_3fg_drag_set_enabled(
                +                input::ThreeFingerDragState::EnabledThreeFinger,
                +            );
                +        }
                         let _ = device.config_dwt_set_enabled(c.dwt);
                --- a/src/handlers/xdg_shell.rs
                +++ b/src/handlers/xdg_shell.rs
                @@ -135,3 +135,3 @@
                             PointerOrTouchStartData::Pointer(_) => {
                -                if let Some(grab) = MoveGrab::new(self, start_data, window.clone(), true, None) {
                +                if let Some(grab) = MoveGrab::new(self, start_data, window.clone(), false, None) {
                                     pointer.set_grab(self, grab, serial, Focus::Clear);
              '')
            ];
          });
        services.greetd = {
          enable = true;
          useTextGreeter = true;
          settings.default_session.command =
            "${pkgs.tuigreet}/bin/tuigreet --time --remember --cmd ${config.programs.niri.package}/bin/niri-session";
        };
      };

      home = { config, osConfig, pkgs, ... }:
        let
          niri = osConfig.programs.niri.package;
          themeCommand = command config "theme";
          locker = command config "lock";

          # Match Niri app IDs, and only act on the focused window for unknown IDs.
          appAction = pkgs.writeShellScript "mac-app-action" ''
            set -eu -o pipefail
            ${niri}/bin/niri msg -j windows | ${pkgs.jq}/bin/jq -r '
              map(select(.is_focused))[0] as $w
              | .[] | select(.is_focused or
                 (($w.app_id // "") != "" and .app_id == $w.app_id))
              | .id' | while read -r id; do
                case "$1" in
                  close) ${niri}/bin/niri msg action close-window --id "$id" ;;
                  hide)  ${niri}/bin/niri msg action move-window-to-workspace \
                            --window-id "$id" --focus=false Hidden ;;
                esac
              done
          '';

          # Keep one most recently focused window per application. Terminal utilities
          # have distinct IDs, so closing the network panel cannot close your shells.
          appPicker = pkgs.writeShellScript "mac-apps" ''
            set -eu -o pipefail
            rows=$(niri msg -j windows | ${pkgs.jq}/bin/jq -r '
              sort_by(.is_focused, .focus_timestamp.secs, .focus_timestamp.nanos)
              | reverse | group_by(if (.app_id // "") == "" then .id else .app_id end)
              | map(.[0]) | sort_by(.is_focused, .focus_timestamp.secs, .focus_timestamp.nanos)
              | reverse | .[] | [.id, ((.app_id // "Window") + "   " + (.title // ""))]
              | @tsv')
            [ -n "$rows" ] || exit 0
            count=$(printf '%s\n' "$rows" | wc -l)
            index=0
            if (( count > 1 )); then
              if [ "$1" = back ]; then index=$((count-1)); else index=1; fi
            fi
            pick=$(printf '%s\n' "$rows" | fuzzel --dmenu --only-match --prompt="Apps  " \
              --with-nth=2 --select-index="$index") || exit 0
            exec niri msg action focus-window --id "''${pick%%$'\t'*}"
          '';
          niriColors = p: pkgs.writeText "colors.kdl" ''
            layout {
                background-color "#${p.background}"
                focus-ring {
                    active-color "#${p.accent}"
                    inactive-color "#${p.border}"
                }
            }
            overview { backdrop-color "#${p.panel}"; }
          '';
          # Explicit XKB settings override locale1. Preserve Aurora's keyboard
          # settings and make Caps a momentary Mod3 only on the desktop.
          desktopKeyboard = let
            xkb = osConfig.services.xserver.xkb;
            options = lib.filter (s: s != "") [ xkb.options "lv5:caps_switch" ];
          in ''
            xkb {
                model ${builtins.toJSON xkb.model}
                layout ${builtins.toJSON xkb.layout}
                variant ${builtins.toJSON xkb.variant}
                options ${builtins.toJSON (lib.concatStringsSep "," options)}
            }
          '';
          layout = inGame: pkgs.writeText "mac-layout.kdl" ''
            input {
                keyboard {
                    repeat-delay 280
                    repeat-rate 35
                    ${lib.optionalString (!inGame) desktopKeyboard}
                }
                touchpad {
                    tap
                    dwt
                    click-method "clickfinger"
                }
            }
            // Auto-scale HiDPI displays. No resolution, output name or refresh cap.
            layout {
                gaps 8
                center-focused-column "on-overflow"
                always-center-single-column
                default-column-width { proportion 0.5; }
                preset-column-widths {
                    proportion 0.5
                    proportion 0.66667
                    proportion 1.0
                }
                focus-ring { width 2; }
            }
            include "${niriColors fallback}"
            include optional=true "~/${active}/niri.kdl"
            blur { off; }
            animations { slowdown 0.7; }
            hotkey-overlay { skip-at-startup; }
            screenshot-path "~/Pictures/Screenshots/Screenshot %Y-%m-%d at %H.%M.%S.png"
            xwayland-satellite { path "${pkgs.xwayland-satellite}/bin/xwayland-satellite"; }

            workspace "Main"
            workspace "Hidden"
            window-rule {
                match app-id="(?i)^(firefox|(net[.]imput[.])?helium|steam)$"
                default-column-width { proportion 1.0; }
            }
            window-rule {
                match app-id="(?i)^(org[.]pulseaudio[.]pavucontrol|pavucontrol|blueman-manager)$"
                match app-id="(?i)(firefox|helium)" title="^Picture-in-Picture$"
                open-floating true
            }

          '';

          # Native bindings and the searchable menu share one action table.
          # Rate-limit held keys separately from normal typing.
          windowKeys = let
            bind = rate: chord: label: run: { inherit rate chord label run; };
            once = bind "repeat=false";
            held = bind "cooldown-ms=90";
            resize = key: axis: step:
              held "Alt+${key}" "Resize ${axis} ${step}" ''set-window-${axis} "${step}"'';
            arrows = { Up = "above"; Down = "below"; Left = "on left"; Right = "on right"; };
          in [
            (held "A" "Focus left"  "focus-column-or-monitor-left")
            (held "D" "Focus right" "focus-column-or-monitor-right")
            (held "W" "Focus up"    "focus-window-or-monitor-up")
            (held "S" "Focus down"  "focus-window-or-monitor-down")

            (held "Shift+A" "Move left"  "move-column-left")
            (held "Shift+D" "Move right" "move-column-right")
            (held "Shift+W" "Move up"    "move-window-up")
            (held "Shift+S" "Move down"  "move-window-down")

            (resize "A" "width"  "-5%")
            (resize "D" "width"  "+5%")
            (resize "W" "height" "+5%")
            (resize "S" "height" "-5%")

            (once "Q" "Stack or split left"  "consume-or-expel-window-left")
            (once "E" "Stack or split right" "consume-or-expel-window-right")
            (once "R" "Cycle width ½, ⅔, full" "switch-preset-window-width")
            (once "Shift+R" "Reset height"   "reset-window-height")
            (once "C" "Center window"        "center-window")
            (once "V" "Float or tile"        "toggle-window-floating")
            (once "M" "Maximize column"      "maximize-column")
            (once "F" "Toggle fullscreen"    "fullscreen-window")
          ] ++ lib.mapAttrsToList (dir: where:
            once dir "Focus display ${where}" "focus-monitor-${lib.toLower dir}"
          ) arrows ++ lib.mapAttrsToList (dir: where:
            once "Shift+${dir}" "Send to display ${where}" "move-window-to-monitor-${lib.toLower dir}"
          ) arrows;

          windowControls = let
            keys = chord: "Caps + " + lib.replaceStrings [ "Alt" "+" ] [ "Option" " + " ] chord;
            rows = pkgs.writeText "window-controls.txt" (lib.concatMapStrings
              (b: "${b.label}    ·    ${keys b.chord}\n") windowKeys);
          in pkgs.writeShellScriptBin "mac-window-controls" ''
            choice=$(${pkgs.fuzzel}/bin/fuzzel --dmenu --only-match --index --lines=12 --width=52 \
              --mesg="Caps + Space   ·   WASD for windows   ·   Arrows for displays" \
              --prompt="Window controls  " --placeholder="Type to filter, Return to run" < ${rows}) || exit 0
            case "$choice" in
              ${lib.concatStringsSep "\n" (lib.imap0 (i: b:
                "${toString i}) exec ${niri}/bin/niri msg action ${b.run} ;;"
              ) windowKeys)}
            esac
          '';

          desktopKeys = ''
                Mod+Tab repeat=false { spawn "${appPicker}" "next"; }
                Mod+Shift+Tab repeat=false { spawn "${appPicker}" "back"; }
                Mod+Ctrl+T repeat=false hotkey-overlay-title="Toggle Auto / Dark" { spawn "${themeCommand}" "toggle"; }
                Mod+Return hotkey-overlay-title="Terminal" { spawn "foot"; }
                Mod+Shift+H hotkey-overlay-title="Home folder" { spawn "nautilus" "--new-window"; }

                Mod+Q repeat=false hotkey-overlay-title="Close this app's windows" { spawn "${appAction}" "close"; }
                Alt+F4 repeat=false { close-window; }
                Mod+H repeat=false hotkey-overlay-title="Hide app" { spawn "${appAction}" "hide"; }
                Mod+M repeat=false hotkey-overlay-title="Move window to Hidden" { move-window-to-workspace "Hidden" focus=false; }
                Mod+Shift+M hotkey-overlay-title="Show Hidden" { focus-workspace "Hidden"; }
                Mod+Alt+M hotkey-overlay-title="Return window to Main" { move-window-to-workspace "Main"; }
                Mod+Ctrl+F repeat=false { fullscreen-window; }
                Mod+Shift+Q repeat=false { quit; }

                Ctrl+Up repeat=false { toggle-overview; }
                XF86LaunchA repeat=false { toggle-overview; }
                XF86Search repeat=false { spawn "fuzzel"; }
                Mod+Ctrl+Page_Up hotkey-overlay-title="Previous space (Ctrl+Left in apps)" { focus-workspace-up; }
                Mod+Ctrl+Page_Down hotkey-overlay-title="Next space (Ctrl+Right in apps)" { focus-workspace-down; }
                Ctrl+Alt+Left { focus-workspace-up; }
                Ctrl+Alt+Right { focus-workspace-down; }
                Mod+Alt+Up { move-column-to-workspace-up; }
                Mod+Alt+Down { move-column-to-workspace-down; }
                Mod+Ctrl+Left { focus-column-left; }
                Mod+Ctrl+Right { focus-column-right; }
                Mod+Ctrl+Up { focus-window-up; }
                Mod+Ctrl+Down { focus-window-down; }
                Mod+Ctrl+Shift+Left { move-column-left; }
                Mod+Ctrl+Shift+Right { move-column-right; }
                Mod+Ctrl+Shift+Up { move-window-up; }
                Mod+Ctrl+Shift+Down { move-window-down; }
                Mod+Ctrl+BracketLeft { consume-or-expel-window-left; }
                Mod+Ctrl+BracketRight { consume-or-expel-window-right; }
                Mod+Ctrl+R { switch-preset-column-width; }
                Mod+Ctrl+M { maximize-column; }
                Mod+Ctrl+V { toggle-window-floating; }
                Mod+Escape allow-inhibiting=false { toggle-keyboard-shortcuts-inhibit; }

                Mod+Shift+3 repeat=false { screenshot-screen show-pointer=false; }
                Mod+Shift+4 repeat=false { screenshot; }
                Mod+Shift+5 repeat=false { screenshot-window; }
                Mod+Ctrl+Shift+3 repeat=false { screenshot-screen write-to-disk=false show-pointer=false; }
                Mod+Ctrl+Shift+5 repeat=false { screenshot-window write-to-disk=false; }

                Mod3+Space repeat=false hotkey-overlay-title="Window Controls (Caps + Space)" { spawn "${windowControls}/bin/mac-window-controls"; }
                ${lib.concatMapStringsSep "\n" (b: "Mod3+${b.chord} ${b.rate} { ${b.run}; }") windowKeys}
          '';

          osd = "${pkgs.swayosd}/bin/swayosd-client";
          niriConfig = inGame: ''
            include "${layout inGame}"
            include optional=true "${config.xdg.configHome}/niri/monitor.kdl"
            ${lib.optionalString inGame "recent-windows { off; }"}
            binds {
                ${lib.optionalString (!inGame) desktopKeys}
                Mod+Space allow-inhibiting=false repeat=false hotkey-overlay-title="Search apps and actions" { spawn "fuzzel"; }
                Mod+Ctrl+Q allow-inhibiting=false repeat=false hotkey-overlay-title="Lock" { spawn "${locker}"; }
                XF86AudioRaiseVolume allow-when-locked=true { spawn "${osd}" "--output-volume" "raise"; }
                XF86AudioLowerVolume allow-when-locked=true { spawn "${osd}" "--output-volume" "lower"; }
                XF86AudioMute allow-when-locked=true { spawn "${osd}" "--output-volume" "mute-toggle"; }
                XF86AudioMicMute { spawn "${osd}" "--input-volume" "mute-toggle"; }
                XF86AudioPlay allow-when-locked=true { spawn "playerctl" "play-pause"; }
                XF86AudioNext allow-when-locked=true { spawn "playerctl" "next"; }
                XF86AudioPrev allow-when-locked=true { spawn "playerctl" "previous"; }
                XF86MonBrightnessUp allow-when-locked=true { spawn "${osd}" "--brightness" "raise"; }
                XF86MonBrightnessDown allow-when-locked=true { spawn "${osd}" "--brightness" "lower"; }
            }
          '';
        in {
          wayland.windowManager.niri = {
            enable = true;
            package = null;
            systemd.enable = false;
            portalPackage = null;
            xwaylandSatellitePackage = pkgs.xwayland-satellite;
            # The checks below cover both layouts with both palette includes.
            checkConfig = false;
            extraConfig = niriConfig false;
          };
          services.polkit-gnome.enable = true;
          home.packages = [ windowControls ];
          xdg.desktopEntries.mac-window-controls = action "Window Controls" "input-keyboard"
            "${windowControls}/bin/mac-window-controls"
            [ "Caps Lock" "WASD" "shortcuts" "move" "focus" "resize" "stack" "float" "display" "monitor" ];
          xdg.configFile."niri/gaming.kdl".text = niriConfig true;
          macbook.themeFiles = forModes (_: p: { "niri.kdl" = niriColors p; });
          home.checks = map (mode: pkgs.runCommand "check-niri-${mode}" { } ''
            export HOME="$TMPDIR" XDG_RUNTIME_DIR="$TMPDIR/runtime"
            mkdir -m700 "$XDG_RUNTIME_DIR"
            mkdir -p "$HOME/${active}"
            ln -s ${config.macbook.themeFiles.${mode}."niri.kdl"} "$HOME/${active}/niri.kdl"
            ${niri}/bin/niri validate --config ${config.xdg.configFile."niri/config.kdl".source}
            ${niri}/bin/niri validate --config ${config.xdg.configFile."niri/gaming.kdl".source}
            touch "$out"
          '') modes;
        };
    };

    # Keep the privileged device reader separate from the per-user client.
    shortcuts =
      let remapper = pkgs: "${pkgs.xremap}/bin/xremap --no-window-logging --allow-launch=false";
      in {
        nixos = { pkgs, ... }:
          let
            # Xremap reads evdev before Niri. Translate only exact chords so other
            # modifiers (for example Ctrl+Cmd+Q) still reach the compositor unchanged.
            # The default map follows physical Apple US key positions. Keep the layout
            # selected at first boot for normal typing. Adapt punctuation here if needed.
            terminals = [
              "mac-wifi" "mac-monitor"
              "/(?i)^(foot(client)?|kitty|alacritty|com[.]mitchellh[.]ghostty|org[.]wezfurlong[.]wezterm|org[.]gnome[.](console|terminal|ptyxis))$/"
            ];
            games = [ "/(?i)^(steam_app_|gamescope|wine(64)?-preloader)|[.]exe$/" ];
            commonKeys = lib.splitString " "
              "a b c d e f g i j k l n o p r s t u v w x y z 0 1 2 3 4 5 6 7 8 9 minus equal comma slash";
            shiftedKeys = lib.splitString " " "a b c d e f g i j k l n o p r s t u v w z equal";
            translate = modifiers: keys: lib.listToAttrs (map (key:
              lib.nameValuePair "Super-${modifiers}${key}" "Ctrl-${modifiers}${key}"
            ) keys);

            keyMap = pkgs.writeText "mac-keys.yml" (builtins.toJSON {
              keymap = [
                {
                  # Use a second chord to avoid intercepting Option+Left/Right,
                  # which xremap emits as Ctrl+Left/Right for word navigation.
                  name = "Spaces";
                  application = { only = [ "/.+/" ]; not = games; };
                  exact_match = true;
                  remap = {
                    Ctrl-left = "Super-Ctrl-pageup";
                    Ctrl-right = "Super-Ctrl-pagedown";
                  };
                }
                {
                  name = "Terminal";
                  application.only = terminals;
                  exact_match = true;
                  remap = {
                    Super-c = "Ctrl-Shift-c";
                    Super-v = "Ctrl-Shift-v";
                    Super-f = "Ctrl-Shift-r";
                    Super-n = "Ctrl-Shift-n";
                    Super-t = "Ctrl-Shift-n";
                    Super-w = "Alt-f4";
                    Super-k = "Ctrl-l";
                    Super-left = "Ctrl-a";
                    Super-right = "Ctrl-e";
                    Super-up = "Ctrl-Shift-home";
                    Super-down = "Ctrl-Shift-end";
                    Super-backspace = "Ctrl-u";
                    Alt-left = "Alt-b";
                    Alt-right = "Alt-f";
                    Alt-backspace = "Ctrl-w";
                    Super-minus = "Ctrl-minus";
                    Super-equal = "Ctrl-equal";
                    Super-0 = "Ctrl-0";
                  };
                }
                {
                  name = "Files";
                  application.only = [ "org.gnome.Nautilus" "nautilus" ];
                  exact_match = true;
                  remap = {
                    Super-up = "Alt-up";
                    Super-down = "Enter";
                    Super-backspace = "Delete";
                    Super-Shift-dot = "Ctrl-h";
                    Super-Shift-g = "Ctrl-l";
                    Super-i = "Alt-enter";
                  };
                }
                {
                  name = "Firefox private window";
                  application.only = [ "/(?i)firefox/" ];
                  exact_match = true;
                  remap.Super-Shift-n = "Ctrl-Shift-p";
                }
                {
                  name = "Browser";
                  application.only = [ "/(?i)(firefox|helium|chromium|google-chrome|brave-browser)/" ];
                  exact_match = true;
                  remap = {
                    Super-Alt-i = "Ctrl-Shift-i";
                    Super-Alt-u = "Ctrl-u";
                    Super-Alt-left = "Ctrl-pageup";
                    Super-Alt-right = "Ctrl-pagedown";
                  };
                }
                {
                  name = "Applications";
                  # An empty identity (bridge off) disables these translations.
                  # Add any custom terminal --app-id to terminals above before use.
                  application = { only = [ "/.+/" ]; not = terminals ++ games; };
                  exact_match = true;
                  remap = translate "" commonKeys // translate "Shift-" shiftedKeys // {
                    Super-Alt-Shift-v = "Ctrl-Shift-v";
                    Super-left = "Home";
                    Super-right = "End";
                    Super-up = "Ctrl-home";
                    Super-down = "Ctrl-end";
                    Super-Shift-left = "Shift-home";
                    Super-Shift-right = "Shift-end";
                    Super-Shift-up = "Ctrl-Shift-home";
                    Super-Shift-down = "Ctrl-Shift-end";
                    Alt-left = "Ctrl-left";
                    Alt-right = "Ctrl-right";
                    Alt-Shift-left = "Ctrl-Shift-left";
                    Alt-Shift-right = "Ctrl-Shift-right";
                    Alt-backspace = "Ctrl-backspace";
                    Alt-delete = "Ctrl-delete";
                    Super-backspace = [ "Shift-home" "Backspace" ];
                    Super-leftbrace = "Alt-left";
                    Super-rightbrace = "Alt-right";
                    Super-Shift-leftbrace = "Ctrl-pageup";
                    Super-Shift-rightbrace = "Ctrl-pagedown";
                  };
                }
              ];
            });
            checkedKeys = pkgs.runCommand "mac-keys.yml" { } ''
              ${pkgs.xremap}/bin/xremap --validate-config ${keyMap}
              cp ${keyMap} "$out"
            '';
            prepareSockets = pkgs.writeShellScript "mac-keys-directories" ''
              set -eu
              uid=$(${pkgs.coreutils}/bin/id -u ${lib.escapeShellArg cfg.user})
              ${pkgs.coreutils}/bin/install -d -m 0755 -o root -g root /run/xremap
              ${pkgs.coreutils}/bin/install -d -m 2770 -o "$uid" -g mac-keys "/run/xremap/$uid"
            '';
          in {
            hardware.uinput.enable = true;
            users.groups.mac-keys = { };
            users.users.mac-keys = {
              isSystemUser = true;
              group = "mac-keys";
              extraGroups = [ "input" "uinput" ];
            };

            systemd.services.mac-keys = {
              description = "Apple keyboard shortcuts for the active desktop";
              wantedBy = [ "multi-user.target" ];
              after = [ "systemd-logind.service" "systemd-udev-trigger.service" ];
              before = [ "greetd.service" ];
              # The user bridge is intentionally absent at login and in gaming mode.
              environment.RUST_LOG = "error,xremap::client::socket_client=off";
              serviceConfig = {
                User = "mac-keys";
                Group = "mac-keys";
                ExecStartPre = "+${prepareSockets}";
                ExecStart = "${remapper pkgs} --desktop=socket --watch=device ${checkedKeys}";
                Restart = "on-failure";
                RestartSec = 2;
                NoNewPrivileges = true;
                ProtectHome = true;
                ProtectSystem = "strict";
                PrivateTmp = true;
              };
            };
          };
        home = { pkgs, ... }: {
          systemd.user.services.mac-keys-bridge = sessionService "Match shortcuts to the focused Niri app"
            "${remapper pkgs} --bridge --desktop=niri";
        };
      };

    gaming = {
      nixos = {
        programs.steam.enable = true;
        programs.gamemode.enable = true;
      };
      home = { config, pkgs, ... }:
        let
          # The xremap rules require a nonempty app identity from the user
          # bridge. Stopping it bypasses translations for this login only. A separate
          # validated Niri config also releases the compositor's desktop shortcuts.
          gaming = pkgs.writeShellScriptBin "mac-gaming" ''
            set -eu
            exec 9>"$XDG_RUNTIME_DIR/mac-gaming.lock"
            ${pkgs.util-linux}/bin/flock -n 9 || exit 0
            if systemctl --user is-active --quiet mac-keys-bridge.service; then
              systemctl --user stop mac-keys-bridge.service
              if ! niri msg action load-config-file --path "${config.xdg.configHome}/niri/gaming.kdl"; then
                systemctl --user start mac-keys-bridge.service
                exit 1
              fi
              notify-send 'Gaming keys on' 'Press Cmd + Space and select Toggle Gaming Keys to switch back.'
            else
              niri msg action load-config-file --path "${config.xdg.configHome}/niri/config.kdl"
              systemctl --user start mac-keys-bridge.service
              notify-send 'Desktop shortcuts restored'
            fi
          '';
        in {
          home.packages = [ gaming ];
          xdg.desktopEntries.mac-gaming = action "Toggle Gaming Keys" "input-gaming"
            "${gaming}/bin/mac-gaming" [ "game mode" "gaming mode" "restore desktop shortcuts" ];
        };
    };
    launcher.home = { config, osConfig, pkgs, ... }:
      let
        niri = osConfig.programs.niri.package;
        themeCommand = command config "theme";
        gaming = command config "gaming";
        locker = command config "lock";
        # Generate the list offline once at build time. No picker daemon or downloads.
        emojiList = pkgs.runCommand "mac-emoji" { } ''
          ${pkgs.gawk}/bin/awk -F '# ' '/; fully-qualified/ {
            sub(/ E[0-9.]+ /, "  ", $2); print $2
          }' ${pkgs.unicode-emoji.emoji-test}/share/unicode/emoji/emoji-test.txt > "$out"
          test -s "$out"
        '';

        history = pkgs.writeShellScript "mac-history" ''
          umask 077
          case "''${CLIPBOARD_STATE:-}" in sensitive|nil|clear) exit 0 ;; esac
          exec ${pkgs.cliphist}/bin/cliphist -db-path "$XDG_RUNTIME_DIR/mac-clipboard/db" \
            -max-items ${toString clipboardItems} -max-store-size 256KiB "$@"
        '';

        tools = pkgs.writeShellScript "mac-tools" ''
          set -eu -o pipefail
          case "$1" in
            emoji)
              item=$(fuzzel --dmenu --only-match --prompt="Emoji  " < ${emojiList}) || exit 0
              printf %s "''${item%% *}" | wl-copy
              ;;
            calc)
              expr=$(fuzzel --dmenu --prompt-only="Calculate  " </dev/null) || exit 0
              [ -n "$expr" ] || exit 0
              if result=$(timeout 6 ${pkgs.libqalculate}/bin/qalc -t " $expr" </dev/null) && [ -n "$result" ]; then
                printf %s "$result" | wl-copy
                notify-send -- 'Result copied' "$result"
              else
                notify-send 'Unable to calculate that expression'
              fi
              ;;
            history)
              [ -s "$XDG_RUNTIME_DIR/mac-clipboard/db" ] || { notify-send 'Clipboard history is empty'; exit 0; }
              row=$(${history} list | fuzzel --dmenu --only-match --with-nth=2 --prompt="Clipboard  ") || exit 0
              printf '%s\n' "$row" | ${history} decode | wl-copy
              ;;
            clear)
              ${history} wipe
              notify-send 'Clipboard history cleared'
              ;;
            quiet)
              makoctl mode -t quiet >/dev/null
              if ! makoctl mode | grep -qx quiet; then notify-send 'Do Not Disturb off'; fi
              ;;
            night)
              if systemctl --user is-active --quiet mac-night.service; then
                systemctl --user stop mac-night.service
              else
                systemctl --user start mac-night.service
              fi
              ;;
            suspend|reboot|poweroff)
              if [ "$1" != suspend ]; then
                answer=$(printf 'Cancel\nConfirm %s\n' "$1" | fuzzel --dmenu --only-match --lines=2 \
                  --prompt="Save your work first  ") || exit 0
                [ "$answer" = "Confirm $1" ] || exit 0
              fi
              exec systemctl "$1"
              ;;
          esac
        '';

        # A searchable control menu with no resident launcher.
        menu = pkgs.writeShellScriptBin "mac-controls" ''
          quiet=off; night=off; game=on
          makoctl mode | grep -qx quiet && quiet=on
          systemctl --user is-active --quiet mac-night.service && night=on
          systemctl --user is-active --quiet mac-keys-bridge.service && game=off
          choice=$(printf '%s\n' 'Applications' "Toggle Auto / Dark · $(${themeCommand} status)" \
            'Set Auto Mode' 'Set Light Mode' 'Set Dark Mode' 'Files' 'Terminal' 'Steam' \
            "Gaming keys ($game)" "Do Not Disturb ($quiet)" "Night tint ($night)" \
            'Calculator' 'Emoji' ${lib.optionalString (clipboardItems > 0) "'Clipboard history' 'Clear history'"} \
            'Wi-Fi' 'Bluetooth' 'Displays' 'Sound' 'Balanced power' 'Low power' \
            'Window Controls' 'Shortcuts' 'Lock screen' 'Sleep' 'Log out' 'Restart' 'Shut down' |
            fuzzel --dmenu --only-match --prompt="Controls  " --lines=12) || exit 0
          case "$choice" in
            Applications) exec fuzzel ;;
            'Toggle Auto / Dark'*) exec ${themeCommand} toggle ;;
            'Set Auto Mode')  exec ${themeCommand} auto ;;
            'Set Light Mode') exec ${themeCommand} light ;;
            'Set Dark Mode')  exec ${themeCommand} dark ;;
            Files)        exec nautilus --new-window ;;
            Terminal)     exec foot ;;
            Steam)        exec steam ;;
            Wi-Fi)        exec foot --app-id=mac-wifi -e nmtui ;;
            'Gaming keys'*) exec ${gaming} ;;
            'Do Not Disturb'*) exec ${tools} quiet ;;
            'Night tint'*) exec ${tools} night ;;
            Calculator)   exec ${tools} calc ;;
            Emoji)        exec ${tools} emoji ;;
            'Clipboard history') exec ${tools} history ;;
            'Clear history') exec ${tools} clear ;;
            Bluetooth)    exec blueman-manager ;;
            Displays)     exec ${command config "displays"} ;;
            Sound)        exec pavucontrol ;;
            'Balanced power') exec powerprofilesctl set balanced ;;
            'Low power')  exec powerprofilesctl set power-saver ;;
            'Window Controls') exec ${command config "window-controls"} ;;
            Shortcuts)    exec niri msg action show-hotkey-overlay ;;
            'Lock screen') exec ${locker} ;;
            'Log out')    exec niri msg action quit ;;
            Sleep)        exec ${tools} suspend ;;
            Restart)      exec ${tools} reboot ;;
            'Shut down')  exec ${tools} poweroff ;;
          esac
        '';
      in {
        home.packages = [ menu ];
        programs.fuzzel = {
          enable = true;
          settings = {
            main = {
              font = "Inter:size=12";
              fields = "filename,name,generic,keywords";
              terminal = "foot -e";
              prompt = ''"Search  "'';
              width = 40;
              lines = 8;
              horizontal-pad = 20;
              vertical-pad = 14;
              inner-pad = 7;
              include = "~/${active}/fuzzel.ini";
            };
            border = { width = 1; radius = 12; };
            key-bindings = {
              clipboard-paste = "Control+v Control+Shift+v Mod4+v XF86Paste";
              cursor-home = "Home Control+a Mod4+Left";
              cursor-end = "End Control+e Mod4+Right";
              cursor-left-word = "Control+Left Mod1+b Mod1+Left";
              cursor-right-word = "Control+Right Mod1+f Mod1+Right";
              delete-line-backward = "Control+u Mod4+BackSpace";
            };
          };
        };
        macbook.themeFiles = forModes (_: p: {
          "fuzzel.ini" = (pkgs.formats.ini { }).generate "fuzzel-colors.ini" {
            main.icon-theme = p.icons;
            colors = {
              background = "${p.surface}ff";
              text = "${p.text}ff";
              match = "${p.accent}ff";
              prompt = "${p.accent}ff";
              selection = "${p.selection}ff";
              selection-text = "${p.text}ff";
              selection-match = "${p.accent}ff";
              border = "${p.border}ff";
            };
          };
        });
        xdg.desktopEntries = {
          mac-calculator = action "Calculator" "accessories-calculator" "${tools} calc" [ "math" "qalc" ];
          mac-emoji = action "Emoji Picker" "face-smile-symbolic" "${tools} emoji" [ "symbols" ];
          mac-quiet = action "Toggle Do Not Disturb" "notifications-disabled-symbolic" "${tools} quiet"
            [ "DND" "focus" "notifications" ];
          mac-night = action "Toggle Night Tint" "night-light-symbolic" "${tools} night" [ "Night Shift" "night light" ];
          mac-controls = action "System Controls" "preferences-system" "${menu}/bin/mac-controls"
            [ "control center" "power" "Wi-Fi" "sleep" "restart" "shut down" ];
          mac-shortcuts = action "Keyboard Shortcuts" "input-keyboard"
            "${niri}/bin/niri msg action show-hotkey-overlay" [ "help" "keybindings" ];
          mac-monitor = action "Process Monitor" "utilities-system-monitor"
            "${pkgs.foot}/bin/foot --app-id=mac-monitor -e ${pkgs.btop}/bin/btop" [ "Activity Monitor" "btop" ];
        } // lib.optionalAttrs (clipboardItems > 0) {
          mac-history = action "Clipboard History" "edit-paste" "${tools} history" [ "paste" "cliphist" ];
        };
        systemd.user.services.mac-clipboard = lib.mkIf (clipboardItems > 0)
          (lib.recursiveUpdate
            (sessionService "Session-only text clipboard"
              "${pkgs.wl-clipboard}/bin/wl-paste --type text --watch ${history} store")
            { Service = { RuntimeDirectory = "mac-clipboard"; RuntimeDirectoryMode = "0700"; }; });
      };

    terminal.home = { pkgs, ... }:
      let
        colors = p: background: {
          inherit background;
          foreground = p.text;
          selection-foreground = p.text;
          selection-background = p.selection;
        };
      in {
        programs.foot = {
          enable = true;
          settings = {
            main = {
              font = "JetBrains Mono:size=11";
              pad = "12x10";
              include = "~/${active}/foot.ini";
            };
            colors-dark = colors theme.dark theme.dark.background;
            colors-light = colors theme.light theme.light.surface;
            key-bindings = {
              scrollback-home = "Control+Shift+Home";
              scrollback-end = "Control+Shift+End";
            };
          };
        };
        macbook.themeFiles = forModes (mode: _: {
          "foot.ini" = pkgs.writeText "foot-${mode}.ini" "initial-color-theme=${mode}\n";
        });
      };

    panel.home = { config, pkgs, ... }:
      let
        themeCommand = command config "theme";
        menu = command config "controls";
        osd = "${pkgs.swayosd}/bin/swayosd-client";
        # Without a forced -s path, Waybar follows the desktop portal and swaps
        # style-light.css and style-dark.css in place on a color-scheme change.
        barStyle = p: ''
          * { font-family: Inter, sans-serif; font-size: 13px; font-weight: 500; }
          window#waybar { color: #${p.text}; background: #${p.panel}; }
          #custom-controls { margin: 0 4px 0 16px; font-weight: 700; color: #${p.accent}; }
          #custom-theme { color: #${p.accent}; font-size: 18px; padding: 0 7px; }
          #custom-theme:hover { background: #${p.selection}; border-radius: 6px; }
          #workspaces button { color: #${p.muted}; padding: 0 9px; border: 0; border-radius: 6px; margin: 4px 1px; }
          #workspaces button.active { color: #${p.background}; background: #${p.accent}; }
          #battery.warning, #battery.low { color: #${p.warning}; }
          #workspaces button.urgent, #battery.critical { color: #${p.critical}; }
          #battery.charging { color: #${p.accent}; }
          #clock { margin: 0 14px 0 5px; color: #${p.text}; font-weight: 600; }
          tooltip { color: #${p.text}; background: #${p.surface}; border: 1px solid #${p.border}; }
          tooltip label { color: #${p.text}; }
        '';
      in {
        programs.waybar = {
          enable = true;
          systemd.enable = true;
          style = barStyle fallback;
          settings = [ {
            layer = "top";
            position = "top";
            height = 32;
            spacing = 10;
            modules-left = [ "custom/controls" "niri/workspaces" ];
            modules-right = [ "tray" "custom/theme" "network" "pulseaudio" "battery" "clock" ];
            "custom/theme" = {
              exec = "${themeCommand} bar";
              return-type = "json";
              interval = "once";
              signal = 8;
              exec-on-event = false;
              on-click = "${themeCommand} toggle";
              on-click-right = menu;
            };
            "custom/controls" = {
              format = "Menu";
              tooltip = false;
              on-click = menu;
              on-click-right = "fuzzel";
            };
            "niri/workspaces" = { format = "{value}"; };
            tray = { spacing = 8; icon-size = 16; };
            network = {
              format-wifi = "{essid}";
              format-ethernet = "Wired";
              format-disconnected = "Offline";
              max-length = 18;
              on-click = "foot --app-id=mac-wifi -e nmtui";
            };
            pulseaudio = {
              format = "Vol  {volume}%";
              format-muted = "Muted";
              on-click = "pavucontrol";
              on-click-right = "${osd} --output-volume mute-toggle";
              scroll-step = 5;
              max-volume = 100;
            };
            battery = {
              states = { warning = 20; low = 10; critical = 5; };
              events = {
                on-discharging-warning = "notify-send 'Battery at 20%' 'Consider connecting power.'";
                on-discharging-low = "notify-send -u critical 'Battery at 10%' 'Connect power soon.'";
                on-discharging-critical = "notify-send -u critical 'Battery at 5%' 'Save your work and plug in now.'";
              };
              format = "Bat  {capacity}%";
              format-charging = "AC  {capacity}%";
              format-plugged = "AC  {capacity}%";
              on-click = menu;
            };
            clock = {
              format = "{:%a  %b %d   %H:%M}";
              tooltip-format = "{:%Z (UTC%z)}\n<tt>{calendar}</tt>";
            };
          } ];
        };
        xdg.configFile = {
          "waybar/style-light.css".text = barStyle theme.light;
          "waybar/style-dark.css".text = barStyle theme.dark;
        };
        systemd.user.services.waybar.Unit = {
          Wants = [ "xdg-desktop-portal.service" ];
          X-Reload-Triggers = map (mode: toString config.xdg.configFile."waybar/style-${mode}.css".source) modes;
        };
      };

    feedback.home = { config, pkgs, ... }:
      let
        notifications = p: pkgs.writeText "mako.conf" ''
          font=Inter 11
          default-timeout=5000
          background-color=#${p.surface}
          text-color=#${p.text}
          border-color=#${p.accent}
          border-radius=9
          border-size=1
          padding=14
          [urgency=critical]
          border-color=#${p.critical}
          default-timeout=0
          [mode=quiet]
          invisible=1
          [mode=quiet urgency=critical]
          invisible=0
        '';

        osdStyle = p: pkgs.writeText "osd.css" ''
          window#osd { background: #${p.surface}; border: 1px solid #${p.border}; border-radius: 18px; }
          window#osd #container { margin: 16px; }
          window#osd image, window#osd label { color: #${p.text}; }
          window#osd trough, window#osd progress {
            border: none; min-height: 6px; border-radius: 8px; background: #${p.selection};
          }
          window#osd progress { background: #${p.accent}; }
        '';
      in {
        services.mako = {
          enable = true;
          settings.include = "~/${active}/mako.conf";
        };
        macbook.themeFiles = forModes (_: p: {
          "mako.conf" = notifications p;
          "osd.css" = osdStyle p;
        });
        xdg.configFile."swayosd/config.toml".source = (pkgs.formats.toml { }).generate "swayosd.toml" {
          server = {
            max_volume = 100;
            min_brightness = 5;
            show_percentage = true;
            keyboard_backlight = false;
            duration = 850;
          };
          client = { };
        };
        services.swayosd = {
          enable = true;
          stylePath = "${config.home.homeDirectory}/${active}/osd.css";
        };
      };

    lockScreen = {
      nixos.security.pam.services.swaylock.fprintAuth = cfg.touchID;
      home = { config, osConfig, pkgs, ... }:
        let
          niri = osConfig.programs.niri.package;
          lockConfig = p: pkgs.writeText "swaylock.conf" ''
            font=Inter
            color=${p.background}
            scaling=fill
            indicator-radius=64
            indicator-thickness=5
            line-uses-inside
            inside-color=${p.surface}
            inside-ver-color=${p.surface}
            inside-wrong-color=${p.surface}
            inside-clear-color=${p.surface}
            inside-caps-lock-color=${p.surface}
            ring-color=${p.border}
            ring-clear-color=${p.border}
            ring-ver-color=${p.accent}
            ring-wrong-color=${p.critical}
            ring-caps-lock-color=${p.warning}
            key-hl-color=${p.accent}
            bs-hl-color=${p.warning}
            caps-lock-key-hl-color=${p.accent}
            caps-lock-bs-hl-color=${p.critical}
            separator-color=${p.surface}
            text-color=${p.text}
            text-clear-color=${p.text}
            text-ver-color=${p.text}
            text-caps-lock-color=${p.warning}
            text-wrong-color=${p.critical}
          '';
          # Each lock snapshots one palette. Never signal a running locker.
          themeRoot = "${config.xdg.configHome}/macbook/themes";
          locker = pkgs.writeShellScriptBin "mac-lock" ''
            base=${lib.escapeShellArg themeRoot}
            dir=$(${pkgs.coreutils}/bin/readlink "$HOME/${active}")
            case "$dir" in
              "$base/light"|"$base/dark") ;;
              *) dir="$base/${fallbackMode}" ;;
            esac
            exec ${pkgs.swaylock}/bin/swaylock -f -C "$dir/swaylock.conf" -i "$dir/wallpaper.png"
          '';
          lock = "${locker}/bin/mac-lock";
        in {
          home.packages = [ locker ];
          programs.swaylock.enable = true;
          macbook.themeFiles = forModes (_: p: { "swaylock.conf" = lockConfig p; });
          services.swayidle = {
            enable = true;
            events = { inherit lock; before-sleep = lock; };
            timeouts = [
              { timeout = 600; command = lock; }
              {
                timeout = 660;
                command = "${niri}/bin/niri msg action power-off-monitors";
                resumeCommand = "${niri}/bin/niri msg action power-on-monitors";
              }
            ];
          };
        };
    };

    appearance = {
      nixos = {
        # The NixOS qt5ct option installs both Qt 5 and Qt 6 platform plugins.
        qt = { enable = true; platformTheme = "qt5ct"; };
        programs.dconf.enable = true;
      };
      home = { config, osConfig, pkgs, ... }:
        let
          niri = osConfig.programs.niri.package;
          themeCommand = "${themeTool}/bin/mac-theme";
          themeRoot = "${config.xdg.configHome}/macbook/themes";
          # zone.tab stores the reference point as ±DDMM[SS]±DDDMM[SS]. Use the
          # solar elevation at this instant, including polar day and polar night.
          solarPython = pkgs.python3.withPackages (ps: [ ps.astral ]);
          solarMode = pkgs.writeText "mac-sun.py" ''
            from datetime import datetime, timezone
            from pathlib import Path
            import re
            from astral import Observer
            from astral.sun import elevation

            def degrees(value, width):
                digits = value[1:].ljust(width + 4, "0")
                d, m, s = int(digits[:width]), int(digits[-4:-2]), int(digits[-2:])
                return (-1 if value[0] == "-" else 1) * (d + m / 60 + s / 3600)

            def daytime(now):
                # Two cities with the same clock rules can have different daylight.
                # Prefer the configured name. Resolve aliases only if it has no entry.
                localtime = Path("/etc/localtime")
                paths = [localtime.readlink(), localtime.resolve()] if localtime.is_symlink() else []
                with open("${pkgs.tzdata}/share/zoneinfo/zone.tab", encoding="utf-8") as zones:
                    rows = (line.rstrip().split("\t") for line in zones if not line.startswith("#"))
                    points = {row[2]: row[1] for row in rows if len(row) >= 3}
                for path in paths:
                    zone = str(path).split("/zoneinfo/")[-1].removeprefix("posix/").removeprefix("right/")
                    if zone in points:
                        lat, lon = re.fullmatch(r"([+-]\d+)([+-]\d+)", points[zone]).groups()
                        place = Observer(degrees(lat, 2), degrees(lon, 3))
                        return elevation(place, now, with_refraction=False) >= -0.833
                return 7 <= now.astimezone().hour < 19

            print("light" if daytime(datetime.now(timezone.utc)) else "dark")
          '';

          # Store the user's policy separately from the effective palette. The timer
          # never edits the policy. A shared lock serializes it with manual changes.
          themeTool = pkgs.writeShellScriptBin "mac-theme" ''
            set -eu
            umask 077
            export PATH=${lib.makeBinPath [ pkgs.coreutils pkgs.util-linux pkgs.systemd ]}:"''${PATH:-}"
            state="$HOME/.local/state/macbook-theme"
            mkdir -p "$state"
            exec 9>>"$state/lock"
            flock -x 9
            mode=""
            if [[ -r $state/mode ]]; then mode=$(< "$state/mode"); fi
            case "$mode" in auto|dark|light) ;; *) mode=${lib.escapeShellArg theme.defaultMode} ;; esac
            current=$(readlink "$state/current" || true)
            action=''${1:-toggle}
            case "$action" in
              status|bar)
                case "$mode" in
                  auto)
                    icon="◐"
                    case "$current" in */light) label="Auto (light)" ;; */dark) label="Auto (dark)" ;; *) label=Auto ;; esac ;;
                  light) icon="☀"; label="Light" ;;
                  dark)  icon="☾"; label="Dark" ;;
                esac
                if [[ $action == status ]]; then
                  echo "$label"
                else
                  printf '{"text":"%s","tooltip":"%s  ·  Toggle Auto / Dark  ·  Ctrl + Cmd + T"}\n' "$icon" "$label"
                fi
                exit 0 ;;
              prepare) ;;
              sync) [[ $mode == auto ]] || exit 0 ;;
              toggle) if [[ $mode == dark ]]; then mode=auto; else mode=dark; fi ;;
              auto|light|dark) mode=$action ;;
              *) echo 'Usage: mac-theme [auto|light|dark|toggle|status]' >&2; exit 2 ;;
            esac

            palette=$mode
            if [[ $mode == auto ]]; then
              palette=$(${solarPython}/bin/python3 -s ${solarMode})
            fi
            base=${lib.escapeShellArg themeRoot}
            target="$base/$palette"
            test -r "$target/niri.kdl"
            if [[ $action != prepare && $action != sync ]]; then
              echo "$mode" > "$state/mode.new"
              mv -fT "$state/mode.new" "$state/mode"
            fi
            # Retry a failed settings update at the next Auto check.
            if [[ $action == prepare || $target != "$current" ]]; then
              touch "$state/pending"
              ln -sfnT "$target" "$state/current"
            fi
            # Auto and forced Dark can look identical after sunset. Refresh just
            # the mode indicator in that case. Skip idle timer ticks entirely.
            if [[ $action != prepare && -n ''${NIRI_SOCKET:-} && ( $action != sync || -e $state/pending ) ]]; then
              systemctl --user kill --kill-whom=main --signal=RTMIN+8 waybar.service || true
            fi
            [[ -e $state/pending ]] || exit 0

            for plugin in qt5ct qt6ct; do
              dir="''${XDG_CONFIG_HOME:-$HOME/.config}/$plugin"
              file="$dir/$plugin.conf"
              if [[ -e $file || -L $file ]]; then
                case "$(readlink "$file" || true)" in
                  "$base/light/qt.conf"|"$base/dark/qt.conf") ;;
                  *) continue ;; # Respect an existing personal Qt configuration.
                esac
              fi
              # Both Qt plugins watch their own config directory for changes.
              mkdir -p "$dir"
              ln -sfnT "$target/qt.conf" "$file"
            done

            case "$palette" in
              dark)  gtk=${lib.escapeShellArg theme.dark.gtk}; icons=${lib.escapeShellArg theme.dark.icons}; signal=USR1 ;;
              light) gtk=${lib.escapeShellArg theme.light.gtk}; icons=${lib.escapeShellArg theme.light.icons}; signal=USR2 ;;
            esac
            export GSETTINGS_SCHEMA_DIR="${pkgs.glib.getSchemaPath pkgs.gsettings-desktop-schemas}"
            gs=${pkgs.glib.bin}/bin/gsettings
            schema=org.gnome.desktop.interface
            if [[ $action != prepare && -n ''${NIRI_SOCKET:-} && $target != "$current" ]]; then
              ${niri}/bin/niri msg action load-config-file || true
              ${pkgs.mako}/bin/makoctl reload || true
              systemctl --user --no-block try-restart swayosd.service mac-wallpaper.service || true
              ${pkgs.procps}/bin/pkill -"$signal" -u "$UID" -x foot || true
            fi
            "$gs" set "$schema" gtk-theme "$gtk"
            "$gs" set "$schema" icon-theme "$icons"
            "$gs" set "$schema" color-scheme "prefer-$palette"
            rm -f "$state/pending"
          '';
        in {
          # Each feature contributes its own light and dark files. The home
          # generation contains both immutable sets. Only the selection changes.
          options.macbook.themeFiles = mkOption {
            type = types.attrsOf (types.attrsOf types.package);
            internal = true;
          };
          config = {
            home.packages = with pkgs; [
              themeTool gnome-themes-extra papirus-icon-theme adwaita-icon-theme
            ];
            dconf.settings."org/gnome/desktop/interface" = {
              accent-color = theme.systemAccent;
              cursor-theme = "Adwaita";
            };
            xdg.configFile = {
              "macbook/themes".source = pkgs.linkFarm "macbook-themes"
                (lib.concatMap (mode: lib.mapAttrsToList (name: path: {
                  name = "${mode}/${name}";
                  inherit path;
                }) config.macbook.themeFiles.${mode}) modes);
              "systemd/user/niri.service.d/10-macbook-theme.conf".text = ''
                [Service]
                ExecStartPre=-${themeCommand} prepare
              '';
            };
            xdg.desktopEntries = {
              mac-theme = action "Toggle Auto / Dark" "preferences-desktop-theme" "${themeCommand} toggle"
                [ "theme" "appearance" "toggle dark mode" ];
              mac-auto = action "Set Auto Mode" "preferences-system-time" "${themeCommand} auto"
                [ "theme" "appearance" "automatic" "sunrise" "sunset" ];
              mac-light = action "Set Light Mode" "weather-clear" "${themeCommand} light"
                [ "theme" "appearance" ];
              mac-dark = action "Set Dark Mode" "weather-clear-night" "${themeCommand} dark"
                [ "theme" "appearance" ];
            };
            systemd.user = {
              timers.mac-theme-sync = {
                Unit = {
                  Description = "Follow local sunrise and sunset";
                  PartOf = [ "graphical-session.target" ];
                };
                Timer = {
                  OnCalendar = "*:0/5";
                  AccuracySec = "10s";
                  OnTimezoneChange = true;
                  OnClockChange = true;
                };
                Install.WantedBy = [ "graphical-session.target" ];
              };
              services.mac-theme-sync = {
                Unit = {
                  Description = "Update the desktop in Auto mode";
                  PartOf = [ "graphical-session.target" ];
                  After = [ "niri.service" ];
                  ConditionEnvironment = "NIRI_SOCKET";
                };
                Service = { Type = "oneshot"; ExecStart = "${themeCommand} sync"; };
              };
            };
            home.checks = [ (pkgs.runCommand "check-macbook-appearance" { } ''
              export HOME="$TMPDIR"
              mkdir -p "$HOME/${active}"
              case "$(${solarPython}/bin/python3 -s ${solarMode})" in light|dark) ;; *) exit 1 ;; esac
              for mode in light dark; do
                files=${config.xdg.configFile."macbook/themes".source}/$mode
                for f in fuzzel.ini foot.ini; do
                  ln -sfnT "$files/$f" "$HOME/${active}/$f"
                done
                ${pkgs.fuzzel}/bin/fuzzel --check-config --config=${config.xdg.configFile."fuzzel/fuzzel.ini".source}
                ${pkgs.foot}/bin/foot --check-config --config=${config.xdg.configFile."foot/foot.ini".source}
              done
              touch "$out"
            '') ];
          };
        };
    };

    qtPalette.home = { pkgs, ... }:
      let
        # Qt 5 reads through PlaceholderText. Qt 6 also reads the final Accent.
        qtPalette = p:
          let
            colors = ink: with p; lib.concatMapStringsSep ", " (c: "#ff${c}") [
              ink panel surface surface border border ink text ink surface background
              background accent surface accent accent panel background panel ink muted accent
            ];
          in pkgs.writeText "qt-colors.conf" ''
            [ColorScheme]
            active_colors=${colors p.text}
            inactive_colors=${colors p.text}
            disabled_colors=${colors p.muted}
          '';
        qtConfig = p: pkgs.writeText "qt.conf" ''
          [Appearance]
          style=Fusion
          custom_palette=true
          color_scheme_path=${qtPalette p}
          icon_theme=${p.icons}
        '';
      in {
        macbook.themeFiles = forModes (_: p: { "qt.conf" = qtConfig p; });
      };

    wallpaper.home = { pkgs, ... }:
      let
        # One landscape, rasterized twice at build time. The shared horizon keeps
        # the desktop and lock screen aligned. No downloads or animation process.
        landscape = mode:
          let tone = light: dark: if mode == "light" then light else dark;
          in pkgs.writeText "inlet-${mode}.svg" ''
            <svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink"
                 width="2880" height="1800" viewBox="0 0 1600 1000">
              <defs>
                <linearGradient id="sky" x2="0" y2="1">
                  <stop stop-color="#${tone "86bccc" "0b1427"}"/>
                  <stop offset=".65" stop-color="#${tone "dceddf" "254661"}"/>
                  <stop offset="1" stop-color="#${tone "ffdda8" "658b98"}"/>
                </linearGradient>
                <linearGradient id="water" x2="0" y2="1">
                  <stop stop-color="#${tone "fce2bf" "557888"}"/>
                  <stop offset=".24" stop-color="#${tone "acced0" "284558"}"/>
                  <stop offset="1" stop-color="#${tone "508b98" "0d1c2b"}"/>
                </linearGradient>
                <radialGradient id="halo">
                  <stop stop-color="#${tone "ffd692" "88d6db"}" stop-opacity="${tone ".96" ".22"}"/>
                  <stop offset="1" stop-color="#${tone "ffe4a8" "80bcd7"}" stop-opacity="0"/>
                </radialGradient>
                <g id="inlet">
                  <path fill="#${tone "adc4bf" "42657a"}" d="M0 365L384 394 528 359 580 376 650 369 797 433 858 424 990 480 1135 422 1210 430 1348 364 1600 328V594H0Z"/>
                  <path fill="#${tone "83abb0" "304e66"}" d="M0 300L198 344 304 323 464 412 535 428 647 491 778 510 872 537 1026 552 1264 451 1324 456 1499 354 1600 345V594H0Z"/>
                  <path fill="#${tone "548c99" "203b50"}" d="M0 312L107 353 158 349 292 415 356 425 497 498 558 508 669 563 877 594H0Z"/>
                  <path fill="#${tone "346f7f" "152e43"}" d="M1600 370L1458 440 1363 463 1252 522 1126 546 1055 574 916 594H1600Z"/>
                  <path fill="#${tone "1a5363" "0d2032"}" d="M0 409L76 416 189 477 248 487 360 551 550 594H0Z"/>
                </g>
              </defs>
              <rect width="1600" height="594" fill="url(#sky)"/>
              <circle cx="900" cy="318" r="410" fill="url(#halo)"/>
              ${lib.optionalString (mode == "dark") ''
                <path stroke="#e2f8ff" stroke-linecap="round" stroke-width="3" opacity=".7"
                  d="M285 130h.1M383 278h.1M430 255h.1M626 119h.1M688 238h.1M796 301h.1M983 145h.1M1150 192h.1M1357 301h.1M1484 159h.1"/>
              ''}
              <circle cx="900" cy="318" r="${tone "76" "54"}" fill="#${tone "fffbe1" "ddf7f2"}"/>
              <rect y="594" width="1600" height="406" fill="url(#water)"/>
              <use xlink:href="#inlet"/>
              <use xlink:href="#inlet" transform="translate(0 1039.5) scale(1 -.75)" opacity=".52"/>
              <path fill="#${tone "fff9d7" "b3dfde"}" opacity=".65"
                d="M829 594h142l-87 4zM838 604h128l-61 4zM862 616h121l-72 4zM811 628h107l-54 4zM849 646h119l-76 5zM882 663h60l-32 3zM832 689h94l-48 3zM882 719h88l-73 3zM837 768h70l-31 2z"/>
            </svg>
          '';
      in {
        macbook.themeFiles = forModes (mode: _: {
          "wallpaper.png" = pkgs.runCommand "inlet-${mode}.png" { } ''
            ${pkgs.resvg}/bin/resvg ${landscape mode} "$out"
          '';
        });
        systemd.user.services.mac-wallpaper = sessionService "Desktop wallpaper"
          "${pkgs.swaybg}/bin/swaybg -i %h/${active}/wallpaper.png -m fill";
      };

    nightTint.home = { pkgs, ... }:
      let
        # Some Apple panels expose a colour matrix without a gamma table. Use a
        # click-through warm overlay on demand. It runs only while enabled, avoids
        # polling and needs no location data. The tint can appear in screen shares.
        night = pkgs.runCommandCC "mac-night" {
          nativeBuildInputs = [ pkgs.pkg-config ];
          buildInputs = [ pkgs.gtk3 pkgs.gtk-layer-shell ];
        } ''
          cat > night.c <<'EOF'
          #include <gtk/gtk.h>
          #include <gtk-layer-shell.h>

          static gboolean draw(GtkWidget *window, cairo_t *cr, gpointer data) {
              cairo_set_operator(cr, CAIRO_OPERATOR_SOURCE);
              cairo_set_source_rgba(cr, 1.0, 0.48, 0.10, 0.14);
              cairo_paint(cr);
              return TRUE;
          }

          static void add(GdkDisplay *display, GdkMonitor *monitor, gpointer data) {
              GtkWidget *widget = gtk_window_new(GTK_WINDOW_TOPLEVEL);
              GtkWindow *win = GTK_WINDOW(widget);
              gtk_layer_init_for_window(win);
              gtk_layer_set_namespace(win, "mac-night");
              gtk_layer_set_monitor(win, monitor);
              gtk_layer_set_layer(win, GTK_LAYER_SHELL_LAYER_OVERLAY);
              gtk_layer_set_exclusive_zone(win, -1);
              gtk_layer_set_keyboard_mode(win, GTK_LAYER_SHELL_KEYBOARD_MODE_NONE);
              for (int e = 0; e < GTK_LAYER_SHELL_EDGE_ENTRY_NUMBER; ++e)
                  gtk_layer_set_anchor(win, e, TRUE);
              gtk_widget_set_visual(widget, gdk_screen_get_rgba_visual(gtk_widget_get_screen(widget)));
              gtk_widget_set_app_paintable(widget, TRUE);
              g_signal_connect(widget, "draw", G_CALLBACK(draw), NULL);
              gtk_widget_realize(widget);
              cairo_region_t *empty = cairo_region_create();
              gtk_widget_input_shape_combine_region(widget, empty);
              cairo_region_destroy(empty);
              g_object_set_data_full(G_OBJECT(monitor), "tint", g_object_ref(widget), g_object_unref);
              gtk_widget_show(widget);
          }

          static void drop(GdkDisplay *display, GdkMonitor *monitor, gpointer data) {
              GtkWidget *widget = g_object_steal_data(G_OBJECT(monitor), "tint");
              if (widget) {
                  gtk_widget_destroy(widget);
                  g_object_unref(widget);
              }
          }

          int main(int argc, char **argv) {
              gtk_init(&argc, &argv);
              if (!gtk_layer_is_supported()) return 1;
              GdkDisplay *display = gdk_display_get_default();
              g_signal_connect(display, "monitor-added", G_CALLBACK(add), NULL);
              g_signal_connect(display, "monitor-removed", G_CALLBACK(drop), NULL);
              for (int i = 0; i < gdk_display_get_n_monitors(display); ++i)
                  add(display, gdk_display_get_monitor(display, i), NULL);
              gtk_main();
              return 0;
          }
          EOF
          $CC -O2 night.c -o "$out" $(pkg-config --cflags --libs gtk+-3.0 gtk-layer-shell-0)
        '';
      in {
        systemd.user.services.mac-night = {
          Unit = {
            Description = "Warm screen tint";
            PartOf = [ "graphical-session.target" ];
            ConditionEnvironment = "NIRI_SOCKET";
          };
          Service = {
            Environment = [ "GDK_BACKEND=wayland" ];
            ExecStart = toString night;
            Slice = "session.slice";
          };
        };
      };
  };

  # The same top-level module interface works for every feature. Labels in
  # evaluation errors identify the feature even though all live in one file.
  desktop = lib.evalModules {
    modules = [
      {
        options = {
          nixos = mkOption { type = types.deferredModule; };
          home = mkOption { type = types.deferredModule; };
        };
      }
    ] ++ lib.mapAttrsToList (name: feature:
      lib.setDefaultModuleLocation "macbook.nix#${name}" feature
    ) features;
  };
in
{
  options.macbook = preferences;
  imports = [ desktop.config.nixos ];
}
