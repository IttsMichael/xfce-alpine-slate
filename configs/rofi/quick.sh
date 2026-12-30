#!/usr/bin/env bash
if [ -z "$1" ]; then
    echo -en "Terminal\0icon\x1forg.xfce.terminalemulator\n"
    echo -en "Files (Thunar)\0icon\x1forg.xfce.filemanager\n"
    echo -en "Firefox\0icon\x1ffirefox\n"
    echo -en "Spotify\0icon\x1fspotify\n"
    echo -en "Settings\0icon\x1fpreferences-system\n"
    echo -en "Screenshot\0icon\x1fxfce4-screenshooter\n"
    echo -en "Home Folder\0icon\x1fuser-home\n"
    echo -en "Downloads\0icon\x1ffolder-download\n"
    exit 0
fi

find_bin() {
    for candidate in "$@"; do
        if command -v "$candidate" >/dev/null 2>&1; then
            command -v "$candidate"
            return 0
        elif [ -x "$candidate" ]; then
            echo "$candidate"
            return 0
        fi
    done
    return 1
}

case "$1" in
    "Terminal")
        BIN="$(find_bin "$HOME/.nix-profile/bin/xfce4-terminal" xfce4-terminal)" && nohup "$BIN" --disable-server >/dev/null 2>&1 &
        ;;
    "Files (Thunar)")
        nohup thunar >/dev/null 2>&1 &
        ;;
    "Firefox")
        BIN="$(find_bin firefox /opt/firefox/firefox)" && nohup "$BIN" >/dev/null 2>&1 &
        ;;
    "Spotify")
        BIN="$(find_bin spotify "$HOME/.nix-profile/bin/spotify")" && nohup "$BIN" >/dev/null 2>&1 &
        ;;
    "Settings")
        nohup xfce4-settings-manager >/dev/null 2>&1 &
        ;;
    "Screenshot")
        BIN="$(find_bin xfce4-screenshooter "$HOME/.nix-profile/bin/xfce4-screenshooter")" && nohup "$BIN" >/dev/null 2>&1 &
        ;;
    "Home Folder")
        nohup thunar "$HOME" >/dev/null 2>&1 &
        ;;
    "Downloads")
        nohup thunar "$HOME/Downloads" >/dev/null 2>&1 &
        ;;
esac
