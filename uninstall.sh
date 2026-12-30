#!/usr/bin/env bash
set -euo pipefail

BACKUP_BASE="$HOME/.config/xfce-alpine-slate-backup"
LATEST_LINK="${BACKUP_BASE}/latest"
PURGE_DOWNLOADS=0

for arg in "$@"; do
    case "$arg" in
        --purge-downloads) PURGE_DOWNLOADS=1 ;;
        -h|--help)
            cat <<'HELP'
Usage: ./uninstall.sh [options]

Removes Alpine Slate configs and restores your most recent backup from
~/.config/xfce-alpine-slate-backup/latest (if available).

Options:
  --purge-downloads  Also delete downloaded Papirus-Dark, adw-gtk3, and JetBrainsMono Nerd Font
  -h, --help         Show this help message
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

log "Removing installed Alpine Slate assets..."
rm -rf "$HOME/.local/share/themes/ModernDark-Large"
rm -rf "$HOME/.config/rofi"
rm -f  "$HOME/.local/bin/alpine-lock"
rm -f  "$HOME/.local/share/wallpapers/alpine-mountains.jpg"
rm -f  "$HOME/.config/gtk-3.0/gtk.css" "$HOME/.config/gtk-4.0/gtk.css"
rm -f  "$HOME/.config/fontconfig/fonts.conf"

# Remove Adwaita cursor symlinks and Rofi theme symlink only if they are symlinks
[ -L "$HOME/.local/share/icons/Adwaita" ] && rm -f "$HOME/.local/share/icons/Adwaita"
[ -L "$HOME/.icons/Adwaita" ] && rm -f "$HOME/.icons/Adwaita"
[ -L "$HOME/.local/share/rofi/themes/alpine-slate.rasi" ] && rm -f "$HOME/.local/share/rofi/themes/alpine-slate.rasi"

if [ "$PURGE_DOWNLOADS" -eq 1 ]; then
    log "Purging downloaded icons, GTK theme, Nerd Font, and xsecurelock..."
    rm -rf "$HOME/.local/share/icons/Papirus" "$HOME/.local/share/icons/Papirus-Dark"
    rm -rf "$HOME/.local/share/themes/adw-gtk3" "$HOME/.local/share/themes/adw-gtk3-dark"
    rm -rf "$HOME/.local/share/fonts/JetBrainsMonoNerdFont"
    rm -f  "$HOME/.local/bin/xsecurelock"
    rm -rf "$HOME/.local/libexec/xsecurelock" "$HOME/.local/share/doc/xsecurelock"
    command -v fc-cache >/dev/null 2>&1 && fc-cache -f "$HOME/.local/share/fonts" 2>/dev/null || true
fi

if [ -d "$LATEST_LINK" ]; then
    log "Restoring backup from $(readlink -f "$LATEST_LINK")..."
    for rel in \
        ".config/gtk-3.0" \
        ".config/gtk-4.0" \
        ".config/fontconfig/fonts.conf" \
        ".config/rofi" \
        ".config/fastfetch" \
        ".Xresources" \
        ".icons/default"
    do
        if [ -e "$LATEST_LINK/$rel" ] || [ -L "$LATEST_LINK/$rel" ]; then
            mkdir -p "$HOME/$(dirname "$rel")"
            rm -rf "$HOME/$rel"
            cp -a "$LATEST_LINK/$rel" "$HOME/$rel"
        fi
    done

    # Restore key XFCE properties from saved xfconf dumps or reset to defaults
    if command -v xfconf-query >/dev/null 2>&1; then
        restore_prop() {
            local ch="$1" prop="$2" type="$3" fallback="$4"
            local dump="$LATEST_LINK/xfconf-${ch}.txt"
            local val=""
            if [ -f "$dump" ]; then
                val="$(awk -v p="$prop" '$1 == p { $1=""; sub(/^ +/, ""); print; exit }' "$dump")"
            fi
            if [ -n "$val" ]; then
                xfconf-query -c "$ch" -p "$prop" -n -t "$type" -s "$val" 2>/dev/null || true
            elif [ -n "$fallback" ]; then
                xfconf-query -c "$ch" -p "$prop" -n -t "$type" -s "$fallback" 2>/dev/null || true
            fi
        }

        restore_prop xsettings /Net/ThemeName string "Adwaita"
        restore_prop xsettings /Net/IconThemeName string "Adwaita"
        restore_prop xsettings /Gtk/CursorThemeName string "Adwaita"
        restore_prop xsettings /Gtk/CursorThemeSize int "24"
        restore_prop xsettings /Gtk/MonospaceFontName string "Monospace 10"

        restore_prop xfwm4 /general/theme string "Default"
        restore_prop xfwm4 /general/title_font string "Sans 11"

        restore_prop xfce4-panel /panels/panel-1/size int ""
        restore_prop xfce4-panel /panels/panel-1/border-width int ""
        restore_prop xfce4-panel /panels/panel-1/icon-size int ""
        restore_prop xfce4-panel /panels/panel-1/background-style int ""
        restore_prop xfce4-panel /panels/panel-2/size int ""
        restore_prop xfce4-panel /panels/panel-2/border-width int ""
        restore_prop xfce4-panel /panels/panel-2/icon-size int ""
        restore_prop xfce4-panel /panels/panel-2/background-style int ""

        xfconf-query -c xfce4-keyboard-shortcuts -p /commands/custom/Super_L -r 2>/dev/null || true
        restore_prop xfce4-keyboard-shortcuts /commands/custom/Super_L string ""

        xfconf-query -c xfce4-session -p /general/LockCommand -r 2>/dev/null || true
        restore_prop xfce4-session /general/LockCommand string ""

        xfconf-query -c xfce4-terminal -p /background-mode -r 2>/dev/null || true
        xfconf-query -c xfce4-terminal -p /background-darkness -r 2>/dev/null || true
        xfconf-query -c xfce4-terminal -p /color-background -r 2>/dev/null || true
        xfconf-query -c xfce4-terminal -p /color-foreground -r 2>/dev/null || true
        xfconf-query -c xfce4-terminal -p /color-cursor -r 2>/dev/null || true
        xfconf-query -c xfce4-terminal -p /color-palette -r 2>/dev/null || true
        xfconf-query -c xfce4-terminal -p /color-use-theme -r 2>/dev/null || true
        xfconf-query -c xfce4-terminal -p /font-use-system -r 2>/dev/null || true
        xfconf-query -c xfce4-terminal -p /font-name -r 2>/dev/null || true

        xfce4-panel -r 2>/dev/null || true
    fi

    command -v xrdb >/dev/null 2>&1 && [ -f "$HOME/.Xresources" ] && xrdb -merge "$HOME/.Xresources" 2>/dev/null || true
    log "Restored previous configuration!"
else
    log "No backup found — resetting XFCE theme/WM/shortcuts to defaults..."
    if command -v xfconf-query >/dev/null 2>&1; then
        xfconf-query -c xsettings -p /Net/ThemeName -s "Adwaita" 2>/dev/null || true
        xfconf-query -c xsettings -p /Net/IconThemeName -s "Adwaita" 2>/dev/null || true
        xfconf-query -c xfwm4 -p /general/theme -s "Default" 2>/dev/null || true
        xfconf-query -c xfce4-keyboard-shortcuts -p /commands/custom/Super_L -r 2>/dev/null || true
        xfconf-query -c xfce4-session -p /general/LockCommand -r 2>/dev/null || true
        xfce4-panel -r 2>/dev/null || true
    fi
fi

echo "Uninstall complete. Reopen open apps or log out/back in to fully apply."
