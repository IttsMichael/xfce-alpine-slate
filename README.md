# XFCE Alpine Slate (Linux From Scratch)

A clean, cohesive cool-slate dark desktop theme for **XFCE 4.20 on Linux From Scratch (LFS)** — tuned to a misty alpine mountain palette, with zero root access required.

## What's Included

- **Window Manager (`ModernDark-Large`)**: Custom `xfwm4` theme with large `46×44px` rounded dark buttons, subtle slate borders, and pre-rendered PNG assets (works even if LFS `gdk-pixbuf` has no SVG loader).
- **GTK3 / GTK4 Theme**: `adw-gtk3-dark` lifted from ultra-dark to a balanced cool alpine slate via custom `gtk.css`, with proper selection/menu highlights, frosted translucent panels, and terminal padding.
- **Icons (`Papirus-Dark`)**: Automatically downloaded from upstream, with automatic SVG→PNG conversion via `rsvg-convert` if your LFS `gdk-pixbuf` doesn't include an SVG loader.
- **Rofi Launcher (`alpine-slate`)**: KDE/Windows-style bottom-docked 2-pane launcher toggled with **`Super`**:
  - Fuzzy-sorted app grid (`Apps`), `Quick` launcher (Terminal, Thunar, Firefox, Spotify, Settings, Screenshot, Home, Downloads), `Windows` switcher, and `Power` menu (Lock, Suspend, Log Out, Reboot, Shut Down)
  - Live right-hand **Clock** and **System Specs** (RAM, Disk, Load, Uptime, Battery) widgets
- **Terminal (`xfce4-terminal`)**: Slightly translucent dark slate (`#23272f`, 80% opacity), custom muted ANSI palette, clean edge padding, and `JetBrainsMono Nerd Font`.
- **Panels**: Frosted translucent grey top bar and rounded floating bottom dock (background-only translucency; icons and text stay 100% opaque).
- **Cursor**: Consistent native `36px` `Adwaita` cursor across X11, GTK, and Nix apps (`~/.icons/Adwaita` & `~/.local/share/icons/Adwaita` symlinks).
- **Font**: `JetBrainsMono Nerd Font` + `fontconfig` monospace fallback.
- **Fastfetch** *(optional)*: Clean 3-line-per-section boxed layout.
- **Wallpaper**: Bundled alpine mountains wallpaper (`wallpaper/alpine-mountains.jpg`).

## Prerequisites (LFS)

Everything installs inside `$HOME` (`~/.config` and `~/.local`) — **no `sudo` or system file changes**.

Recommended tools:
- `xfce4` (with `xfconf-query`, `xfwm4`, `xfce4-panel`, `xfce4-terminal`)
- `curl`, `tar`, `xz`, `python3`
- `rsvg-convert` *(from `librsvg`, only needed if your LFS `gdk-pixbuf` lacks an SVG loader)*
- `rofi` *(easiest on LFS via Nix: `nix profile add nixpkgs#rofi`)*

> **Tip for LFS + Nix users:**
> - If `xfce4-terminal` prints `GnuTLS not enabled; data will be written to disk unencrypted!`, you can install Nix's GnuTLS-enabled build with `nix profile add nixpkgs#xfce4-terminal`.
> - Add `export XCURSOR_PATH="$HOME/.local/share/icons:$HOME/.icons:/usr/share/icons:/usr/share/pixmaps"` to `~/.xinitrc` and `~/.profile` so Nix apps always share your host cursor theme.

## Installation

```bash
git clone https://github.com/IttsMichael/xfce-alpine-slate.git
cd xfce-alpine-slate
./install.sh
```

`install.sh` automatically backs up your current configs to `~/.config/xfce-alpine-slate-backup/` before changing anything.

### Optional flags

```bash
./install.sh --skip-downloads   # Skip downloading Papirus-Dark, adw-gtk3, and Nerd Font
./install.sh --skip-fastfetch   # Keep your existing fastfetch config
./install.sh --skip-wallpaper   # Keep your existing wallpaper
```

## Uninstallation

To cleanly remove the theme and restore your backed-up configs:

```bash
./uninstall.sh
```

To also delete the downloaded `Papirus-Dark` icons, `adw-gtk3` theme, and `JetBrainsMono Nerd Font`:

```bash
./uninstall.sh --purge-downloads
```

## Upstream Credits

- Icons: [PapirusDevelopmentTeam/papirus-icon-theme](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme)
- Base GTK theme: [lassekongo83/adw-gtk3](https://github.com/lassekongo83/adw-gtk3)
- Font: [ryanoasis/nerd-fonts](https://github.com/ryanoasis/nerd-fonts) (JetBrainsMono)
