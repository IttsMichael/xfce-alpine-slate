# XFCE Alpine Slate (Linux From Scratch)

A clean, cohesive cool-slate dark desktop theme for **XFCE 4.20 on Linux From Scratch (LFS)** — tuned to a misty alpine mountain palette, with zero root access required.

## What's Included

- **Window Manager (`ModernDark-Large`)**: Custom `xfwm4` theme with large `46×44px` rounded dark buttons, subtle slate borders, and pre-rendered PNG assets (works even if LFS `gdk-pixbuf` has no SVG loader).
- **GTK3 / GTK4 Theme**: `adw-gtk3-dark` lifted from ultra-dark to a balanced cool alpine slate via custom `gtk.css`, with proper selection/menu highlights, frosted translucent panels, and terminal padding.
- **Icons (`Papirus-Dark`)**: Automatically downloaded from upstream, with automatic SVG→PNG conversion via `rsvg-convert` if your LFS `gdk-pixbuf` doesn't include an SVG loader.
- **Rofi Launcher (`alpine-slate`)**: KDE/Windows-style bottom-docked 2-pane launcher toggled with **`Super`**:
  - Fuzzy-sorted app grid (`Apps`), `Quick` launcher (Terminal, Thunar, Firefox, Spotify, Settings, Screenshot, Home, Downloads), `Windows` switcher, and `Power` menu (Lock, Suspend, Log Out, Reboot, Shut Down)
  - Live right-hand **Clock** and **System Specs** (RAM, Disk, Load, Uptime, Battery) widgets
  - Lightweight Windows/KDE-style slide-up/fade-in and slide-down/fade-out (`Super` toggle) animation via Python 3 + `libX11` (no `picom` required)
- **Screen Locker (`xsecurelock`)**: Automatically built into `~/.local` against host PAM (no root needed), styled in Alpine Slate via `~/.local/bin/alpine-lock`, and wired to both Rofi's Lock button and `xflock4`.
- **Terminal (`xfce4-terminal`)**: Slightly translucent dark slate (`#23272f`, 80% opacity), custom muted ANSI palette, clean edge padding, and `JetBrainsMono Nerd Font`.
- **Panels**: Frosted translucent grey top bar and rounded floating bottom dock (background-only translucency; icons and text stay 100% opaque).
- **Cursor**: Consistent native `36px` `Adwaita` cursor across X11, GTK, and Nix apps (`~/.icons/Adwaita` & `~/.local/share/icons/Adwaita` symlinks).
- **Font**: `JetBrainsMono Nerd Font` + `fontconfig` monospace fallback.
- **Fastfetch** *(optional)*: Clean 3-line-per-section boxed layout.
- **Wallpaper**: Bundled alpine mountains wallpaper (`wallpaper/alpine-mountains.jpg`).

## Prerequisites (LFS)

Everything installs inside `$HOME` (`~/.config` and `~/.local`) — **no `sudo` or system file changes**.

### Base LFS / BLFS
- **XFCE 4**: `xfconf-query`, `xfwm4`, `xfce4-panel`, `thunar`, `xfce4-session`, `xfce4-settings`
- **Adwaita cursor theme** (`/usr/share/icons/Adwaita`)
- **`librsvg`** (`rsvg-convert`) — needed if your LFS `gdk-pixbuf` lacks an SVG loader
- **`linux-pam`**, X11 development libraries (`libX11`, `libXext`, `libXrandr`, `libXScrnSaver`, `libXft`, `libXcomposite`, `libXfixes`, `libXmu`), `gcc`, `make`, `pkg-config` — used by `install.sh` to build `xsecurelock` locally into `~/.local`
- **`sudo`** (or **`polkit`**) — for Suspend / Reboot / Shut Down actions in the Rofi Power menu
- **Standard utilities**: `curl`, `tar`, `xz`, `python3`, `git`

### Extra Packages (easiest via Nix on LFS)

```bash
nix profile add nixpkgs#rofi nixpkgs#fastfetch nixpkgs#xfce4-terminal nixpkgs#xfce4-screenshooter
```

- **`rofi`** — required for the `Super` 2-pane launcher
- **`fastfetch`** — for the terminal system info display *(skip if already built on LFS)*
- **`xfce4-terminal`** — optional via Nix (provides a GnuTLS-enabled VTE without the unencrypted-scrollback warning)
- **`xfce4-screenshooter`** — optional (used by the Rofi Quick tab's Screenshot button)

> **Tip for LFS + Nix users:**
> - Add `export XCURSOR_PATH="$HOME/.local/share/icons:$HOME/.icons:/usr/share/icons:/usr/share/pixmaps"` to `~/.xinitrc` and `~/.profile` so Nix apps always share your host cursor theme.
> - Do **not** install `xsecurelock` or `i3lock` from Nix on non-NixOS LFS — Nix's `libpam`/`unix_chkpwd` is not setuid and won't verify your host password. Let `./install.sh` build `xsecurelock` against your host PAM instead.

## Installation

```bash
git clone https://github.com/IttsMichael/xfce-alpine-slate.git
cd xfce-alpine-slate
./install.sh
```

`install.sh` automatically backs up your current configs to `~/.config/xfce-alpine-slate-backup/` before changing anything.

### Optional flags

```bash
./install.sh --skip-downloads   # Skip downloading Papirus-Dark, adw-gtk3, Nerd Font, and building xsecurelock
./install.sh --skip-fastfetch   # Keep your existing fastfetch config
./install.sh --skip-wallpaper   # Keep your existing wallpaper
```

### Resizing Window Buttons & Rofi

```bash
./resize-buttons.py 75          # 75% window buttons (34×33px)
./resize-buttons.py 100         # Restore default 100% window buttons (46×44px)

./resize-rofi.py 80             # 80% Rofi launcher (950px, 12pt font)
./resize-rofi.py 100            # Restore default 100% Rofi launcher (1188px, 15pt font)
```

## Power Menu on LFS

- **Lock**: Built automatically by `./install.sh` (`xsecurelock` v1.9.0 linked against host PAM, zero root needed) and hooked into both Rofi and `xflock4`. Unlock with your normal Linux login password.
- **Log Out**: Works natively via `xfce4-session-logout` (with D-Bus / `loginctl` fallbacks).
- **Suspend / Reboot / Shut Down**: Instant when `polkit` is installed; on LFS without `polkit`, prompts cleanly for your `sudo` password right inside Rofi.
  - *Optional passwordless power actions*: run `sudo visudo` and add (replacing `<username>` with your username):
    ```sudoers
    <username> ALL=(root) NOPASSWD: /usr/bin/systemctl poweroff, /usr/bin/systemctl reboot, /usr/bin/systemctl suspend
    ```

## Uninstallation

To cleanly remove the theme and restore your backed-up configs:

```bash
./uninstall.sh
```

To also delete the downloaded `Papirus-Dark` icons, `adw-gtk3` theme, `JetBrainsMono Nerd Font`, and `xsecurelock`:

```bash
./uninstall.sh --purge-downloads
```

## Upstream Credits

- Icons: [PapirusDevelopmentTeam/papirus-icon-theme](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme)
- Base GTK theme: [lassekongo83/adw-gtk3](https://github.com/lassekongo83/adw-gtk3)
- Font: [ryanoasis/nerd-fonts](https://github.com/ryanoasis/nerd-fonts) (JetBrainsMono)
- Screen locker: [google/xsecurelock](https://github.com/google/xsecurelock)
