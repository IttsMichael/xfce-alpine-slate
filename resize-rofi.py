#!/usr/bin/env python3
"""Resize the Alpine Slate Rofi launcher cleanly to any percentage (50-150)."""

import os
import re
import sys


def sc(val, scale, minimum=1):
    return max(minimum, int(round(val * scale)))


def main():
    if len(sys.argv) != 2 or sys.argv[1] in ("-h", "--help"):
        print("Usage: ./resize-rofi.py <percent>   (e.g. 75, 80, 100, 120)")
        sys.exit(0 if len(sys.argv) == 2 else 1)

    pct = int(sys.argv[1].rstrip("%"))
    if not (50 <= pct <= 150):
        print("Percent must be between 50 and 150.", file=sys.stderr)
        sys.exit(1)

    s = pct / 100.0
    rofi_dir = os.path.expanduser("~/.config/rofi")
    config_path = os.path.join(rofi_dir, "config.rasi")
    theme_path = os.path.join(rofi_dir, "alpine-slate.rasi")

    if not os.path.isdir(rofi_dir):
        print(f"Rofi config directory not found: {rofi_dir} (run ./install.sh first)", file=sys.stderr)
        sys.exit(1)

    base_font = sc(15, s, 8)
    if os.path.isfile(config_path):
        with open(config_path) as f:
            cfg = f.read()
        cfg = re.sub(
            r'font:\s*"JetBrainsMono Nerd Font \d+";',
            f'font: "JetBrainsMono Nerd Font {base_font}";',
            cfg,
        )
        with open(config_path, "w") as f:
            f.write(cfg)

    win_w = sc(1188, s, 560)
    side_w = sc(388, s, 210)
    icon_sz = sc(35, s, 18)
    lines = 5 if pct <= 80 else 6

    theme = f"""* {{
    bg:          rgba(47, 52, 61, 0.94);
    bg-card:     rgba(58, 64, 75, 0.95);
    bg-item:     rgba(58, 64, 75, 0.36);
    bg-selected: #627690;
    fg:          #eceff4;
    fg-muted:    #9aa2b1;
    accent:      #8ea3be;
    border-col:  rgba(236, 239, 244, 0.16);
    border-soft: rgba(236, 239, 244, 0.09);

    background-color: transparent;
    text-color:       @fg;
    margin:           0;
    padding:          0;
    spacing:          0;
}}

window {{
    width:            {win_w}px;
    location:         south;
    anchor:           south;
    y-offset:         -72px;
    background-color: @bg;
    border:           1px solid;
    border-color:     @border-col;
    border-radius:    {sc(22, s, 12)}px;
    padding:          {sc(20, s, 10)}px;
}}

mainbox {{
    spacing:  {sc(15, s, 8)}px;
    children: [ inputbar, content-area, bottom-bar ];
}}

inputbar {{
    expand:           false;
    background-color: @bg-card;
    border:           1px solid;
    border-color:     @border-soft;
    border-radius:    {sc(12, s, 8)}px;
    padding:          {sc(11, s, 6)}px {sc(18, s, 10)}px;
    spacing:          {sc(12, s, 6)}px;
    children:         [ textbox-search-icon, entry ];
}}

textbox-search-icon {{
    expand:         false;
    str:            "󰍉";
    font:           "JetBrainsMono Nerd Font {sc(16, s, 9)}";
    text-color:     @accent;
    vertical-align: 0.5;
}}

entry {{
    placeholder:       "Search apps or windows...";
    placeholder-color: @fg-muted;
    text-color:        @fg;
    vertical-align:    0.5;
}}

content-area {{
    expand:      false;
    orientation: horizontal;
    spacing:     {sc(15, s, 8)}px;
    children:    [ listview, side-panel ];
}}

listview {{
    expand:       true;
    columns:      2;
    lines:        {lines};
    fixed-height: true;
    dynamic:      false;
    scrollbar:    false;
    spacing:      {sc(10, s, 5)}px;
}}

element {{
    orientation:      horizontal;
    padding:          {sc(14, s, 7)}px {sc(15, s, 8)}px;
    spacing:          {sc(15, s, 8)}px;
    border-radius:    {sc(12, s, 7)}px;
    background-color: @bg-item;
    border:           1px solid;
    border-color:     transparent;
    text-color:       @fg;
    children:         [ element-icon, element-text ];
}}

element normal.normal,
element alternate.normal {{
    background-color: @bg-item;
    text-color:       @fg;
}}

element selected.normal,
element selected.active {{
    background-color: @bg-selected;
    border-color:     rgba(236, 239, 244, 0.14);
    text-color:       #f4f6f9;
}}

element-icon {{
    size:             {icon_sz}px;
    vertical-align:   0.5;
    background-color: transparent;
}}

element-text {{
    vertical-align:   0.5;
    text-color:       inherit;
    background-color: transparent;
}}

side-panel {{
    width:       {side_w}px;
    expand:      false;
    orientation: vertical;
    spacing:     {sc(15, s, 8)}px;
    children:    [ clock-card, sys-card ];
}}

clock-card {{
    expand:           false;
    background-color: @bg-card;
    border:           1px solid;
    border-color:     @border-soft;
    border-radius:    {sc(15, s, 9)}px;
    padding:          {sc(15, s, 8)}px {sc(18, s, 10)}px;
    children:         [ textbox-clock ];
}}

textbox-clock {{
    expand:           false;
    str:              "󰥔  --:--";
    font:             "JetBrainsMono Nerd Font {sc(15, s, 8)}";
    text-color:       @fg;
    horizontal-align: 0.0;
    vertical-align:   0.5;
}}

sys-card {{
    expand:           true;
    orientation:      vertical;
    background-color: @bg-card;
    border:           1px solid;
    border-color:     @border-soft;
    border-radius:    {sc(15, s, 9)}px;
    padding:          {sc(18, s, 10)}px {sc(20, s, 12)}px;
    spacing:          {sc(10, s, 6)}px;
    children:         [ textbox-sys-title, textbox-sys ];
}}

textbox-sys-title {{
    expand:     false;
    str:        "SYSTEM";
    font:       "JetBrainsMono Nerd Font {sc(12, s, 7)}";
    text-color: @accent;
}}

textbox-sys {{
    expand:           false;
    str:              "Loading...";
    font:             "JetBrainsMono Nerd Font {sc(14, s, 8)}";
    text-color:       @fg;
    horizontal-align: 0.0;
    vertical-align:   0.0;
}}

bottom-bar {{
    expand:           false;
    orientation:      horizontal;
    spacing:          {sc(15, s, 8)}px;
    padding:          {sc(12, s, 7)}px {sc(18, s, 10)}px;
    border-radius:    {sc(15, s, 9)}px;
    background-color: @bg-card;
    border:           1px solid;
    border-color:     @border-soft;
    children:         [ textbox-user, mode-switcher ];
}}

textbox-user {{
    expand:         false;
    str:            "  user";
    font:           "JetBrainsMono Nerd Font {sc(16, s, 9)}";
    text-color:     @fg;
    padding:        0 {sc(15, s, 8)}px 0 {sc(5, s, 3)}px;
    vertical-align: 0.5;
}}

mode-switcher {{
    expand:  true;
    spacing: {sc(12, s, 6)}px;
}}

button {{
    expand:           true;
    background-color: rgba(47, 52, 61, 0.72);
    text-color:       @fg-muted;
    border-radius:    {sc(11, s, 7)}px;
    padding:          {sc(11, s, 6)}px {sc(18, s, 10)}px;
    font:             "JetBrainsMono Nerd Font {sc(16, s, 9)}";
    horizontal-align: 0.5;
    vertical-align:   0.5;
}}

button selected {{
    background-color: @bg-selected;
    text-color:       #f4f6f9;
}}
"""

    with open(theme_path, "w") as f:
        f.write(theme)

    print(f"Resized Rofi to {pct}% (width={win_w}px, font={base_font}pt, icons={icon_sz}px, rows={lines}).")


if __name__ == "__main__":
    main()
