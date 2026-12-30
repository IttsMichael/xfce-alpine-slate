#!/usr/bin/env bash
# Toggle rofi cleanly with live system widget stats
if pkill -x rofi 2>/dev/null; then
    exit 0
fi

ROFI_BIN="$(command -v rofi || echo "$HOME/.nix-profile/bin/rofi")"
USER_NAME="$(whoami)"
TIME="$(date '+%H:%M')"
DATE="$(date '+%a %d %b')"
UPTIME="$(uptime -p 2>/dev/null | sed 's/^up //; s/ hours\?/h/; s/ minutes\?/m/; s/,//g')"
[ -z "$UPTIME" ] && UPTIME="n/a"
RAM="$(free -h | awk '/^Mem:/ {print $3 " / " $2}')"
DISK="$(df -h / | awk 'NR==2 {print $3 " / " $2 " (" $5 ")"}')"
LOAD="$(cut -d' ' -f1 /proc/loadavg)"
BAT_LINE=""
for b in /sys/class/power_supply/BAT*; do
    [ -r "$b/capacity" ] || continue
    cap="$(cat "$b/capacity")"
    st="$(cat "$b/status" 2>/dev/null)"
    [ "$st" = "Charging" ] && icon="󰂄" || icon="󰁹"
    BAT_LINE="\\n\\n${icon}  Bat   ${cap}%"
    break
done

INFO_TEXT="󰥔  ${TIME} · ${DATE}"
SYS_TEXT="󰑭  RAM   ${RAM}\\n\\n󰋊  Disk  ${DISK}\\n\\n󰻠  Load  ${LOAD}\\n\\n󰔟  Up    ${UPTIME}${BAT_LINE}"

exec "$ROFI_BIN" -show drun \
    -theme-str "textbox-user { str: \"  ${USER_NAME}\"; }" \
    -theme-str "textbox-clock { str: \"${INFO_TEXT}\"; }" \
    -theme-str "textbox-sys { str: \"${SYS_TEXT}\"; }"
