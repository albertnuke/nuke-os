#!/usr/bin/env python3
"""Nuke OS icon theme "Nuke": original icons, generated deterministically.

  python3 branding/icons/make-icons.py      (rewrites branding/icons/Nuke/)

Original work for Nuke OS, MIT (LICENSES/README.md). The theme inherits
Papirus-Dark for everything it does not draw itself (index.theme), so only
the icons people see most are overridden: the dock and launcher apps, the
Configuration Center, folders and places, common file types and the tray.

Style rules (palette "Ion", branding/README.md):
  * Apps: a rounded-square tile with continuous ("squircle") corners on a
    64-unit grid (tile 6..58), a top-to-bottom gradient of one hue, a soft
    white sheen over the top half, a faint light rim, a two-step drop shadow
    under the tile and a white glyph with its own small shadow. No flat
    circle badges.
  * Folders: a darker back sheet with a tab, a lighter front sheet with a
    top highlight, Ion Blue; places carry a white emblem on the front.
  * File types: a Frost page with a folded corner and a coloured type band
    at the foot, the type's glyph in its colour above it.
  * Tray/status: flat Frost (#E8ECF4) shapes on a 16-unit grid, filled
    shapes and whole/half-pixel coordinates so they stay crisp at 16-24 px.
  * Reactor Cyan (#22D3EE) is not used: it belongs to the logo artwork only.
Qt draws these with its SVG Tiny 1.2 renderer: no filters, masks or CSS;
gradients, opacity, paths, rects, circles only. Each file defines its own
gradient ids.
"""
import math
import shutil
from pathlib import Path

OUT = Path(__file__).resolve().parent / "Nuke"
F = "#FFFFFF"

# ---------------------------------------------------------------- helpers --


def n(v):
    return ("%.2f" % v).rstrip("0").rstrip(".")


def squircle(x, y, w, h, r):
    """Rounded rectangle with continuous corners: each corner curve starts
    1.3 r from the corner and bends with handles near the corner."""
    e = 1.3 * r
    k = 0.18 * e
    return ("M %s %s L %s %s C %s %s %s %s %s %s L %s %s C %s %s %s %s %s %s "
            "L %s %s C %s %s %s %s %s %s L %s %s C %s %s %s %s %s %s Z") % tuple(map(n, (
                x + e, y, x + w - e, y, x + w - k, y, x + w, y + k, x + w, y + e,
                x + w, y + h - e, x + w, y + h - k, x + w - k, y + h, x + w - e, y + h,
                x + e, y + h, x + k, y + h, x, y + h - k, x, y + h - e,
                x, y + e, x, y + k, x + k, y, x + e, y)))


def rrect(x, y, w, h, r, fill, extra=""):
    return '<rect x="%s" y="%s" width="%s" height="%s" rx="%s"%s fill="%s"/>' % (
        n(x), n(y), n(w), n(h), n(r), extra, fill)


def doc(size, body, defs=""):
    d = "<defs>%s</defs>" % defs if defs else ""
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">'
            '%s%s</svg>\n' % (size, size, size, size, d, body))


def lin(gid, c1, c2, x1=0, y1=0, x2=0, y2=1, o1=1, o2=1):
    return ('<linearGradient id="%s" x1="%s" y1="%s" x2="%s" y2="%s">'
            '<stop offset="0" stop-color="%s" stop-opacity="%s"/>'
            '<stop offset="1" stop-color="%s" stop-opacity="%s"/></linearGradient>') % (
                gid, n(x1), n(y1), n(x2), n(y2), c1, n(o1), c2, n(o2))


def shaded(glyph, dy=1.2, op=0.22):
    """A white glyph with a small soft shadow under it."""
    return ('<g fill="#0B1230" stroke="#0B1230" opacity="%s" transform="translate(0 %s)">%s</g>'
            '<g fill="%s" stroke="%s">%s</g>') % (n(op), n(dy), glyph, F, F, glyph)


def line(pts, w=4, cap="round", close=False):
    d = "M " + " L ".join("%s %s" % (n(x), n(y)) for x, y in pts) + (" Z" if close else "")
    return '<path d="%s" fill="none" stroke-width="%s" stroke-linecap="%s" stroke-linejoin="round"/>' % (d, n(w), cap)


def arc(cx, cy, r, a0, a1, w=4):
    """An open circular arc from angle a0 to a1 (degrees, 0 = east, clockwise)."""
    p0 = (cx + r * math.cos(math.radians(a0)), cy + r * math.sin(math.radians(a0)))
    p1 = (cx + r * math.cos(math.radians(a1)), cy + r * math.sin(math.radians(a1)))
    large = 1 if (a1 - a0) % 360 > 180 else 0
    return ('<path d="M %s %s A %s %s 0 %d 1 %s %s" fill="none" stroke-width="%s" stroke-linecap="round"/>'
            % (n(p0[0]), n(p0[1]), n(r), n(r), large, n(p1[0]), n(p1[1]), n(w)))


def poly(pts):
    return '<path d="M %s Z" stroke="none"/>' % " L ".join("%s %s" % (n(x), n(y)) for x, y in pts)


def gear(cx, cy, r_out, r_in, teeth, hole):
    pts = []
    for i in range(teeth * 4):
        a = math.pi * 2 * i / (teeth * 4) - math.pi / 2
        r = r_out if i % 4 in (1, 2) else r_in
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    d = "M " + " L ".join("%s %s" % (n(x), n(y)) for x, y in pts) + " Z"
    # the hole as a second sub-path, drawn the other way round (nonzero)
    d += " M %s %s A %s %s 0 1 0 %s %s A %s %s 0 1 0 %s %s Z" % (
        n(cx + hole), n(cy), n(hole), n(hole), n(cx - hole), n(cy), n(hole), n(hole), n(cx + hole), n(cy))
    return '<path d="%s" fill-rule="evenodd" stroke="none"/>' % d


# ------------------------------------------------------------- app tiles --

# Tile hues: top colour, bottom colour. Ion Blue leads; the others are
# chosen to sit beside it (no Reactor Cyan).
HUE = {
    "ion":      ("#4C8DFF", "#1A4FD0"),
    "sky":      ("#6CB2FF", "#2F6BEA"),
    "indigo":   ("#7B7BFF", "#3F37D6"),
    "violet":   ("#A98BFF", "#6A3FE0"),
    "green":    ("#3FD47F", "#139455"),
    "amber":    ("#FFC24D", "#E08600"),
    "red":      ("#FF6B70", "#C9303A"),
    "graphite": ("#4A5263", "#1C1F26"),
    "slate":    ("#5C6578", "#2C313B"),
}


def tile(hue, glyph, sheen=0.30):
    c1, c2 = HUE[hue]
    x, y, w = 6, 5, 52
    s = squircle(x, y, w, w, 12)
    defs = (lin("bg", c1, c2) + lin("sh", F, F, o1=sheen, o2=0) +
            lin("rim", F, F, o1=0.38, o2=0.06))
    body = (
        # two-step soft shadow (no filters in Qt's SVG renderer)
        '<path d="%s" fill="#000000" opacity="0.10" transform="translate(0 3.2)"/>' % squircle(x - 1, y, w + 2, w + 1, 13) +
        '<path d="%s" fill="#000000" opacity="0.18" transform="translate(0 1.6)"/>' % s +
        '<path d="%s" fill="url(#bg)"/>' % s +
        '<path d="%s" fill="url(#sh)"/>' % squircle(x + 1, y + 1, w - 2, w * 0.52, 11) +
        '<path d="%s" fill="none" stroke="url(#rim)" stroke-width="1"/>' % squircle(x + 0.5, y + 0.5, w - 1, w - 1, 11.6) +
        shaded(glyph))
    return doc(64, body, defs)


def g_files():
    return ('<path d="M 18 22 L 28 22 L 31.5 25.5 L 46 25.5 L 46 29 L 18 29 Z" stroke="none" opacity="0.75"/>'
            + rrect(17, 28, 30, 18, 3, F, ' stroke="none"'))


def g_terminal():
    return (line([(20, 23), (28, 30), (20, 37)], 4.2) +
            rrect(31, 39, 13, 4, 2, F, ' stroke="none"'))


def g_editor():
    return (rrect(19, 18, 21, 28, 3, "none", ' stroke-width="3.4"') +
            line([(24, 26), (34, 26)], 3) + line([(24, 32), (31, 32)], 3) +
            '<path d="M 36 42 L 46 29 L 49.5 31.8 L 39.5 44.8 L 35 46.2 Z" stroke="none"/>')


def g_store():
    return ('<path d="M 18 25 L 46 25 L 44 46 L 20 46 Z" stroke="none"/>' +
            '<path d="M 25 26 L 25 22 A 7 7 0 0 1 39 22 L 39 26" fill="none" stroke-width="3.4"/>' +
            '<g fill="#1A7A47" stroke="#1A7A47">' + line([(26, 35), (30.5, 39.5), (38, 31)], 3.4) + '</g>')


def g_wifi(full=True):
    return (arc(32, 42, 21, 220, 320, 4.2) + arc(32, 42, 14, 220, 320, 4.2) +
            arc(32, 42, 7, 220, 320, 4.2) + '<circle cx="32" cy="42" r="2.8" stroke="none"/>')


def g_display():
    return (rrect(15, 18, 34, 22, 3.5, "none", ' stroke-width="3.6"') +
            rrect(27, 41, 10, 4, 1, F, ' stroke="none"') + rrect(22, 44.5, 20, 3.2, 1.6, F, ' stroke="none"'))


def g_gear():
    return gear(32, 32, 16, 11.5, 8, 5.2)


def g_network():
    return ('<circle cx="32" cy="32" r="13.5" fill="none" stroke-width="3.2"/>' +
            '<path d="M 32 18.5 C 25 24 25 40 32 45.5 C 39 40 39 24 32 18.5 Z" fill="none" stroke-width="3"/>' +
            line([(19, 32), (45, 32)], 3))


def g_palette():
    return ('<path d="M 32 17 C 20 17 15 26 15 33 C 15 41 21 47 29 47 C 32 47 33 45 32 42.5 '
            'C 31 40 32.5 38 35 38 L 40 38 C 45 38 49 35 49 30 C 49 22 41 17 32 17 Z '
            'M 23 30 A 3 3 0 1 0 23 30.01 Z" fill-rule="evenodd" stroke="none"/>' +
            '<g fill="%s" stroke="none"><circle cx="27" cy="24" r="3"/><circle cx="36" cy="23.5" r="3"/>'
            '<circle cx="42.5" cy="29.5" r="3"/></g>' % "#6A3FE0")


def g_mixer():
    out = ""
    for x, k in ((22, 36), (32, 26), (42, 32)):
        out += line([(x, 18), (x, 46)], 3) + '<circle cx="%d" cy="%d" r="4.8" stroke="none"/>' % (x, k)
    return out


def g_power():
    return arc(32, 34, 12, 300, 600, 4.4) + line([(32, 17), (32, 31)], 4.4)


def g_lock():
    return ('<path d="M 24.5 29 L 24.5 24.5 A 7.5 7.5 0 0 1 39.5 24.5 L 39.5 29" fill="none" stroke-width="4"/>'
            + rrect(19, 28, 26, 19, 4, F, ' stroke="none"'))


def g_logout():
    return (line([(30, 18), (21, 18), (21, 46), (30, 46)], 4) + line([(28, 32), (45, 32)], 4) +
            line([(39, 25.5), (45.5, 32), (39, 38.5)], 4))


def g_reboot():
    return arc(32, 32, 13, 330, 620, 4.2) + poly([(39, 14), (46.5, 20.5), (37.5, 24.5)])


def g_suspend():
    return '<path d="M 36 16 A 16 16 0 1 0 47.5 39 A 13 13 0 0 1 36 16 Z" stroke="none"/>'


def g_hibernate():
    return (line([(32, 15), (32, 49)], 3.4) + line([(17.3, 23.5), (46.7, 40.5)], 3.4) +
            line([(17.3, 40.5), (46.7, 23.5)], 3.4) +
            line([(27, 17), (32, 21), (37, 17)], 3) + line([(27, 47), (32, 43), (37, 47)], 3))


def g_info():
    return ('<circle cx="32" cy="20.5" r="3.4" stroke="none"/>' + rrect(28.7, 27, 6.6, 20, 3.3, F, ' stroke="none"'))


def g_monitor_pulse():
    return line([(15, 34), (23, 34), (27, 24), (33, 43), (38, 29), (41, 34), (49, 34)], 3.6)


def g_bell():
    return ('<path d="M 32 16 C 24.5 16 21.5 22 21.5 28 L 21.5 35 L 17.5 41 L 46.5 41 L 42.5 35 L 42.5 28 '
            'C 42.5 22 39.5 16 32 16 Z" stroke="none"/>' +
            '<path d="M 27.5 43.5 A 4.5 4.5 0 0 0 36.5 43.5 Z" stroke="none"/>')


def g_globe_a():
    return (g_network())


def g_keyboard():
    out = rrect(14, 21, 36, 23, 4, "none", ' stroke-width="3.2"')
    for row, y in enumerate((27, 32.5)):
        for i in range(5):
            out += rrect(19 + i * 5.6 + (row * 2.8), y, 3.4, 3.2, 0.8, F, ' stroke="none"')
    return out + rrect(23, 38, 18, 3.2, 1.4, F, ' stroke="none"')


def g_mouse():
    return (rrect(22, 15, 20, 33, 10, "none", ' stroke-width="3.4"') + line([(32, 20), (32, 26)], 3.4))


def g_sun():
    out = '<circle cx="32" cy="32" r="7.5" stroke="none"/>'
    for i in range(8):
        a = math.radians(i * 45)
        out += line([(32 + 12 * math.cos(a), 32 + 12 * math.sin(a)), (32 + 16 * math.cos(a), 32 + 16 * math.sin(a))], 3.4)
    return out


def g_battery_bolt():
    return (rrect(16, 22, 29, 20, 4, "none", ' stroke-width="3.4"') + rrect(46, 28.5, 3.5, 7, 1.5, F, ' stroke="none"') +
            poly([(33, 25), (24, 33.5), (30, 33.5), (28, 39), (37, 30.5), (31, 30.5)]))


def g_session():
    return ('<circle cx="32" cy="32" r="14" fill="none" stroke-width="3.4"/>' +
            poly([(28, 24.5), (39.5, 32), (28, 39.5)]))


def g_link_page():
    return (rrect(18, 15, 22, 29, 3, "none", ' stroke-width="3.2"') +
            '<circle cx="40" cy="41" r="8.5" stroke="none"/>' +
            '<g fill="#3F37D6" stroke="#3F37D6">' + line([(36.5, 41), (43.5, 41)], 2.6) +
            line([(40.5, 38), (43.5, 41), (40.5, 44)], 2.6) + '</g>')


def g_shortcuts():
    """A keycap with a lightning bolt: a shortcut."""
    return (rrect(16, 17, 32, 30, 7, "none", ' stroke-width="3.4"') +
            poly([(35, 21), (24, 34), (31, 34), (28.5, 43), (40, 29.5), (33, 29.5)]))


def g_desktop():
    return (rrect(15, 18, 34, 22, 3.5, F, ' stroke="none"') + rrect(27, 41, 10, 4, 1, F, ' stroke="none"') +
            rrect(22, 44.5, 20, 3.2, 1.6, F, ' stroke="none"') +
            '<g fill="#1A4FD0" stroke="none"><circle cx="38" cy="26" r="3"/>'
            '<path d="M 18.5 36.5 L 26 28.5 L 31 33 L 34 30.5 L 45.5 36.5 Z"/></g>')


def g_brush():
    return ('<path d="M 44 15 L 49 20 L 34 36 L 29 31 Z" stroke="none"/>' +
            '<path d="M 27 33 L 32 38 C 31 44 25 48 16 47 C 20 44 19 36 27 33 Z" stroke="none"/>')


def g_grid():
    return "".join(rrect(x, y, 11, 11, 3, F, ' stroke="none"') for x in (19, 34) for y in (19, 34))


def g_folder_glyph():
    return g_files()


def g_web():
    return g_network()


def g_code():
    return line([(25, 22), (16, 32), (25, 42)], 4) + line([(39, 22), (48, 32), (39, 42)], 4) + line([(35, 18), (29, 46)], 3.4)


def g_play_note():
    return ('<path d="M 27 19 L 45 15 L 45 39" fill="none" stroke-width="3.6"/>' + line([(27, 19), (27, 43)], 3.6) +
            '<ellipse cx="23" cy="43" rx="5.5" ry="4.5" stroke="none"/><ellipse cx="41" cy="39" rx="5.5" ry="4.5" stroke="none"/>')


def g_game():
    return ('<path d="M 22 23 L 42 23 C 48 23 51 33 50 40 C 49 45 45 45 42 41 L 39 37 L 25 37 L 22 41 '
            'C 19 45 15 45 14 40 C 13 33 16 23 22 23 Z" stroke="none"/>' +
            '<g fill="#3F37D6" stroke="#3F37D6">' + line([(23, 27), (23, 33)], 2.6) + line([(20, 30), (26, 30)], 2.6) +
            '<circle cx="40" cy="28" r="1.9" stroke="none"/><circle cx="44" cy="32" r="1.9" stroke="none"/></g>')


def g_more():
    return "".join('<circle cx="%d" cy="32" r="4" stroke="none"/>' % x for x in (21, 32, 43))


def g_settings_sliders():
    return g_mixer()


APPS = {
    # name: (hue, glyph, aliases)
    "system-file-manager": ("ion", g_files, ["pcmanfm-qt", "file-manager", "org.xfce.thunar", "folder-manager"]),
    "utilities-terminal": ("graphite", g_terminal, ["qterminal", "terminal", "org.gnome.Terminal", "xterm"]),
    "accessories-text-editor": ("amber", g_editor, ["text-editor", "gvim", "vim", "org.gnome.TextEditor"]),
    "system-software-install": ("green", g_store, ["system-software-update", "software-store", "nuke-software"]),
    "preferences-system": ("slate", g_gear, ["lxqt-config", "systemsettings", "preferences-desktop",
                                             "org.gnome.Settings", "applications-system"]),
    "multimedia-volume-control": ("violet", g_mixer, ["pavucontrol", "pavucontrol-qt", "audio-mixer"]),
    "kvantum": ("violet", g_brush, ["kvantummanager"]),
    "lxqt-about": ("sky", g_info, ["help-about", "dialog-information"]),
    "utilities-system-monitor": ("green", g_monitor_pulse, ["system-monitor", "qps"]),
    "system-shutdown": ("red", g_power, ["lxqt-shutdown", "application-exit"]),
    "system-reboot": ("amber", g_reboot, ["lxqt-reboot", "system-restart"]),
    "system-log-out": ("slate", g_logout, ["lxqt-logout", "system-logout"]),
    "system-lock-screen": ("indigo", g_lock, ["lxqt-lockscreen"]),
    "system-suspend": ("indigo", g_suspend, ["lxqt-suspend"]),
    "system-suspend-hibernate": ("sky", g_hibernate, ["lxqt-hibernate", "system-hibernate"]),
    # launcher category chips
    "applications-office": ("amber", g_editor, ["applications-accessories", "applications-utilities"]),
    "applications-internet": ("sky", g_web, ["web-browser"]),
    "applications-multimedia": ("violet", g_play_note, []),
    "applications-development": ("graphite", g_code, ["applications-engineering"]),
    "applications-games": ("indigo", g_game, []),
    "applications-other": ("slate", g_more, []),
}

# The Configuration Center (lxqt-config modules), Displays, Wi-Fi, Network.
SETTINGS = {
    "preferences-desktop-theme": ("violet", g_palette, ["preferences-desktop-color", "lxqt-config-appearance"]),
    "preferences-desktop-display": ("ion", g_display, ["video-display", "lxqt-config-monitor", "nuke-displays"]),
    "network-wireless": ("ion", g_wifi, ["nuke-wifi", "preferences-system-network-wireless"]),
    "preferences-system-network": ("sky", g_network, ["network-workgroup-settings", "preferences-network"]),
    "preferences-desktop-notification": ("red", g_bell, ["lxqt-config-notificationd", "preferences-desktop-notification-bell"]),
    "preferences-desktop-locale": ("sky", g_globe_a, ["lxqt-config-locale", "preferences-desktop-language"]),
    "preferences-desktop-keyboard": ("slate", g_keyboard, ["input-keyboard", "preferences-desktop-peripherals",
                                                           "lxqt-config-input"]),
    "preferences-desktop-keyboard-shortcuts": ("slate", g_shortcuts, ["lxqt-config-globalkeyshortcuts"]),
    "preferences-desktop-mouse": ("slate", g_mouse, ["input-mouse", "input-touchpad"]),
    "brightnesssettings": ("amber", g_sun, ["preferences-desktop-brightness", "lxqt-config-brightness"]),
    "preferences-system-power-management": ("green", g_battery_bolt, ["lxqt-config-powermanagement",
                                                                     "preferences-system-power"]),
    "preferences-system-session-services": ("indigo", g_session, ["lxqt-config-session", "preferences-system-session"]),
    "preferences-desktop-filetype-association": ("indigo", g_link_page, ["lxqt-config-file-associations"]),
    "preferences-desktop-wallpaper": ("ion", g_desktop, ["pcmanfm-qt-desktop-pref", "preferences-desktop-background"]),
}


# ------------------------------------------------------------------ main --


def gen_apps():
    for name, (hue, glyph, aliases) in APPS.items():
        write("scalable/apps", name, tile(hue, glyph()), aliases)


def gen_settings():
    for name, (hue, glyph, aliases) in SETTINGS.items():
        write("scalable/apps", name, tile(hue, glyph()), aliases)


GENERATORS = {"apps": gen_apps, "settings": gen_settings}
GROUPS = ("apps",)

INDEX = """[Icon Theme]
Name=Nuke
Comment=Nuke OS icons (original, MIT); everything else from Papirus-Dark
Inherits=Papirus-Dark,hicolor
Example=folder
FollowsColorScheme=false
Directories=%(dirs)s

%(sections)s"""

# context -> (directory, Size, MinSize, MaxSize)
DIRS = [
    ("Applications", "scalable/apps", 64, 16, 512),
    ("Places", "scalable/places", 64, 16, 512),
    ("Devices", "scalable/devices", 64, 16, 512),
    ("MimeTypes", "scalable/mimetypes", 64, 16, 512),
    ("Status", "symbolic/status", 16, 8, 512),
]


def write(sub, name, text, aliases=()):
    d = OUT / sub
    d.mkdir(parents=True, exist_ok=True)
    (d / (name + ".svg")).write_text(text)
    for a in aliases:
        link = d / (a + ".svg")
        if link.exists() or link.is_symlink():
            link.unlink()
        link.symlink_to(name + ".svg")


def main():
    if OUT.exists():
        shutil.rmtree(OUT)
    for group in GROUPS:
        GENERATORS[group]()
    used = sorted({str(p.parent.relative_to(OUT)) for p in OUT.rglob("*.svg")})
    dirs = [d for d in DIRS if d[1] in used]
    sections = "".join(
        "[%s]\nContext=%s\nSize=%d\nMinSize=%d\nMaxSize=%d\nType=Scalable\n\n" % (path, ctx, size, lo, hi)
        for ctx, path, size, lo, hi in dirs)
    (OUT / "index.theme").write_text(INDEX % {"dirs": ",".join(d[1] for d in dirs), "sections": sections})
    print("make-icons: %d icons (%d files, %d aliases) in %s" % (
        sum(1 for _ in OUT.rglob("*.svg")), sum(1 for p in OUT.rglob("*.svg") if not p.is_symlink()),
        sum(1 for p in OUT.rglob("*.svg") if p.is_symlink()), OUT))


if __name__ == "__main__":
    main()
