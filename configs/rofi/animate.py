#!/usr/bin/env python3
"""Lightweight Windows/KDE-style slide + fade animation helper for Rofi on X11."""

import ctypes
import ctypes.util
import subprocess
import sys
import time

XA_CARDINAL = 6
PROP_MODE_REPLACE = 0


class XClassHint(ctypes.Structure):
    _fields_ = [
        ("res_name", ctypes.c_void_p),
        ("res_class", ctypes.c_void_p),
    ]


XErrorHandler = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.c_void_p, ctypes.c_void_p)


def load_x11():
    lib_path = ctypes.util.find_library("X11") or "/usr/lib/libX11.so.6"
    x11 = ctypes.CDLL(lib_path)

    x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
    x11.XOpenDisplay.restype = ctypes.c_void_p

    x11.XCloseDisplay.argtypes = [ctypes.c_void_p]
    x11.XCloseDisplay.restype = ctypes.c_int

    x11.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
    x11.XDefaultRootWindow.restype = ctypes.c_ulong

    x11.XInternAtom.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_int]
    x11.XInternAtom.restype = ctypes.c_ulong

    x11.XQueryTree.argtypes = [
        ctypes.c_void_p,
        ctypes.c_ulong,
        ctypes.POINTER(ctypes.c_ulong),
        ctypes.POINTER(ctypes.c_ulong),
        ctypes.POINTER(ctypes.POINTER(ctypes.c_ulong)),
        ctypes.POINTER(ctypes.c_uint),
    ]
    x11.XQueryTree.restype = ctypes.c_int

    x11.XFree.argtypes = [ctypes.c_void_p]
    x11.XFree.restype = ctypes.c_int

    x11.XGetClassHint.argtypes = [
        ctypes.c_void_p,
        ctypes.c_ulong,
        ctypes.POINTER(XClassHint),
    ]
    x11.XGetClassHint.restype = ctypes.c_int

    x11.XGetGeometry.argtypes = [
        ctypes.c_void_p,
        ctypes.c_ulong,
        ctypes.POINTER(ctypes.c_ulong),
        ctypes.POINTER(ctypes.c_int),
        ctypes.POINTER(ctypes.c_int),
        ctypes.POINTER(ctypes.c_uint),
        ctypes.POINTER(ctypes.c_uint),
        ctypes.POINTER(ctypes.c_uint),
        ctypes.POINTER(ctypes.c_uint),
    ]
    x11.XGetGeometry.restype = ctypes.c_int

    x11.XMoveWindow.argtypes = [
        ctypes.c_void_p,
        ctypes.c_ulong,
        ctypes.c_int,
        ctypes.c_int,
    ]
    x11.XMoveWindow.restype = ctypes.c_int

    x11.XChangeProperty.argtypes = [
        ctypes.c_void_p,
        ctypes.c_ulong,
        ctypes.c_ulong,
        ctypes.c_ulong,
        ctypes.c_int,
        ctypes.c_int,
        ctypes.c_void_p,
        ctypes.c_int,
    ]
    x11.XChangeProperty.restype = ctypes.c_int

    x11.XFlush.argtypes = [ctypes.c_void_p]
    x11.XFlush.restype = ctypes.c_int

    x11.XSetErrorHandler.argtypes = [XErrorHandler]
    x11.XSetErrorHandler.restype = ctypes.c_void_p

    return x11


def get_geometry(x11, dpy, win):
    root_ret = ctypes.c_ulong()
    x = ctypes.c_int()
    y = ctypes.c_int()
    w = ctypes.c_uint()
    h = ctypes.c_uint()
    bw = ctypes.c_uint()
    depth = ctypes.c_uint()
    ok = x11.XGetGeometry(
        dpy,
        win,
        ctypes.byref(root_ret),
        ctypes.byref(x),
        ctypes.byref(y),
        ctypes.byref(w),
        ctypes.byref(h),
        ctypes.byref(bw),
        ctypes.byref(depth),
    )
    if not ok:
        return None
    return x.value, y.value, w.value, h.value


def find_rofi_window(x11, dpy, root):
    root_ret = ctypes.c_ulong()
    parent_ret = ctypes.c_ulong()
    children_ptr = ctypes.POINTER(ctypes.c_ulong)()
    nchildren = ctypes.c_uint()

    if not x11.XQueryTree(
        dpy,
        root,
        ctypes.byref(root_ret),
        ctypes.byref(parent_ret),
        ctypes.byref(children_ptr),
        ctypes.byref(nchildren),
    ):
        return None

    found = None
    try:
        # Search top-down (newest/topmost windows are last)
        for i in range(nchildren.value - 1, -1, -1):
            win = children_ptr[i]
            hint = XClassHint()
            if x11.XGetClassHint(dpy, win, ctypes.byref(hint)):
                try:
                    res_class = ctypes.string_at(hint.res_class) if hint.res_class else b""
                    if res_class == b"Rofi":
                        geom = get_geometry(x11, dpy, win)
                        if geom is not None:
                            _, _, w, h = geom
                            if w >= 300 and h >= 200:
                                found = (win, geom)
                                break
                finally:
                    if hint.res_name:
                        x11.XFree(hint.res_name)
                    if hint.res_class:
                        x11.XFree(hint.res_class)
    finally:
        if children_ptr:
            x11.XFree(children_ptr)

    return found


def set_opacity(x11, dpy, win, opacity_atom, alpha):
    clamped = max(0.0, min(1.0, alpha))
    value = ctypes.c_ulong(int(round(clamped * 0xFFFFFFFF)))
    x11.XChangeProperty(
        dpy,
        win,
        opacity_atom,
        XA_CARDINAL,
        32,
        PROP_MODE_REPLACE,
        ctypes.byref(value),
        1,
    )


def animate_open(x11, dpy, root, opacity_atom, slide_px, duration_ms):
    deadline = time.monotonic() + 1.5
    match = None
    while time.monotonic() < deadline:
        match = find_rofi_window(x11, dpy, root)
        if match is not None:
            break
        time.sleep(0.003)

    if match is None:
        return

    win, (x, start_y, _, _) = match
    target_y = start_y - slide_px
    duration = max(0.016, duration_ms / 1000.0)
    frame_dt = 0.016

    set_opacity(x11, dpy, win, opacity_atom, 0.15)
    x11.XFlush(dpy)

    t0 = time.monotonic()
    while True:
        elapsed = time.monotonic() - t0
        t = min(1.0, elapsed / duration)
        eased = 1.0 - (1.0 - t) ** 3  # cubic ease-out

        cur_y = int(round(start_y + (target_y - start_y) * eased))
        alpha = 0.15 + 0.85 * eased
        x11.XMoveWindow(dpy, win, x, cur_y)
        set_opacity(x11, dpy, win, opacity_atom, alpha)
        x11.XFlush(dpy)

        if t >= 1.0:
            break
        time.sleep(frame_dt)

    # Guarantee exact resting position and full opacity
    x11.XMoveWindow(dpy, win, x, target_y)
    set_opacity(x11, dpy, win, opacity_atom, 1.0)
    x11.XFlush(dpy)


def animate_close(x11, dpy, root, opacity_atom, slide_px, duration_ms):
    match = find_rofi_window(x11, dpy, root)
    if match is not None:
        win, (x, start_y, _, _) = match
        target_y = start_y + slide_px
        duration = max(0.016, duration_ms / 1000.0)
        frame_dt = 0.016

        t0 = time.monotonic()
        while True:
            elapsed = time.monotonic() - t0
            t = min(1.0, elapsed / duration)
            eased = t * t  # quadratic ease-in

            cur_y = int(round(start_y + (target_y - start_y) * eased))
            alpha = 1.0 - eased
            x11.XMoveWindow(dpy, win, x, cur_y)
            set_opacity(x11, dpy, win, opacity_atom, alpha)
            x11.XFlush(dpy)

            if t >= 1.0:
                break
            time.sleep(frame_dt)

    subprocess.run(["pkill", "-x", "rofi"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "open"
    if mode == "close":
        slide_px = int(sys.argv[2]) if len(sys.argv) > 2 else 24
        duration_ms = int(sys.argv[3]) if len(sys.argv) > 3 else 110
    else:
        slide_px = int(sys.argv[2]) if len(sys.argv) > 2 else 28
        duration_ms = int(sys.argv[3]) if len(sys.argv) > 3 else 160

    x11 = load_x11()
    noop_handler = XErrorHandler(lambda _d, _e: 0)
    x11.XSetErrorHandler(noop_handler)

    dpy = x11.XOpenDisplay(None)
    if not dpy:
        if mode == "close":
            subprocess.run(["pkill", "-x", "rofi"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        return

    try:
        root = x11.XDefaultRootWindow(dpy)
        opacity_atom = x11.XInternAtom(dpy, b"_NET_WM_WINDOW_OPACITY", 0)
        if mode == "close":
            animate_close(x11, dpy, root, opacity_atom, slide_px, duration_ms)
        else:
            animate_open(x11, dpy, root, opacity_atom, slide_px, duration_ms)
    finally:
        x11.XCloseDisplay(dpy)


if __name__ == "__main__":
    main()
