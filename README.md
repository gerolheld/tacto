# tacto

**[Русский](README.ru.md)**

A desktop shell for Hyprland built with Quickshell: panel, island, dock, widgets, launcher, quick settings, notifications, lock screen, and a settings window for all of it, so you never have to edit files.

![Desktop](docs/img/en-desktop.webp)

| | |
|---|---|
| ![Desktop with the Arcs wallpaper](docs/img/en-arcs.webp) | ![Light theme with a live background](docs/img/en-light.webp) |
| ![Clay theme](docs/img/en-clay.webp) | ![A minimal desktop, Folds wallpaper](docs/img/en-folds.webp) |
| ![Building your own widget](docs/img/en-craft.webp) | ![Pins, a live background](docs/img/en-pins.webp) |
| ![Editing widgets](docs/img/en-widgets.webp) | ![Window overview](docs/img/en-overview.webp) |
| ![Game overlay](docs/img/en-game.webp) | ![Settings window](docs/img/en-settings.webp) |

## Install

You need an Arch-based system (Arch, CachyOS, EndeavourOS and others), or any other system that already has **Hyprland 0.57+** and **Quickshell 0.3+**.

One command:

```bash
curl -fsSL https://raw.githubusercontent.com/gerolheld/tacto/main/install.sh | bash
```

Or take your time: download it, read it, look at the plan, then install.

```bash
curl -fsSL https://github.com/gerolheld/tacto/archive/refs/heads/main.tar.gz | tar xz
cd tacto-main
less install.sh
./install.sh --dry-run
./install.sh
```

The installer shows what it is going to do and waits for a yes. Then it:

- installs missing packages with `sudo pacman -S --needed` (only on Arch and derivatives, elsewhere it tells you what is missing);
- puts tacto in `~/.local/share/tacto` and links it from `~/.config/quickshell/tacto`;
- adds **one line** to the end of your `~/.config/hypr/hyprland.lua`. If you have no Hyprland config yet, it offers a ready base config;
- shows which shortcuts you already use and asks whose to keep;
- asks whether to use the tacto window look or keep yours;
- copies everything it changes to `~/.config/tacto/backups`. If something fails, it puts everything back.

Run it as yourself, not with sudo. Running it again is safe and repairs damaged program files.

tacto switches apps (GTK) between light and dark along with its own theme. It colors the kitty terminal only if you include its file yourself. You can turn this off in settings: System → General → Color terminal and GTK. Uninstalling puts back what was set before. The power profile stays as your system had it on the first start; after that the performance modes change it.

## Update

```bash
~/.config/quickshell/tacto/update.sh
```

Or use the button: `Super+I` → About → Check for updates. tacto never looks for updates on its own.

- Settings, widgets, presets and wallpapers stay as they were. If a new version changes a default, you keep the old value.
- If the new version needs more packages, it lists them and installs them with sudo.
- A new shortcut never takes a key you already use: it waits in settings.
- The new version goes to its own folder. If it does not start, the previous one comes back right away, with your settings.
- To go back yourself: `~/.config/quickshell/tacto/update.sh --back`

## Uninstall

```bash
~/.config/quickshell/tacto/uninstall.sh
```

Removes the line from `hyprland.lua`, the link and the program. Settings stay by default, `--purge` removes them too. Packages are left alone.

## Main shortcuts

| Keys | Action |
|---|---|
| `Super+I` | settings |
| `Super` on its own, `Super+R` | launcher: apps, windows, settings, maths, commands |
| `Super+G` | game overlay: crosshair, volume of every app, clipboard, pinned windows |
| `Super+Tab`, `Super+Tab` again | overview of this workspace, of all workspaces |
| `Super+Y`, `Super+Alt+wheel` | window ribbon, scroll it sideways |
| `Super+A` | quick settings and notifications |
| `Super+X` | dashboard |
| `Super+V`, `Super+.` | clipboard, emoji |
| `Super+B`, `Super+N` | dock, island |
| `Super+O` | keep the window on top as a small one, press again to put it back |
| `Super+L`, `Ctrl+Alt+Delete` | lock, power menu |
| `Super+Shift+S`, `Super+Print` | screenshot of an area (`Print` works too), of the whole screen |
| `Super+Alt+R` | screen recording |
| `Super+1…0`, with `Shift` | go to a workspace, move a window there |

The layout follows what other Hyprland setups use. Before 0.13.0 it was different: settings → Shortcuts → Previous shortcuts brings it back with one click.

tacto shortcuts can be changed in settings, Shortcuts section. So can yours, if they are in `~/.config/hypr/config/binds.lua`. The rest are listed there, but are edited in their own files.

## Widgets

Right-click an empty spot on the desktop, or press and hold, to start editing.

- Put them anywhere: the grid runs from edge to edge. The panel and the dock always stay on top of widgets.
- Resize by the right edge, the bottom edge or the corner. The arrow keys with `Shift` resize too.
- `Super+I` → Widgets: a menu that shows every widget the way it will look on the desktop, with its size, material and options.
- Spectrum, Pulse, Relief, Poster, Cassette, VU meters and Mixer go with your music. When the sound stops, the waves settle to a flat line and stay still.
- **Build your own**: the button is at the top while you edit the desktop. Nine kinds of blocks (sound bars and rings, dials, text, cover, picture, shape, icon) that you drag around, tie to music or PC sensors, and give an action on click. Up to eight blocks in a widget, eight ready-made ones to start from.
- **Third-party widgets**: the Third-party tab next to it has a ready task to copy into an AI chat, and an Add button for the answer or for a widget someone sent you. Such a widget is a program with the same rights as tacto. Before installing, tacto points out if the code runs programs, goes online or reads files, but the check is simple and does not see everything: add only what you trust.
- Lyrics come from [LRCLIB](https://lrclib.net) and are off by default: nothing is requested until you turn them on.

## Window overview and workspaces

- `Super+Tab` shows every window of the workspace, with a strip of workspaces below. Drag a window to another workspace, close it, or just start typing to find it.
- It also opens from a dock button, a four-finger swipe up on the touchpad and, like in KDE, a screen corner: move the mouse there to open it, once more to close it. Pick the corner here: `Super+I` → Windows → Window overview.
- `Super+Y` puts windows on a ribbon: they stand in a row and scroll sideways with `Super+Alt+wheel` or `Super+arrows`. `Super+Alt+arrows` move a window and change its width.
- Up to 99 workspaces. In the overview of all workspaces the plus adds one and the cross in the corner removes one: its windows move to the next workspace. With several monitors only the last empty one can be removed.
- **Game workspace**: a game opens on its own last workspace with no panel, widgets or window effects, and closing it takes you back. Off by default: Games and speed → Pause in games.
- How workspaces switch (direction, look, speed, spring, wrap around) is set in the same place: Switching desktops.

## Themes and PC load

- `Super+I` → Appearance: Dot and Clay, light and dark. Wallpaper is chosen separately, any wallpaper with any style. There are live backgrounds (Eclipse, Balls, Pins, Slice, Blobs) and still ones (Folds, Heights, Halftone, Arcs).
- The island has tabs: music no longer hides PC load and the rest. During a game it can also show notifications: none, urgent, chosen apps or all.
- The island shows processor and graphics load. Click it for graphs, temperatures and the heaviest programs. When it appears and what it warns about: Island → PC load.

## Screen recording

`Super+A` → the recording tile. Before you start, choose sound, microphone, cursor, the whole screen or an area, and the frame rate. To record one window, choose Area and click the window. The microphone is off by default. If you record with it, a button in the island mutes it. Quality, codec, separate tracks and the folder: `Super+I` → Screen recording.

## If something breaks

First aid is in `~/.config/quickshell/tacto/tools/tacto-switch`, shortened to `tacto-switch` below. It also works from a console: `Ctrl+Alt+F3`.

- **The shell is gone.** `tacto-switch restart`. `qs log -p ~/.config/quickshell/tacto` shows what went wrong.
- **It broke after an update.** `~/.config/quickshell/tacto/update.sh --back`, this also works from a console.
- **Hyprland complains about the config.** `tacto-switch safe` takes the tacto line out of `hyprland.lua` and leaves Hyprland with your own shortcuts. To go back: `tacto-switch tacto`.
- **Settings are wrong.** Copies are in `~/.config/tacto/backups`. The last working one is `last-good.json`, you can put it in place of `~/.config/tacto/settings.json`. tacto never overwrites a damaged file, it moves it to the same folder.
- **No notifications, or two panels.** Remove waybar, dunst, mako, swaync or another shell from autostart: only one program can show notifications.
- **The screen is locked and will not open.** Log in on a console, run `tacto-switch unlock`, and please open an issue.

When you open an issue, add the output of `qs log -p ~/.config/quickshell/tacto` and the versions from the About page.

## What has been tested and what has not

To be honest: tacto was made on one computer, and this is version 0.14.

**Tested:** Hyprland 0.57.2, Quickshell 0.3.2 (both the Arch `quickshell` package and `quickshell-git`), Intel graphics, a desktop computer, CachyOS. Installing, installing again, updating, rolling back a broken update and uninstalling were tested with an empty home folder.

**Not tested on real hardware:** NVIDIA and AMD, laptops (battery, screen brightness, closing the lid), Wi-Fi and Bluetooth, several real monitors, a freshly installed system, distributions that are not based on Arch, Spotify sign-in and Discord against the real services (only simulated ones), unlocking the screen with systemd-homed or network accounts. The code for these is there, so bug reports are especially useful.

**Limits:**

- Settings live in `~/.config` only, another `XDG_CONFIG_HOME` is not supported.
- `hyprland.conf` will not work: Hyprland 0.57 only reads `hyprland.lua`. The installer leaves your old file alone but does not convert it.
- Languages: Russian, Ukrainian, English, Polish, Chinese. Emoji names are in Russian only, but you can search in English.
- Hyprland looks up letter shortcuts in the first keyboard layout: the first one in `kb_layout` has to be Latin, for example `us,ru`.
- Volume needs PipeWire, the Wi-Fi list needs NetworkManager.

## Optional

- **Live Wallpaper Engine wallpapers**: the third-party [waywallen](https://github.com/waywallen/waywallen) engine, 217 MB. `~/.config/quickshell/tacto/tools/install-engine.sh`. You need Wallpaper Engine itself in Steam.
- **Spotify and Discord**: `Super+I` → Integrations. Signing in to Spotify takes Premium, your own app on developer.spotify.com and a password store such as `gnome-keyring`: without one the sign-in is not saved.
- **Weather**: name your city in the widget. Forecasts come from [Open-Meteo](https://open-meteo.com), nothing is requested until you name a city.

## Dependencies

<details><summary>Arch packages, the installer takes care of them</summary>

Required: `hyprland` `quickshell` `qt6-multimedia` `qt6-multimedia-ffmpeg` `qt6-svg` `qt6-imageformats` `grim` `imagemagick` `wl-clipboard` `cliphist` `hyprpicker` `libnotify` `cava` `curl` `python` `xdg-utils` `xdg-user-dirs` `glib2` `gtk3` `pipewire` `pipewire-pulse` `wireplumber` `upower` `hyprpolkitagent` `iproute2` `pciutils` `libsecret` `kitty` `procps-ng` `xdg-desktop-portal-hyprland` `fontconfig`

Unless you use a replacement: `power-profiles-daemon`, `noto-fonts-emoji` (emoji font), `xdg-desktop-portal-gtk` (file dialogs), `noto-fonts-cjk` (if your system language is Chinese). If you have an adapter: `bluez`. The installer does not add `networkmanager`, so as not to break your network: without it only the Wi-Fi list stays empty.

Optional: `swappy` (edit screenshots), `gpu-screen-recorder` (screen recording), `slurp` (recording an area), `ddcutil` (monitor brightness), `gnome-keyring` (keeps the Spotify sign-in if you have no other password store), `libarchive` (live wallpaper engine), `pacman-contrib` (updates widget), `thunar` (if you have no file manager).

</details>

## Licenses

tacto: © 2026 gerolheld, [GPL-3.0](LICENSE). Use it, change it and share it, but if you share a modified version, it has to stay open under the same license.

Third-party parts: the fonts [Doto](https://github.com/oliverlalan/Doto), [Geist](https://github.com/vercel/geist-font) and [Matrix Sans](https://github.com/FriedOrange/MatrixSans) (SIL OFL 1.1, texts in `assets/fonts`), emoji names from Unicode CLDR (`assets/LICENSE-UNICODE.txt`). Icons and sounds are original.

tacto is not affiliated with Hyprland, Quickshell, Spotify, Discord, Valve or Wallpaper Engine. Their names belong to their owners.

Author: [gerolheld](https://github.com/gerolheld)
