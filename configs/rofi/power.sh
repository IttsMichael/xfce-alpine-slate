#!/usr/bin/env bash
set -u

if [ -z "${1:-}" ]; then
    echo -en "󰌾  Lock\0icon\x1fsystem-lock-screen\n"
    echo -en "󰤄  Suspend\0icon\x1fsystem-suspend\n"
    echo -en "󰍃  Log Out\0icon\x1fsystem-log-out\n"
    echo -en "󰜉  Reboot\0icon\x1fsystem-reboot\n"
    echo -en "󰐥  Shut Down\0icon\x1fsystem-shutdown\n"
    exit 0
fi

ACTION="$1"
ROFI_BIN="$(command -v rofi || echo "$HOME/.nix-profile/bin/rofi")"

show_msg() {
    "$ROFI_BIN" -e "$1" \
        -theme-str 'window { width: 520px; location: center; anchor: center; y-offset: 0px; }' \
        >/dev/null 2>&1 || true
}

run_privileged() {
    local label="$1"
    shift

    # 1. Try unprivileged (works immediately when polkit / logind permits)
    if [ "$1" = "systemctl" ]; then
        if systemctl --no-ask-password "${@:2}" >/dev/null 2>&1; then
            return 0
        fi
    else
        if "$@" >/dev/null 2>&1; then
            return 0
        fi
    fi

    # 2. Try passwordless sudo if configured
    if command -v sudo >/dev/null 2>&1 && sudo -n "$@" >/dev/null 2>&1; then
        return 0
    fi

    # 3. Prompt cleanly inside Rofi and elevate via sudo -S (uses shell builtin printf)
    if command -v sudo >/dev/null 2>&1; then
        local pass
        pass="$("$ROFI_BIN" -dmenu -password -i -p "󰌾  ${label} — sudo password" \
            -theme-str 'window { width: 480px; location: center; anchor: center; y-offset: 0px; } mainbox { children: [ inputbar ]; } inputbar { children: [ prompt, entry ]; } prompt { text-color: #8ea3be; vertical-align: 0.5; } entry { placeholder: "Enter password..."; }')"
        [ -z "$pass" ] && return 1
        if ! printf '%s\n' "$pass" | sudo -S -p "" "$@" >/dev/null 2>&1; then
            show_msg "Authentication failed or command error for: ${label}"
            return 1
        fi
        return 0
    fi

    show_msg "Permission denied for ${label} (install polkit or sudo)."
    return 1
}

do_lock() {
    if [ -x "$HOME/.local/bin/alpine-lock" ]; then
        "$HOME/.local/bin/alpine-lock" >/dev/null 2>&1 && return 0
    fi
    if command -v xflock4 >/dev/null 2>&1 && xflock4 >/dev/null 2>&1; then
        return 0
    fi
    if command -v xsecurelock >/dev/null 2>&1; then
        xsecurelock >/dev/null 2>&1 && return 0
    fi
    if command -v xfce4-screensaver-command >/dev/null 2>&1 && xfce4-screensaver-command -l >/dev/null 2>&1; then
        return 0
    fi
    if command -v i3lock >/dev/null 2>&1; then
        i3lock -c 23272f >/dev/null 2>&1 && return 0
    fi
    if command -v xscreensaver-command >/dev/null 2>&1 && xscreensaver-command -lock >/dev/null 2>&1; then
        return 0
    fi
    if command -v slock >/dev/null 2>&1; then
        slock >/dev/null 2>&1 && return 0
    fi
    show_msg "No screen locker installed (install xsecurelock, xfce4-screensaver, or i3lock)."
}

do_logout() {
    if command -v xfce4-session-logout >/dev/null 2>&1; then
        xfce4-session-logout --logout --fast >/dev/null 2>&1 && return 0
    fi
    if command -v dbus-send >/dev/null 2>&1; then
        dbus-send --session --dest=org.xfce.SessionManager /org/xfce/SessionManager \
            org.xfce.Session.Manager.Logout boolean:false boolean:false >/dev/null 2>&1 && return 0
    fi
    if command -v loginctl >/dev/null 2>&1 && [ -n "${XDG_SESSION_ID:-}" ]; then
        loginctl terminate-session "$XDG_SESSION_ID" >/dev/null 2>&1 && return 0
    fi
    show_msg "Could not log out of the current session."
}

# Detach completely so Rofi closes and releases its X11 grab before actions run
(
    sleep 0.15
    unset GDK_PIXBUF_MODULE_FILE GIO_EXTRA_MODULES

    case "$ACTION" in
        *"Lock")
            do_lock
            ;;
        *"Log Out")
            do_logout
            ;;
        *"Suspend")
            if command -v systemctl >/dev/null 2>&1; then
                run_privileged "Suspend" systemctl suspend
            elif command -v loginctl >/dev/null 2>&1; then
                run_privileged "Suspend" loginctl suspend
            else
                show_msg "Suspend requires systemd or elogind."
            fi
            ;;
        *"Reboot")
            if command -v systemctl >/dev/null 2>&1; then
                run_privileged "Reboot" systemctl reboot
            else
                run_privileged "Reboot" /sbin/reboot
            fi
            ;;
        *"Shut Down")
            if command -v systemctl >/dev/null 2>&1; then
                run_privileged "Shut Down" systemctl poweroff
            else
                run_privileged "Shut Down" /sbin/poweroff
            fi
            ;;
    esac
) </dev/null >/dev/null 2>&1 &
disown
exit 0
