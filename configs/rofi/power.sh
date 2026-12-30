#!/usr/bin/env bash
if [ -z "$1" ]; then
    echo -en "󰌾  Lock\0icon\x1fsystem-lock-screen\n"
    echo -en "󰤄  Suspend\0icon\x1fsystem-suspend\n"
    echo -en "󰍃  Log Out\0icon\x1fsystem-log-out\n"
    echo -en "󰜉  Reboot\0icon\x1fsystem-reboot\n"
    echo -en "󰐥  Shut Down\0icon\x1fsystem-shutdown\n"
    exit 0
fi

case "$1" in
    *"Lock")      xflock4 ;;
    *"Suspend")   systemctl suspend ;;
    *"Log Out")   xfce4-session-logout --logout --fast ;;
    *"Reboot")    systemctl reboot ;;
    *"Shut Down") systemctl poweroff ;;
esac
