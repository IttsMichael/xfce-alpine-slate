#!/usr/bin/env bash
if [ -z "${1:-}" ]; then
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

launch_host() {
    (
        unset GDK_PIXBUF_MODULE_FILE GIO_EXTRA_MODULES
        nohup "$@" </dev/null >/dev/null 2>&1 &
    ) </dev/null >/dev/null 2>&1 &
}

launch_nix() {
    nohup "$@" </dev/null >/dev/null 2>&1 &
}

case "$1" in
    "Terminal")
        BIN="$(find_bin "$HOME/.nix-profile/bin/xfce4-terminal" xfce4-terminal)" && launch_nix "$BIN" --disable-server
        ;;
    "Files (Thunar)")
        launch_host thunar
        ;;
    "Firefox")
        BIN="$(find_bin firefox /opt/firefox/firefox)" && launch_host "$BIN"
        ;;
    "Spotify")
        BIN="$(find_bin spotify "$HOME/.nix-profile/bin/spotify")" && launch_nix "$BIN"
        ;;
    "Settings")
        launch_host xfce4-settings-manager
        ;;
    "Screenshot")
        BIN="$(find_bin xfce4-screenshooter "$HOME/.nix-profile/bin/xfce4-screenshooter")" && launch_nix "$BIN"
        ;;
    "Home Folder")
        launch_host thunar "$HOME"
        ;;
    "Downloads")
        launch_host thunar "$HOME/Downloads"
        ;;
esac
exit 0
