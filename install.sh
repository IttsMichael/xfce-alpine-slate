#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_BASE="$HOME/.config/xfce-alpine-slate-backup"
BACKUP_DIR="${BACKUP_BASE}/backup-$(date +%Y%m%d-%H%M%S)"
LATEST_LINK="${BACKUP_BASE}/latest"

SKIP_DOWNLOADS=0
SKIP_FASTFETCH=0
SKIP_WALLPAPER=0

for arg in "$@"; do
    case "$arg" in
        --skip-downloads) SKIP_DOWNLOADS=1 ;;
        --skip-fastfetch) SKIP_FASTFETCH=1 ;;
        --skip-wallpaper) SKIP_WALLPAPER=1 ;;
        -h|--help)
            cat <<'HELP'
Usage: ./install.sh [options]

Options:
  --skip-downloads  Skip downloading Papirus-Dark, adw-gtk3, and JetBrainsMono Nerd Font
  --skip-fastfetch  Do not install the fastfetch config
  --skip-wallpaper  Do not copy or apply the bundled alpine mountain wallpaper
  -h, --help        Show this help message
HELP
            exit 0
            ;;
        *)
            echo "Unknown option: $arg" >&2
            exit 1
            ;;
    esac
done

log() { printf '\n\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }

# ------------------------------------------------------------------------------
# 1. Back up existing user configs (never touches system files)
# ------------------------------------------------------------------------------
log "Backing up existing user configuration to $BACKUP_DIR"
mkdir -p "$BACKUP_DIR"

for path in \
    "$HOME/.config/gtk-3.0" \
    "$HOME/.config/gtk-4.0" \
    "$HOME/.config/fontconfig/fonts.conf" \
    "$HOME/.config/rofi" \
    "$HOME/.config/fastfetch" \
    "$HOME/.config/xfce4/xfconf/xfce-perchannel-xml" \
    "$HOME/.Xresources" \
    "$HOME/.icons/default"
do
    if [ -e "$path" ] || [ -L "$path" ]; then
        rel="${path#$HOME/}"
        mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
        cp -a "$path" "$BACKUP_DIR/$rel"
    fi
done

if command -v xfconf-query >/dev/null 2>&1; then
    for ch in xsettings xfwm4 xfce4-panel xfce4-terminal xfce4-keyboard-shortcuts xfce4-desktop xfce4-session; do
        xfconf-query -c "$ch" -l -v > "$BACKUP_DIR/xfconf-${ch}.txt" 2>/dev/null || true
    done
fi

ln -sfn "$BACKUP_DIR" "$LATEST_LINK"
echo "Backup saved. Restore anytime with ./uninstall.sh"

# ------------------------------------------------------------------------------
# 2. Download upstream assets (Papirus-Dark, adw-gtk3, JetBrainsMono Nerd Font)
# ------------------------------------------------------------------------------
if [ "$SKIP_DOWNLOADS" -eq 0 ]; then
    for tool in curl tar xz; do
        command -v "$tool" >/dev/null 2>&1 || { echo "Missing required tool: $tool" >&2; exit 1; }
    done

    # Papirus-Dark icon theme
    if [ ! -d "$HOME/.local/share/icons/Papirus-Dark" ]; then
        log "Downloading Papirus-Dark icon theme..."
        mkdir -p "$HOME/.local/share/icons"
        curl -fsSL "https://github.com/PapirusDevelopmentTeam/papirus-icon-theme/archive/refs/heads/master.tar.gz" -o /tmp/papirus-alpine.tar.gz
        tar -xzf /tmp/papirus-alpine.tar.gz -C "$HOME/.local/share/icons" --strip-components=1 \
            "papirus-icon-theme-master/Papirus" "papirus-icon-theme-master/Papirus-Dark"
        rm -f /tmp/papirus-alpine.tar.gz
    else
        log "Papirus-Dark already installed — skipping download."
    fi

    # If LFS gdk-pixbuf has no SVG loader, convert key Papirus-Dark SVGs to PNGs
    if ! gdk-pixbuf-query-loaders 2>/dev/null | grep -qi svg; then
        if command -v rsvg-convert >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1; then
            log "No gdk-pixbuf SVG loader detected — rendering Papirus-Dark XFCE icons to PNG..."
            python3 - <<'PYEOF'
import os, subprocess
from concurrent.futures import ThreadPoolExecutor

dark = os.path.expanduser("~/.local/share/icons/Papirus-Dark")
prefixes = (
    "org.xfce", "xfce", "thunar", "utilities-", "terminal", "system-",
    "preferences-", "applications-", "folder", "user-", "edit-", "go-",
    "view-", "window-", "pan-", "document-", "dialog-", "media-", "audio-",
    "network-", "battery-", "showdesktop", "firefox", "spotify", "drive-",
    "inode-", "text-x-", "image-", "video-", "help-", "accessories-",
    "settings", "open-menu", "start-here", "emblem-", "list-", "tab-",
    "process-", "security-", "computer", "trash", "desktop", "home",
)
jobs = []
for sz_str in ["16x16", "22x22", "24x24", "32x32", "48x48", "64x64"]:
    sz = int(sz_str.split("x")[0])
    sz_dir = os.path.join(dark, sz_str)
    if not os.path.isdir(sz_dir):
        continue
    for cat in os.listdir(sz_dir):
        cat_dir = os.path.join(sz_dir, cat)
        if not os.path.isdir(cat_dir) or os.path.islink(cat_dir):
            continue
        for fname in os.listdir(cat_dir):
            if not fname.endswith(".svg"):
                continue
            stem = fname[:-4]
            if not stem.startswith(prefixes):
                continue
            real_svg = os.path.realpath(os.path.join(cat_dir, fname))
            png_path = os.path.join(cat_dir, stem + ".png")
            if os.path.isfile(real_svg) and not os.path.exists(png_path):
                jobs.append((real_svg, png_path, sz))

def render(job):
    src, dst, sz = job
    subprocess.run(["rsvg-convert", "-w", str(sz), "-h", str(sz), src, "-o", dst],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

if jobs:
    print(f"Rendering {len(jobs)} PNG icons...")
    with ThreadPoolExecutor(max_workers=os.cpu_count() or 4) as ex:
        list(ex.map(render, jobs))
PYEOF
        else
            warn "No gdk-pixbuf SVG loader and no rsvg-convert found; SVG icons may not display in XFCE panel."
        fi
    fi
    command -v gtk-update-icon-cache >/dev/null 2>&1 && \
        gtk-update-icon-cache -f -t "$HOME/.local/share/icons/Papirus-Dark" 2>/dev/null || true

    # adw-gtk3-dark GTK theme
    if [ ! -d "$HOME/.local/share/themes/adw-gtk3-dark" ]; then
        log "Downloading adw-gtk3-dark theme (v6.5)..."
        mkdir -p "$HOME/.local/share/themes"
        curl -fsSL "https://github.com/lassekongo83/adw-gtk3/releases/download/v6.5/adw-gtk3v6.5.tar.xz" -o /tmp/adw-gtk3-alpine.tar.xz
        tar -xJf /tmp/adw-gtk3-alpine.tar.xz -C "$HOME/.local/share/themes"
        rm -f /tmp/adw-gtk3-alpine.tar.xz
    else
        log "adw-gtk3-dark already installed — skipping download."
    fi

    # JetBrainsMono Nerd Font
    if [ ! -d "$HOME/.local/share/fonts/JetBrainsMonoNerdFont" ]; then
        log "Downloading JetBrainsMono Nerd Font..."
        mkdir -p "$HOME/.local/share/fonts/JetBrainsMonoNerdFont"
        curl -fsSL "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz" -o /tmp/jbm-nf.tar.xz
        tar -xJf /tmp/jbm-nf.tar.xz -C "$HOME/.local/share/fonts/JetBrainsMonoNerdFont" \
            "JetBrainsMonoNerdFont-Regular.ttf" \
            "JetBrainsMonoNerdFont-Bold.ttf" \
            "JetBrainsMonoNerdFont-Italic.ttf" \
            "JetBrainsMonoNerdFont-BoldItalic.ttf" \
            "JetBrainsMonoNerdFontMono-Regular.ttf" \
            "JetBrainsMonoNerdFontMono-Bold.ttf"
        rm -f /tmp/jbm-nf.tar.xz
    else
        log "JetBrainsMono Nerd Font already installed — skipping download."
    fi

    # xsecurelock screen locker (built against host PAM, installed in ~/.local, no root)
    if ! command -v xsecurelock >/dev/null 2>&1 \
        && [ ! -x "$HOME/.local/bin/xsecurelock" ] \
        && ! command -v xfce4-screensaver-command >/dev/null 2>&1 \
        && ! command -v i3lock >/dev/null 2>&1 \
        && ! command -v xscreensaver-command >/dev/null 2>&1 \
        && ! command -v slock >/dev/null 2>&1
    then
        if command -v gcc >/dev/null 2>&1 \
            && command -v make >/dev/null 2>&1 \
            && command -v pkg-config >/dev/null 2>&1 \
            && [ -f /usr/include/security/pam_appl.h ]
        then
            log "Building xsecurelock v1.9.0 into ~/.local (host PAM, no root)..."
            PAM_SVC="login"
            [ -f /etc/pam.d/system-auth ] && PAM_SVC="system-auth"
            if (
                curl -fsSL "https://github.com/google/xsecurelock/releases/download/v1.9.0/xsecurelock-1.9.0.tar.gz" -o /tmp/xsecurelock-1.9.0.tar.gz &&
                rm -rf /tmp/xsecurelock-1.9.0 &&
                tar -xzf /tmp/xsecurelock-1.9.0.tar.gz -C /tmp &&
                cd /tmp/xsecurelock-1.9.0 &&
                ./configure --prefix="$HOME/.local" \
                            --with-pam-service-name="$PAM_SVC" \
                            --without-pandoc \
                            --without-mplayer \
                            --without-mpv \
                            --without-xscreensaver &&
                make -j"$(nproc 2>/dev/null || echo 1)" &&
                make install
            ); then
                log "xsecurelock installed to ~/.local/bin/xsecurelock (PAM service: $PAM_SVC)"
            else
                warn "Could not build xsecurelock (missing X11/PAM dev libraries). Install xsecurelock, xfce4-screensaver, or i3lock manually for the Lock button."
            fi
            rm -rf /tmp/xsecurelock-1.9.0 /tmp/xsecurelock-1.9.0.tar.gz
        else
            warn "No screen locker found and gcc/make/pkg-config/linux-pam headers unavailable — install xsecurelock, xfce4-screensaver, or i3lock for the Lock button."
        fi
    else
        log "Screen locker already installed — skipping xsecurelock build."
    fi
fi

# ------------------------------------------------------------------------------
# 3. Install custom xfwm4 theme, GTK CSS, fonts, cursors, Rofi, Fastfetch
# ------------------------------------------------------------------------------
log "Installing ModernDark-Large xfwm4 window manager theme..."
mkdir -p "$HOME/.local/share/themes/ModernDark-Large"
cp -a "$REPO_DIR/themes/ModernDark-Large/xfwm4" "$HOME/.local/share/themes/ModernDark-Large/"

log "Installing GTK3 / GTK4 Alpine Slate CSS and settings..."
mkdir -p "$HOME/.config/gtk-3.0" "$HOME/.config/gtk-4.0"
cp "$REPO_DIR/configs/gtk-3.0/gtk.css" "$HOME/.config/gtk-3.0/gtk.css"
cp "$REPO_DIR/configs/gtk-3.0/settings.ini" "$HOME/.config/gtk-3.0/settings.ini"
cp "$REPO_DIR/configs/gtk-4.0/gtk.css" "$HOME/.config/gtk-4.0/gtk.css"
cp "$REPO_DIR/configs/gtk-4.0/settings.ini" "$HOME/.config/gtk-4.0/settings.ini"

log "Installing fontconfig Nerd Font fallback..."
mkdir -p "$HOME/.config/fontconfig"
cp "$REPO_DIR/configs/fontconfig/fonts.conf" "$HOME/.config/fontconfig/fonts.conf"
command -v fc-cache >/dev/null 2>&1 && fc-cache -f "$HOME/.local/share/fonts" 2>/dev/null || true

log "Configuring Adwaita 36px cursor (including Nix libXcursor symlinks)..."
cp "$REPO_DIR/configs/x11/Xresources" "$HOME/.Xresources"
command -v xrdb >/dev/null 2>&1 && xrdb -merge "$HOME/.Xresources" 2>/dev/null || true
mkdir -p "$HOME/.icons/default" "$HOME/.local/share/icons"
cp "$REPO_DIR/configs/x11/default-cursor-index.theme" "$HOME/.icons/default/index.theme"
if [ -d "/usr/share/icons/Adwaita" ]; then
    ln -sfn /usr/share/icons/Adwaita "$HOME/.local/share/icons/Adwaita"
    ln -sfn /usr/share/icons/Adwaita "$HOME/.icons/Adwaita"
fi

log "Installing Alpine Slate Rofi launcher..."
mkdir -p "$HOME/.config/rofi"
sed "s|__HOME__|$HOME|g" "$REPO_DIR/configs/rofi/config.rasi" > "$HOME/.config/rofi/config.rasi"
cp "$REPO_DIR/configs/rofi/alpine-slate.rasi" "$HOME/.config/rofi/alpine-slate.rasi"
cp "$REPO_DIR/configs/rofi/launch.sh" "$HOME/.config/rofi/launch.sh"
cp "$REPO_DIR/configs/rofi/quick.sh" "$HOME/.config/rofi/quick.sh"
cp "$REPO_DIR/configs/rofi/power.sh" "$HOME/.config/rofi/power.sh"
cp "$REPO_DIR/configs/rofi/animate.py" "$HOME/.config/rofi/animate.py"
chmod +x "$HOME/.config/rofi/launch.sh" "$HOME/.config/rofi/quick.sh" "$HOME/.config/rofi/power.sh" "$HOME/.config/rofi/animate.py"
mkdir -p "$HOME/.local/share/rofi/themes"
ln -sfn "$HOME/.config/rofi/alpine-slate.rasi" "$HOME/.local/share/rofi/themes/alpine-slate.rasi"

log "Installing Alpine Slate screen locker wrapper..."
mkdir -p "$HOME/.local/bin"
cp "$REPO_DIR/configs/rofi/alpine-lock.sh" "$HOME/.local/bin/alpine-lock"
chmod +x "$HOME/.local/bin/alpine-lock"

if [ "$SKIP_FASTFETCH" -eq 0 ]; then
    log "Installing Fastfetch config..."
    mkdir -p "$HOME/.config/fastfetch"
    cp "$REPO_DIR/configs/fastfetch/config.jsonc" "$HOME/.config/fastfetch/config.jsonc"
fi

if [ "$SKIP_WALLPAPER" -eq 0 ] && [ -f "$REPO_DIR/wallpaper/alpine-mountains.jpg" ]; then
    log "Installing alpine mountain wallpaper..."
    mkdir -p "$HOME/.local/share/wallpapers"
    cp "$REPO_DIR/wallpaper/alpine-mountains.jpg" "$HOME/.local/share/wallpapers/alpine-mountains.jpg"
fi

# ------------------------------------------------------------------------------
# 4. Apply XFCE settings via xfconf-query
# ------------------------------------------------------------------------------
if command -v xfconf-query >/dev/null 2>&1; then
    log "Applying XFCE theme, window manager, panel, terminal, and Super keybind..."

    # xsettings
    xfconf-query -c xsettings -p /Net/ThemeName -n -t string -s "adw-gtk3-dark"
    xfconf-query -c xsettings -p /Net/IconThemeName -n -t string -s "Papirus-Dark"
    xfconf-query -c xsettings -p /Gtk/CursorThemeName -n -t string -s "Adwaita"
    xfconf-query -c xsettings -p /Gtk/CursorThemeSize -n -t int -s 36
    xfconf-query -c xsettings -p /Gtk/MonospaceFontName -n -t string -s "JetBrainsMono Nerd Font 10"

    # xfwm4
    xfconf-query -c xfwm4 -p /general/use_compositing -n -t bool -s true
    xfconf-query -c xfwm4 -p /general/theme -n -t string -s "ModernDark-Large"
    xfconf-query -c xfwm4 -p /general/title_font -n -t string -s "Sans Bold 11"
    xfconf-query -c xfwm4 -p /general/button_spacing -n -t int -s 2
    xfconf-query -c xfwm4 -p /general/button_offset -n -t int -s 4
    xfconf-query -c xfwm4 -p /general/show_app_icon -n -t bool -s false

    # xfce4-panel (only style panels that actually exist on the user's system)
    xfconf-query -c xfce4-panel -p /panels/dark-mode -n -t bool -s true
    PANELS="$(xfconf-query -c xfce4-panel -p /panels 2>/dev/null || true)"
    if echo "$PANELS" | grep -qw "1"; then
        xfconf-query -c xfce4-panel -p /panels/panel-1/size -n -t int -s 38 2>/dev/null || true
        xfconf-query -c xfce4-panel -p /panels/panel-1/border-width -n -t int -s 6 2>/dev/null || true
        xfconf-query -c xfce4-panel -p /panels/panel-1/icon-size -n -t int -s 18 2>/dev/null || true
        xfconf-query -c xfce4-panel -p /panels/panel-1/background-style -n -t int -s 1 2>/dev/null || true
        xfconf-query -c xfce4-panel -p /panels/panel-1/background-rgba -n -t double -t double -t double -t double -s 0.29 -s 0.31 -s 0.36 -s 0.58 2>/dev/null || true
        xfconf-query -c xfce4-panel -p /panels/panel-1/enter-opacity -n -t int -s 100 2>/dev/null || true
        xfconf-query -c xfce4-panel -p /panels/panel-1/leave-opacity -n -t int -s 100 2>/dev/null || true
    fi
    if echo "$PANELS" | grep -qw "2"; then
        xfconf-query -c xfce4-panel -p /panels/panel-2/size -n -t int -s 58 2>/dev/null || true
        xfconf-query -c xfce4-panel -p /panels/panel-2/border-width -n -t int -s 2 2>/dev/null || true
        xfconf-query -c xfce4-panel -p /panels/panel-2/icon-size -n -t int -s 52 2>/dev/null || true
        xfconf-query -c xfce4-panel -p /panels/panel-2/background-style -n -t int -s 0 2>/dev/null || true
        xfconf-query -c xfce4-panel -p /panels/panel-2/enter-opacity -n -t int -s 100 2>/dev/null || true
        xfconf-query -c xfce4-panel -p /panels/panel-2/leave-opacity -n -t int -s 100 2>/dev/null || true
    fi

    # xfce4-terminal (slightly transparent dark slate, darker than wallpaper)
    xfconf-query -c xfce4-terminal -p /background-mode -n -t string -s "TERMINAL_BACKGROUND_TRANSPARENT"
    xfconf-query -c xfce4-terminal -p /background-darkness -n -t double -s 0.80
    xfconf-query -c xfce4-terminal -p /color-background -n -t string -s "#23272f"
    xfconf-query -c xfce4-terminal -p /color-foreground -n -t string -s "#e8ecf2"
    xfconf-query -c xfce4-terminal -p /color-cursor -n -t string -s "#8ea3be"
    xfconf-query -c xfce4-terminal -p /color-cursor-use-default -n -t bool -s false
    xfconf-query -c xfce4-terminal -p /color-palette -n -t string -s "#2b303a;#cc6670;#8eb589;#d8ba82;#7b93b0;#a88cb8;#7faeb5;#d5dae3;#5c6473;#e07b85;#a3c99e;#e8cc96;#94acc9;#bca2cc;#95c4cb;#f2f5f9"
    xfconf-query -c xfce4-terminal -p /color-use-theme -n -t bool -s false
    xfconf-query -c xfce4-terminal -p /font-use-system -n -t bool -s false
    xfconf-query -c xfce4-terminal -p /font-name -n -t string -s "JetBrainsMono Nerd Font 10"

    # Bind Super_L to toggle Rofi
    xfconf-query -c xfce4-keyboard-shortcuts -p /commands/custom/Super_L -n -t string -s "$HOME/.config/rofi/launch.sh"
    xfconf-query -c xfce4-keyboard-shortcuts -p /commands/custom/Super_L/startup-notify -n -t bool -s false

    # Wire xflock4 to Alpine Slate xsecurelock wrapper if xsecurelock is installed
    if command -v xsecurelock >/dev/null 2>&1 || [ -x "$HOME/.local/bin/xsecurelock" ]; then
        xfconf-query -c xfce4-session -p /general/LockCommand -n -t string -s "$HOME/.local/bin/alpine-lock"
    fi

    # Apply wallpaper to all active XFCE desktop properties
    if [ "$SKIP_WALLPAPER" -eq 0 ] && [ -f "$HOME/.local/share/wallpapers/alpine-mountains.jpg" ]; then
        for prop in $(xfconf-query -c xfce4-desktop -l 2>/dev/null | grep -E 'last-image$|image-path$'); do
            xfconf-query -c xfce4-desktop -p "$prop" -s "$HOME/.local/share/wallpapers/alpine-mountains.jpg" 2>/dev/null || true
        done
    fi

    # Reload panel
    xfce4-panel -r 2>/dev/null || true
else
    warn "xfconf-query not found — config files were copied, apply XFCE settings manually when inside an XFCE session."
fi

log "Done! Alpine Slate theme installed."
echo "Tips:"
echo "  • Press Super to open/close the Rofi launcher (make sure 'rofi' is installed)."
echo "  • Reopen open apps/terminals to pick up the new font, cursor, and CSS."
echo "  • To revert everything cleanly, run: ./uninstall.sh"
