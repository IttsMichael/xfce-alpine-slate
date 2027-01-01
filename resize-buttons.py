#!/usr/bin/env python3
"""Resize ModernDark-Large xfwm4 titlebar & window buttons cleanly to any percentage (50-150)."""

import os
import subprocess
import sys
import time

ACTIVE_BG, INACTIVE_BG = "#2f3540", "#3a404b"
ACTIVE_BORDER, INACTIVE_BDR = "#4b5260", "#434955"
SEP_ACTIVE, SEP_INACTIVE = "#48505e", "#404652"
ACTIVE_FG, INACTIVE_FG = "#eceff4", "#a2a9b5"
PILL_ACTIVE, HOVER_BG, PRESS_BG = "#3b424f", "#4c5566", "#5b667a"
CLOSE_HOVER, CLOSE_PRESS, MENU_ACCENT = "#b8505a", "#9c4049", "#8ea3be"


def rect_svg(w, h, fill, extra=""):
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" '
        f'viewBox="0 0 {w} {h}"><rect width="{w}" height="{h}" fill="{fill}"/>{extra}</svg>'
    )


def main():
    if len(sys.argv) != 2 or sys.argv[1] in ("-h", "--help"):
        print("Usage: ./resize-buttons.py <percent>   (e.g. 75, 100, 125)")
        sys.exit(0 if len(sys.argv) == 2 else 1)

    pct = int(sys.argv[1].rstrip("%"))
    if not (50 <= pct <= 150):
        print("Percent must be between 50 and 150.", file=sys.stderr)
        sys.exit(1)

    scale = pct / 100.0
    # Exact integer dimensions (even width for crisp centering)
    H = max(22, int(round(44 * scale)))
    BW = max(24, int(round((46 * scale) / 2.0)) * 2)
    BORDER = 2

    px = max(2, int(round(4 * scale)))
    py = max(3, int(round(6 * scale)))
    rx = max(4, int(round(8 * scale)))
    sw = round(max(1.6, 2.4 * scale), 1)
    r = round(7 * scale, 1)
    r_bar = round(8 * scale, 1)
    font_sz = max(8, int(round(11 * scale)))
    btn_offset = max(2, int(round(4 * scale)))

    base = os.path.expanduser("~/.local/share/themes/ModernDark-Large/xfwm4")
    src_dir = os.path.join(base, "src-svg")
    os.makedirs(src_dir, exist_ok=True)

    def write_svg(name, content):
        p = os.path.join(src_dir, name)
        with open(p, "w") as f:
            f.write(content.strip() + "\n")
        subprocess.run(
            ["rsvg-convert", p, "-o", os.path.join(base, name[:-4] + ".png")],
            check=True,
        )

    for side, w, h in [("bottom", 24, BORDER + 1), ("left", BORDER + 1, 24), ("right", BORDER + 1, 24)]:
        write_svg(f"{side}-active.svg", rect_svg(w, h, ACTIVE_BORDER))
        write_svg(f"{side}-inactive.svg", rect_svg(w, h, INACTIVE_BDR))

    for corner in ("bottom-left", "bottom-right"):
        write_svg(f"{corner}-active.svg", rect_svg(BORDER + 4, BORDER + 4, ACTIVE_BORDER))
        write_svg(f"{corner}-inactive.svg", rect_svg(BORDER + 4, BORDER + 4, INACTIVE_BDR))

    for corner in ("top-left", "top-right"):
        write_svg(f"{corner}-active.svg", rect_svg(8, H, ACTIVE_BG, f'<rect width="8" height="2" fill="{ACTIVE_BORDER}"/>'))
        write_svg(f"{corner}-inactive.svg", rect_svg(8, H, INACTIVE_BG, f'<rect width="8" height="2" fill="{INACTIVE_BDR}"/>'))

    for i in range(1, 6):
        write_svg(
            f"title-{i}-active.svg",
            rect_svg(8, H, ACTIVE_BG, f'<rect width="8" height="2" fill="{ACTIVE_BORDER}"/><rect y="{H-1}" width="8" height="1" fill="{SEP_ACTIVE}"/>'),
        )
        write_svg(
            f"title-{i}-inactive.svg",
            rect_svg(8, H, INACTIVE_BG, f'<rect width="8" height="2" fill="{INACTIVE_BDR}"/><rect y="{H-1}" width="8" height="1" fill="{SEP_INACTIVE}"/>'),
        )

    def btn_svg(bg, top_bar, bottom_bar, inner_bg, fg, icon_svg):
        pill = (
            f'<rect x="{px}" y="{py}" width="{BW - 2*px}" height="{H - 2*py}" rx="{rx}" fill="{inner_bg}"/>'
            if inner_bg
            else ""
        )
        return (
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{BW}" height="{H}" viewBox="0 0 {BW} {H}">'
            f'<rect width="{BW}" height="{H}" fill="{bg}"/>'
            f'<rect width="{BW}" height="2" fill="{top_bar}"/>'
            f'<rect y="{H-1}" width="{BW}" height="1" fill="{bottom_bar}"/>'
            f'{pill}<g fill="none" stroke="{fg}" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">{icon_svg}</g></svg>'
        )

    cx, cy = BW / 2.0, H / 2.0
    r2 = round(r * 0.85, 1)
    d = round(r * 0.55, 1)
    icons = {
        "close": f'<line x1="{cx-r}" y1="{cy-r}" x2="{cx+r}" y2="{cy+r}"/><line x1="{cx+r}" y1="{cy-r}" x2="{cx-r}" y2="{cy+r}"/>',
        "maximize": f'<rect x="{cx-r}" y="{cy-r}" width="{round(2*r,1)}" height="{round(2*r,1)}" rx="1.2"/>',
        "maximize-toggled": (
            f'<rect x="{cx-r}" y="{cy-d}" width="{round(1.6*r,1)}" height="{round(1.6*r,1)}" rx="1.2"/>'
            f'<path d="M {cx-d} {cy-d} V {cy-r} H {cx+r} V {cy+d} H {cx+d}"/>'
        ),
        "hide": f'<line x1="{cx-r_bar}" y1="{cy+d}" x2="{cx+r_bar}" y2="{cy+d}"/>',
        "menu": (
            f'<line x1="{cx-r_bar}" y1="{cy-d}" x2="{cx+r_bar}" y2="{cy-d}"/>'
            f'<line x1="{cx-r_bar}" y1="{cy}" x2="{cx+r_bar}" y2="{cy}"/>'
            f'<line x1="{cx-r_bar}" y1="{cy+d}" x2="{cx+r_bar}" y2="{cy+d}"/>'
        ),
        "shade": f'<polyline points="{cx-r},{cy+d/2} {cx},{cy-d} {cx+r},{cy+d/2}"/>',
        "shade-toggled": f'<polyline points="{cx-r},{cy-d/2} {cx},{cy+d} {cx+r},{cy-d/2}"/>',
        "stick": f'<circle cx="{cx}" cy="{cy}" r="{r2}"/><circle cx="{cx}" cy="{cy}" r="1.2" fill="{ACTIVE_FG}"/>',
        "stick-toggled": f'<circle cx="{cx}" cy="{cy}" r="{r2}" fill="{MENU_ACCENT}" stroke="{MENU_ACCENT}"/>',
    }

    for name, icon in icons.items():
        is_close, is_menu = (name == "close"), (name == "menu")
        write_svg(f"{name}-active.svg", btn_svg(ACTIVE_BG, ACTIVE_BORDER, SEP_ACTIVE, "" if is_menu else PILL_ACTIVE, MENU_ACCENT if is_menu else ACTIVE_FG, icon))
        write_svg(f"{name}-inactive.svg", btn_svg(INACTIVE_BG, INACTIVE_BDR, SEP_INACTIVE, "", INACTIVE_FG, icon))
        write_svg(f"{name}-prelight.svg", btn_svg(ACTIVE_BG, ACTIVE_BORDER, SEP_ACTIVE, CLOSE_HOVER if is_close else HOVER_BG, "#ffffff", icon))
        write_svg(f"{name}-pressed.svg", btn_svg(ACTIVE_BG, ACTIVE_BORDER, SEP_ACTIVE, CLOSE_PRESS if is_close else PRESS_BG, "#ffffff", icon))

    # Reload xfwm4 cleanly
    subprocess.run(["xfconf-query", "-c", "xfwm4", "-p", "/general/title_font", "-s", f"Sans Bold {font_sz}"], check=False)
    subprocess.run(["xfconf-query", "-c", "xfwm4", "-p", "/general/button_offset", "-s", str(btn_offset)], check=False)
    subprocess.run(["xfconf-query", "-c", "xfwm4", "-p", "/general/theme", "-s", "Default"], check=False)
    time.sleep(0.2)
    subprocess.run(["xfconf-query", "-c", "xfwm4", "-p", "/general/theme", "-s", "ModernDark-Large"], check=False)

    print(f"Resized ModernDark-Large buttons to {pct}% ({BW}x{H}px, title font Sans Bold {font_sz}).")


if __name__ == "__main__":
    main()
