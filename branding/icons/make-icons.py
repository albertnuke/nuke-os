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
    Drawn at 75 % of the box, centred (2 units of air on each side): the
    dock gives every plugin button one icon size (36 px, lxqt-panel 2.4.1
    panel/lxqtpanel.cpp:1149-1150), so a full-box glyph looked as heavy as
    an app tile; at 75 % it is 27 px there and 12 px in 16 px menus.
    Every name a tray program asks for is listed in tray-icon-names.txt
    and checked by tests/build/tray-icons-test.sh.
  * Weather (freedesktop weather-* names, used by Nuke Weather): no tile, the
    sky itself in colour: an amber sun, a pale indigo moon, a grey-blue cloud
    dark enough for a white card and light enough for a graphite one, Ion
    Blue rain. Nuke Weather also bundles these files as its fallback.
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
    """fill None: no fill attribute, the colour comes from the group."""
    fa = "" if fill is None else ' fill="%s"' % fill
    return '<rect x="%s" y="%s" width="%s" height="%s" rx="%s"%s%s/>' % (
        n(x), n(y), n(w), n(h), n(r), extra, fa)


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
    """Language: a speech bubble with an "A" cut out of it."""
    return ('<path d="M 20 15 L 44 15 C 47.5 15 49.5 17 49.5 20.5 L 49.5 37 C 49.5 40.5 47.5 42.5 44 42.5 '
            'L 30 42.5 L 21.5 49.5 L 22.5 42.5 L 20 42.5 C 16.5 42.5 14.5 40.5 14.5 37 L 14.5 20.5 '
            'C 14.5 17 16.5 15 20 15 Z" stroke="none"/>' +
            '<g fill="#2F6BEA" stroke="none"><path d="M 29.5 20 L 34.5 20 L 41 37.5 L 36.8 37.5 L 35.4 33.5 '
            'L 28.6 33.5 L 27.2 37.5 L 23 37.5 Z M 29.7 30.2 L 34.3 30.2 L 32 23.6 Z" fill-rule="evenodd"/></g>')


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


def g_warning():
    return rrect(28.5, 15, 7, 23, 3.5, F, ' stroke="none"') + '<circle cx="32" cy="45.5" r="4" stroke="none"/>'


def g_error():
    return line([(21, 21), (43, 43)], 5.4) + line([(43, 21), (21, 43)], 5.4)


def g_question():
    return (arc(32, 25, 9.5, 180, 405, 5.4) + line([(32, 33.5), (32, 37.5)], 5.4) +
            '<circle cx="32" cy="46" r="3.6" stroke="none"/>')


def g_install():
    """Install: an arrow down into a drive."""
    return (line([(32, 13), (32, 33)], 5) + line([(23.5, 25), (32, 33.5), (40.5, 25)], 5) +
            rrect(15, 37, 34, 12, 3.5, F, ' stroke="none"') +
            '<circle cx="42" cy="43" r="2" fill="#1A4FD0" stroke="none"/>')


CLOUD = ("M {0} 47 C {1} 47 {2} 42.5 {2} 37 C {2} 31.8 {3} 27.6 {4} 27.1 C {5} 20.6 {6} 16 {7} 16 "
         "C {8} 16 {9} 20.7 {10} 26.9 C {11} 27.4 {12} 31.4 {12} 36.8 C {12} 42.5 {13} 47 {14} 47 Z").format(
             18, 12.5, 8, 12, 17, 18.5, 24, 31, 38.5, 44, 45.3, 51.5, 56, 51.5, 46)


def g_weather():
    """A sun behind a cloud; the cloud's edge is cut out in the tile's hue."""
    rays = "".join(line([(40 + 11.5 * math.cos(math.radians(a)), 24 + 11.5 * math.sin(math.radians(a))),
                         (40 + 14.5 * math.cos(math.radians(a)), 24 + 14.5 * math.sin(math.radians(a)))], 3)
                   for a in (-135, -90, -45, 0, 45))
    cloud = '<g transform="translate(6.5 17.2) scale(0.68)"><path d="%s"%%s/></g>' % CLOUD
    return ('<g transform="translate(32 32) scale(0.88) translate(-33.3 -29.8)">'
            '<circle cx="40" cy="24" r="7.5" stroke="none"/>' + rays +
            cloud % ' fill="#4587F2" stroke="#4587F2" stroke-width="8"' + cloud % ' stroke="none"' + '</g>')


def g_screenshot():
    """The corners of a selection around a lens."""
    out = ""
    for x, y, dx, dy in ((17, 18, 1, 1), (47, 18, -1, 1), (17, 46, 1, -1), (47, 46, -1, -1)):
        out += line([(x + 7 * dx, y), (x, y), (x, y + 7 * dy)], 3.8)
    return out + '<circle cx="32" cy="32" r="6.6" fill="none" stroke-width="3.8"/>'


def g_clock():
    return ('<circle cx="32" cy="32" r="14.5" fill="none" stroke-width="3.8"/>' +
            line([(32, 23.5), (32, 32), (38, 35.5)], 3.6))


def g_calendar():
    """A wall calendar: two rings, a header, days, one of them marked."""
    days = "".join('<circle cx="%s" cy="%s" r="2" stroke="none"/>' % (n(x), n(y))
                   for y in (33.5, 40.5) for x in (24, 32, 40) if (x, y) != (40, 40.5))
    return (line([(25, 14.5), (25, 20)], 3.4) + line([(39, 14.5), (39, 20)], 3.4) +
            rrect(17, 17.5, 30, 30, 5, F, ' stroke="none"') +
            '<g fill="#C9303A" stroke="none">' + rrect(17, 25, 30, 2.4, 0, None) + days +
            rrect(36.4, 36.9, 7.2, 7.2, 2, None) + '</g>')


def g_notes():
    """A sheet with a folded corner and three lines."""
    return ('<path d="M 22 17 L 42 17 A 3 3 0 0 1 45 20 L 45 36 L 35 47 L 22 47 A 3 3 0 0 1 19 44 L 19 20 '
            'A 3 3 0 0 1 22 17 Z" stroke="none"/>'
            '<g fill="#6A3FE0" stroke="#6A3FE0">' + line([(25, 25), (39, 25)], 2.8) +
            line([(25, 31), (39, 31)], 2.8) + line([(25, 37), (31, 37)], 2.8) +
            '<path d="M 35 47 L 35 39 A 3 3 0 0 1 38 36 L 45 36 Z" stroke="none" opacity="0.55"/></g>')


def g_updates():
    """Two arrows that chase each other around a circle."""
    return (arc(32, 32, 13, 200, 335, 4) + arc(32, 32, 13, 20, 155, 4) +
            poly([(48.5, 20.5), (47, 31.5), (38.5, 25.5)]) + poly([(15.5, 43.5), (17, 32.5), (25.5, 38.5)]))


def g_calculator():
    keys = "".join('<circle cx="%d" cy="%s" r="2.5" stroke="none"/>' % (x, y)
                   for y in (34, 41.5) for x in (25, 32, 39))
    return (rrect(18, 16, 28, 32, 4.5, F, ' stroke="none"') +
            '<g fill="#1A4FD0" stroke="none">' + rrect(22.5, 20.5, 19, 7.5, 2, None) + keys + '</g>')


def g_picture():
    return (rrect(16, 19, 32, 26, 4, "none", ' stroke-width="3.6"') +
            '<circle cx="25" cy="27.5" r="2.9" stroke="none"/>' +
            '<path d="M 19.5 41.5 L 28 33.5 L 32 37 L 38.5 29.5 L 44.5 36.5 L 44.5 41.5 Z" stroke="none"/>')


def g_users():
    return ('<circle cx="32" cy="25" r="7" stroke="none"/>'
            '<path d="M 18 46 C 18 38 24 35 32 35 C 40 35 46 38 46 46 Z" stroke="none"/>')


def g_archive():
    """A box with a lid and a label."""
    return (rrect(16, 18, 32, 9, 2.5, F, ' stroke="none"') +
            '<path d="M 18.5 29 L 45.5 29 L 45.5 43 A 3 3 0 0 1 42.5 46 L 21.5 46 A 3 3 0 0 1 18.5 43 Z" stroke="none"/>' +
            '<g fill="#B06600" stroke="#B06600">' + line([(28, 34.5), (36, 34.5)], 3.2) + '</g>')


APPS = {
    # name: (hue, glyph, aliases)
    "system-file-manager": ("ion", g_files, ["pcmanfm-qt", "file-manager", "org.xfce.thunar", "folder-manager"]),
    "nuke-terminal": ("graphite", g_terminal, ["utilities-terminal", "qterminal", "terminal", "org.gnome.Terminal", "xterm"]),
    "accessories-text-editor": ("amber", g_editor, ["text-editor", "gvim", "vim", "org.gnome.TextEditor", "featherpad"]),
    "system-software-install": ("green", g_store, ["system-software-update", "software-store", "nuke-software"]),
    "nuke-settings": ("slate", g_gear, ["preferences-system", "lxqt-config", "systemsettings", "preferences-desktop",
                                        "org.gnome.Settings", "applications-system"]),
    "multimedia-volume-control": ("violet", g_mixer, ["pavucontrol", "pavucontrol-qt", "audio-mixer"]),
    "nuke-weather": ("sky", g_weather, []),
    "nuke-screenshot": ("red", g_screenshot, ["applets-screenshooter", "org.gnome.Screenshot"]),
    "nuke-clock": ("indigo", g_clock, ["preferences-system-time", "org.gnome.clocks"]),
    "nuke-calendar": ("red", g_calendar, ["office-calendar", "x-office-calendar", "org.gnome.Calendar"]),
    "nuke-notes": ("violet", g_notes, ["org.gnome.Notes"]),
    "nuke-update-notifier": ("green", g_updates, []),
    "accessories-calculator": ("ion", g_calculator, ["qalculate-qt", "qalculate", "calc", "org.gnome.Calculator"]),
    "lximage-qt": ("sky", g_picture, ["multimedia-photo-viewer", "eog", "org.gnome.eog"]),
    "lxqt-archiver": ("amber", g_archive, ["file-roller", "ark", "utilities-file-archiver", "org.gnome.FileRoller"]),
    "system-users": ("sky", g_users, ["preferences-system-users", "preferences-desktop-user"]),
    "kvantum": ("violet", g_brush, ["kvantummanager"]),
    "lxqt-about": ("sky", g_info, ["help-about", "dialog-information"]),
    "nuke-system-monitor": ("green", g_monitor_pulse, ["utilities-system-monitor", "system-monitor", "qps"]),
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
    "applications-all": ("indigo", g_grid, []),
    "applications-other": ("slate", g_more, []),
    # message boxes and notifications (Qt asks the icon theme for these)
    "dialog-warning": ("amber", g_warning, ["data-warning"]),
    "dialog-error": ("red", g_error, ["data-error"]),
    "dialog-question": ("indigo", g_question, ["data-question"]),
    # the installer's window (Calamares asks for "calamares")
    "calamares": ("ion", g_install, ["system-installer", "drive-harddisk-install"]),
}

# The Configuration Center (lxqt-config modules), Displays, Wi-Fi, Network.
SETTINGS = {
    "preferences-desktop-theme": ("violet", g_palette, ["preferences-desktop-color", "lxqt-config-appearance"]),
    "preferences-desktop-display": ("ion", g_display, ["video-display", "lxqt-config-monitor", "nuke-displays"]),
    "network-wireless": ("ion", g_wifi, ["nuke-wifi", "preferences-system-network-wireless", "nm-tray"]),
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



# --------------------------------------------------------------- folders --

FOLDER_BACK = ("#2A63E0", "#123FA8")
FOLDER_FRONT = ("#62A0FF", "#1F6BFF")


def folder(emblem=None):
    """Ion Blue folder: a darker back sheet with a tab, a sheet of paper
    showing, a lighter front sheet with a highlight along its top edge, a
    soft shadow; places carry a white emblem on the front."""
    defs = (lin("back", *FOLDER_BACK) + lin("front", *FOLDER_FRONT) +
            lin("paper", "#FFFFFF", "#D5DCE8") + lin("gloss", F, F, o1=0.22, o2=0))
    back = ("M 6 17 C 6 14.2 7.8 12.5 10.5 12.5 L 23.5 12.5 C 25.3 12.5 26.4 13.2 27.5 14.6 "
            "L 29.6 17.3 L 53.5 17.3 C 56.2 17.3 58 19 58 21.8 L 58 48 L 6 48 Z")
    front = squircle(6, 23, 52, 33, 5)
    body = (
        '<path d="%s" fill="#000000" opacity="0.10" transform="translate(0 3)"/>' % squircle(5, 23, 54, 34, 6) +
        '<path d="%s" fill="#000000" opacity="0.18" transform="translate(0 1.4)"/>' % front +
        '<path d="%s" fill="url(#back)"/>' % back +
        rrect(10, 19.5, 44, 22, 2, "url(#paper)") +
        '<path d="%s" fill="url(#front)"/>' % front +
        '<path d="%s" fill="url(#gloss)"/>' % squircle(6.5, 23.5, 51, 14, 4.6) +
        rrect(9, 23.4, 46, 1.2, 0.6, "#FFFFFF", ' opacity="0.55"'))
    if emblem:
        body += '<g transform="translate(32 40) scale(0.62) translate(-32 -32)">%s</g>' % shaded(emblem(), 1.6, 0.25)
    return doc(64, body, defs)


def e_home():
    return ('<path d="M 32 15 L 49 29.5 L 45 29.5 L 45 47 L 36.5 47 L 36.5 37 L 27.5 37 L 27.5 47 '
            'L 19 47 L 19 29.5 L 15 29.5 Z" stroke="none"/>')


def e_desktop():
    return (rrect(14, 17, 36, 24, 4, F, ' stroke="none"') + rrect(27, 41, 10, 4, 1, F, ' stroke="none"') +
            rrect(21, 44.5, 22, 3.6, 1.8, F, ' stroke="none"'))


def e_documents():
    return ('<path d="M 19 14 L 37 14 L 46 23 L 46 50 L 19 50 Z" stroke="none"/>' +
            '<g fill="%s" stroke="%s">%s</g>' % ("#1F6BFF", "#1F6BFF",
                line([(24, 30), (41, 30)], 3) + line([(24, 36.5), (41, 36.5)], 3) + line([(24, 43), (35, 43)], 3)))


def e_download():
    return (line([(32, 13), (32, 36)], 5.5) + line([(22, 27), (32, 37), (42, 27)], 5.5) +
            rrect(15, 43, 34, 6, 3, F, ' stroke="none"'))


def e_music():
    return g_play_note()


def e_pictures():
    return ('<circle cx="40" cy="22" r="5.5" stroke="none"/>' +
            '<path d="M 13 48 L 26 30 L 34 40 L 39 34 L 51 48 Z" stroke="none"/>')


def e_videos():
    return (rrect(13, 18, 38, 28, 6, F, ' stroke="none"') +
            '<path d="M 28 25 L 39.5 32 L 28 39 Z" fill="#1F6BFF" stroke="none"/>')


def e_templates():
    out = ""
    for x0, y0, x1, y1 in ((19, 15, 45, 15), (45, 15, 45, 49), (45, 49, 19, 49), (19, 49, 19, 15)):
        out += line([(x0, y0), (x1, y1)], 4)
    return out + line([(26, 26), (38, 26)], 4) + line([(26, 34), (38, 34)], 4)


def e_public():
    return ('<circle cx="24" cy="22" r="6" stroke="none"/><circle cx="41" cy="24" r="5" stroke="none"/>' +
            '<path d="M 12 46 C 12 36 17 31 24 31 C 31 31 36 36 36 46 Z" stroke="none"/>' +
            '<path d="M 38 46 C 38 40 37 36 35 34 C 36.5 33 38.5 32.5 41 32.5 C 47 32.5 51 36.5 51 46 Z" stroke="none"/>')


def e_remote():
    return g_network()


def e_projects():
    return g_code()


def trash(full=False):
    defs = lin("bin", "#5C6578", "#2C313B") + lin("lid", "#7A8496", "#4A5263") + lin("sh", F, F, o1=0.25, o2=0)
    body = ('<path d="M 15 22 L 49 22 L 46 56 C 45.8 58 44.5 59 42.5 59 L 21.5 59 C 19.5 59 18.2 58 18 56 Z" '
            'fill="#000000" opacity="0.18" transform="translate(0 1.6)"/>' +
            '<path d="M 15 22 L 49 22 L 46 56 C 45.8 58 44.5 59 42.5 59 L 21.5 59 C 19.5 59 18.2 58 18 56 Z" fill="url(#bin)"/>' +
            '<path d="M 16 22 L 48 22 L 47 33 L 17 33 Z" fill="url(#sh)"/>')
    for x in (25, 32, 39):
        body += rrect(x - 1.5, 28, 3, 24, 1.5, "#FFFFFF", ' opacity="0.22"')
    if full:
        body += ('<path d="M 19 21 L 23 10 L 33 13 L 30 21 Z" fill="#E8ECF4"/>'
                 '<path d="M 31 21 L 37 8 L 46 12 L 42 21 Z" fill="#9FE6FF"/>'
                 '<path d="M 26 21 L 31 14 L 40 17 L 38 21 Z" fill="#FFFFFF"/>')
    body += (rrect(11, 17, 42, 7, 3.5, "url(#lid)") + rrect(26, 13, 12, 5, 2, "url(#lid)") +
             rrect(12, 17.5, 40, 1.2, 0.6, "#FFFFFF", ' opacity="0.45"'))
    return doc(64, body, defs)


def device(kind):
    """Devices: graphite hardware shapes with an Ion Blue light."""
    defs = lin("dev", "#5C6578", "#252A33") + lin("sh", F, F, o1=0.25, o2=0) + lin("scr", "#3D82FF", "#0A2BD6")
    shadow = lambda d: '<path d="%s" fill="#000000" opacity="0.2" transform="translate(0 1.6)"/>' % d
    if kind == "computer":
        sc = squircle(6, 9, 52, 36, 5)
        body = (shadow(sc) + '<path d="%s" fill="url(#dev)"/>' % sc + rrect(10, 13, 44, 28, 2.5, "url(#scr)") +
                '<path d="M 10 30 C 22 22 36 34 54 20 L 54 41 L 10 41 Z" fill="#FFFFFF" opacity="0.12"/>' +
                '<path d="M 26 45 L 38 45 L 40 53 L 24 53 Z" fill="#4A5263"/>' + rrect(18, 52, 28, 5, 2.5, "url(#dev)"))
    elif kind == "harddisk":
        sc = squircle(6, 18, 52, 30, 6)
        body = (shadow(sc) + '<path d="%s" fill="url(#dev)"/>' % sc +
                '<path d="%s" fill="url(#sh)"/>' % squircle(7, 19, 50, 12, 5) +
                rrect(12, 38, 24, 3, 1.5, "#15181F", ' opacity="0.6"') +
                '<circle cx="48" cy="39.5" r="2.6" fill="#3D82FF"/>')
    elif kind == "usb":
        body = (shadow(squircle(18, 22, 28, 36, 6)) + rrect(23, 6, 18, 18, 2, "#C9CFDA") +
                rrect(27, 11, 3.5, 4, 0.8, "#4A5263") + rrect(33.5, 11, 3.5, 4, 0.8, "#4A5263") +
                '<path d="%s" fill="url(#dev)"/>' % squircle(18, 22, 28, 36, 6) +
                '<path d="%s" fill="url(#sh)"/>' % squircle(19, 23, 26, 12, 5) +
                '<circle cx="32" cy="48" r="2.6" fill="#3D82FF"/>')
    elif kind == "floppy":
        sc = squircle(9, 9, 46, 46, 5)
        body = (shadow(sc) + '<path d="%s" fill="url(#dev)"/>' % sc + rrect(20, 9, 24, 15, 1.5, "#C9CFDA") +
                rrect(35, 12, 5, 9, 1, "#4A5263") + rrect(16, 32, 32, 21, 2, "#E8ECF4") +
                rrect(20, 38, 24, 2.4, 1.2, "#1F6BFF") + rrect(20, 44, 18, 2.4, 1.2, "#9AA3B2"))
    else:  # optical
        defs += ('<radialGradient id="disc" cx="0.35" cy="0.3" r="0.8"><stop offset="0" stop-color="#FFFFFF"/>'
                 '<stop offset="0.5" stop-color="#C9D6F2"/><stop offset="1" stop-color="#8FA6D8"/></radialGradient>')
        body = ('<circle cx="32" cy="33.6" r="25" fill="#000000" opacity="0.2"/>'
                '<circle cx="32" cy="32" r="25" fill="url(#disc)"/>'
                '<path d="M 32 7 A 25 25 0 0 1 54 20 L 32 32 Z" fill="#9FE6FF" opacity="0.35"/>'
                '<circle cx="32" cy="32" r="8" fill="#5C6578"/><circle cx="32" cy="32" r="3.5" fill="#1C1F26"/>')
    return doc(64, body, defs)


def e_clock():
    return ('<circle cx="32" cy="32" r="16" fill="none" stroke-width="5"/>' +
            line([(32, 23), (32, 32), (39, 36)], 4.6))


def e_star():
    pts = []
    for i in range(10):
        a = math.radians(-90 + i * 36)
        r = 17 if i % 2 == 0 else 7.5
        pts.append((32 + r * math.cos(a), 33 + r * math.sin(a)))
    return poly(pts)


PLACES = {
    "folder": (None, ["folder-open", "inode-directory", "folder-blue", "folder-new", "folder-drag-accept"]),
    "user-home": (e_home, ["folder-home", "user-home-open"]),
    "user-desktop": (e_desktop, ["folder-desktop"]),
    "folder-documents": (e_documents, ["folder-text", "folder-documents-open"]),
    "folder-download": (e_download, ["folder-downloads"]),
    "folder-music": (e_music, ["folder-sound"]),
    "folder-pictures": (e_pictures, ["folder-images", "folder-image"]),
    "folder-videos": (e_videos, ["folder-video"]),
    "folder-templates": (e_templates, []),
    "folder-publicshare": (e_public, ["folder-public"]),
    "folder-remote": (e_remote, ["folder-network", "network-workgroup", "network-server"]),
    "folder-development": (e_projects, ["folder-projects", "folder-code"]),
    "folder-recent": (e_clock, ["document-open-recent", "folder-documents-recent"]),
    "folder-favorites": (e_star, ["user-bookmarks", "bookmarks", "folder-bookmark"]),
}

DEVICES = {
    "computer": ("computer", ["computer-laptop", "system"]),
    "drive-harddisk": ("harddisk", ["drive-harddisk-system", "drive-harddisk-root", "drive-harddisk-usb",
                                    "drive-removable-media-harddisk"]),
    "drive-removable-media": ("usb", ["drive-removable-media-usb", "media-removable", "drive-removable-media-usb-pendrive",
                                      "media-flash"]),
    "media-floppy": ("floppy", []),
    "drive-optical": ("optical", ["media-optical", "media-optical-cd", "media-optical-dvd"]),
}


# ------------------------------------------------------------- file types --


def page(colour, glyph):
    """A Frost page with a folded corner, a coloured type band at its foot
    and the type's glyph in that colour."""
    pg = ("M 17.5 6 L 39 6 L 51 18 L 51 54 C 51 56.5 49.5 58 47 58 L 17.5 58 C 15 58 13 56.5 13 54 "
          "L 13 10 C 13 7.5 15 6 17.5 6 Z")
    band = "M 13 45 L 51 45 L 51 54 C 51 56.5 49.5 58 47 58 L 17.5 58 C 15 58 13 56.5 13 54 Z"
    defs = lin("pg", "#FBFCFE", "#D9E0EB") + lin("bd", colour, colour, o1=1, o2=1) + lin("bs", F, F, o1=0.30, o2=0)
    body = ('<path d="%s" fill="#000000" opacity="0.20" transform="translate(0 1.6)"/>' % pg +
            '<path d="%s" fill="url(#pg)"/>' % pg +
            '<path d="%s" fill="url(#bd)"/>' % band +
            '<path d="M 13 45 L 51 45 L 51 50 L 13 50 Z" fill="url(#bs)"/>' +
            '<path d="M 39 6 L 39 15 C 39 16.8 40.2 18 42 18 L 51 18 Z" fill="#AEB8CA"/>' +
            '<g fill="%s" stroke="%s" transform="translate(32 28.5) scale(0.56) translate(-32 -32)">%s</g>' % (colour, colour, glyph()))
    return doc(64, body, defs)


def m_text():
    return "".join(line([(16, y), (48 if y < 42 else 36, y)], 5) for y in (18, 28, 38, 48))


def m_unknown():
    return (arc(32, 25, 10, 180, 405, 6) + line([(32, 34), (32, 39)], 6) + '<circle cx="32" cy="49" r="3.8" stroke="none"/>')


def m_braces():
    return ('<path d="M 25 14 C 18 14 19 21 19 26 C 19 30 16 32 13 32 C 16 32 19 34 19 38 C 19 43 18 50 25 50" '
            'fill="none" stroke-width="5" stroke-linecap="round"/>'
            '<path d="M 39 14 C 46 14 45 21 45 26 C 45 30 48 32 51 32 C 48 32 45 34 45 38 C 45 43 46 50 39 50" '
            'fill="none" stroke-width="5" stroke-linecap="round"/>')


def m_zip():
    """A zipper: alternating teeth down the middle and a pull tab."""
    out = ""
    for i, y in enumerate(range(8, 36, 5)):
        out += rrect(27 if i % 2 else 32, y, 5, 3.4, 1, None, ' stroke="none"')
    return out + rrect(24, 38, 16, 16, 4, "none", ' stroke-width="5"')


def m_grid():
    out = rrect(12, 12, 40, 40, 5, "none", ' stroke-width="5"')
    return out + line([(12, 25), (52, 25)], 4) + line([(12, 38), (52, 38)], 4) + line([(26, 12), (26, 52)], 4)


def m_bars():
    return (rrect(14, 34, 9, 18, 2, None, ' stroke="none"') + rrect(27.5, 22, 9, 30, 2, None, ' stroke="none"') +
            rrect(41, 12, 9, 40, 2, None, ' stroke="none"'))


def m_doc():
    return (rrect(12, 12, 40, 8, 3, None, ' stroke="none"') +
            "".join(line([(14, y), (50 if y < 46 else 38, y)], 5) for y in (30, 40, 50)))


def m_play():
    return poly([(20, 12), (50, 32), (20, 52)])


def m_disc():
    return ('<circle cx="32" cy="32" r="21" fill="none" stroke-width="6"/>'
            '<circle cx="32" cy="32" r="6" stroke="none"/>')


def m_font():
    return poly([(27, 10), (37, 10), (52, 54), (43, 54), (39.5, 43), (24.5, 43), (21, 54), (12, 54)]) + \
        '<path d="M 27 35 L 37 35 L 32 19 Z" fill="#FBFCFE" stroke="none"/>'


def m_html():
    return line([(24, 16), (10, 32), (24, 48)], 6) + line([(40, 16), (54, 32), (40, 48)], 6)


def m_image():
    return ('<circle cx="42" cy="20" r="7" stroke="none"/>'
            '<path d="M 8 54 L 26 28 L 37 42 L 44 34 L 56 54 Z" stroke="none"/>')


def m_desktop_entry():
    return "".join(rrect(x, y, 18, 18, 5, None, ' stroke="none"') for x in (11, 35) for y in (11, 35))


MIMES = {
    # name: (colour, glyph, aliases)
    "text-x-generic": ("#5C6578", m_text, ["text-plain", "text-x-log", "text-x-readme", "text-x-changelog",
                                           "text-x-markdown", "text-markdown", "application-x-trash"]),
    "text-x-script": ("#139455", g_code, ["application-x-shellscript", "text-x-python", "text-x-python3",
                                          "text-x-csrc", "text-x-chdr", "text-x-c++src", "text-x-c++hdr",
                                          "text-x-makefile", "text-x-cmake", "application-x-perl",
                                          "text-x-javascript", "application-javascript", "text-x-rust",
                                          "text-x-go", "text-x-java", "application-x-ruby", "text-x-patch"]),
    "text-html": ("#E07A00", m_html, ["application-xhtml+xml", "text-xml", "application-xml", "text-css"]),
    "application-json": ("#3F37D6", m_braces, ["application-x-yaml", "text-x-yaml", "application-toml",
                                                "text-x-toml", "application-x-ini", "text-x-ini"]),
    "image-x-generic": ("#2F6BEA", m_image, ["image-png", "image-jpeg", "image-gif", "image-webp", "image-bmp",
                                              "image-svg+xml", "image-tiff", "image-x-icon", "image-avif"]),
    "audio-x-generic": ("#6A3FE0", g_play_note, ["audio-mpeg", "audio-x-wav", "audio-flac", "audio-ogg",
                                                  "audio-x-vorbis+ogg", "audio-mp4", "audio-x-mp3", "audio-aac",
                                                  "audio-x-flac"]),
    "video-x-generic": ("#C9303A", m_play, ["video-mp4", "video-x-matroska", "video-webm", "video-quicktime",
                                             "video-x-msvideo", "video-mpeg", "video-ogg"]),
    "application-pdf": ("#E5484D", m_doc, ["application-x-pdf", "x-office-document-template"]),
    "package-x-generic": ("#E08600", m_zip, ["application-x-archive", "application-zip", "application-x-tar",
                                             "application-x-compressed-tar", "application-x-xz-compressed-tar",
                                             "application-x-bzip-compressed-tar", "application-x-zstd-compressed-tar",
                                             "application-gzip", "application-x-xz", "application-x-bzip",
                                             "application-zstd", "application-x-7z-compressed", "application-x-rar",
                                             "application-vnd.rar", "application-x-deb",
                                             "application-vnd.debian.binary-package", "application-x-rpm",
                                             "application-x-lzma", "application-x-lz4", "application-x-cpio"]),
    "application-x-executable": ("#4A5263", g_gear, ["application-x-sharedlib", "application-octet-stream",
                                                     "application-x-object", "application-x-pie-executable",
                                                     "application-x-appimage", "application-x-msdownload",
                                                     "application-x-elf"]),
    "application-x-desktop": ("#1F6BFF", m_desktop_entry, ["application-x-flatpakref", "application-vnd.flatpak.ref"]),
    "x-office-document": ("#1F6BFF", m_doc, ["application-vnd.oasis.opendocument.text", "application-msword",
                                             "application-vnd.openxmlformats-officedocument.wordprocessingml.document",
                                             "application-rtf", "text-rtf"]),
    "x-office-spreadsheet": ("#139455", m_grid, ["application-vnd.oasis.opendocument.spreadsheet", "text-csv",
                                                 "application-vnd.ms-excel",
                                                 "application-vnd.openxmlformats-officedocument.spreadsheetml.sheet"]),
    "x-office-presentation": ("#E07A00", m_bars, ["application-vnd.oasis.opendocument.presentation",
                                                  "application-vnd.ms-powerpoint",
                                                  "application-vnd.openxmlformats-officedocument.presentationml.presentation"]),
    "application-x-cd-image": ("#4A5263", m_disc, ["application-x-iso9660-image", "application-x-raw-disk-image",
                                                   "application-x-cd-image-iso"]),
    "font-x-generic": ("#3F37D6", m_font, ["font-ttf", "font-otf", "application-x-font-ttf", "font-woff2"]),
    "unknown": ("#5C6578", m_unknown, ["application-x-generic"]),
}


def gen_places():
    for name, (emblem, aliases) in PLACES.items():
        write("scalable/places", name, folder(emblem), aliases)
    write("scalable/places", "user-trash", trash(False), ["trash-empty", "user-trash-empty"])
    write("scalable/places", "user-trash-full", trash(True), ["trash-full"])
    for name, (kind, aliases) in DEVICES.items():
        write("scalable/devices", name, device(kind), aliases)


def gen_mimes():
    for name, (colour, glyph, aliases) in MIMES.items():
        write("scalable/mimetypes", name, page(colour, glyph), aliases)



# ------------------------------------------------------------ tray/status --

FROST = "#E8ECF4"


def sym(body):
    """A flat Frost status icon on the 16-unit grid, drawn at 75 % (12 units)
    and centred, so it reads light next to the dock's app tiles."""
    return doc(16, '<g transform="translate(2 2) scale(0.75)" fill="%s" stroke="%s">%s</g>' % (FROST, FROST, body))


DIM = ' opacity="0.32"'


def s_speaker():
    return '<path d="M 1.5 5.5 L 4.5 5.5 L 8.5 2 L 8.5 14 L 4.5 10.5 L 1.5 10.5 Z" stroke="none"/>'


def s_wave(r, on=True):
    return '<g%s>%s</g>' % ("" if on else DIM, arc(8.5, 8, r, 300, 420, 1.5))


def s_volume(level):
    if level == "muted":
        return s_speaker() + line([(10.5, 5.5), (15, 10.5)], 1.6) + line([(15, 5.5), (10.5, 10.5)], 1.6)
    k = {"low": 1, "medium": 2, "high": 3}[level]
    return s_speaker() + s_wave(2.6, k >= 1) + s_wave(4.6, k >= 2) + s_wave(6.6, k >= 3)


def s_bell(off=False):
    b = ('<path d="M 8 1.5 C 5 1.5 3.8 3.8 3.8 6.2 L 3.8 9.3 L 2.2 11.8 L 13.8 11.8 L 12.2 9.3 L 12.2 6.2 '
         'C 12.2 3.8 11 1.5 8 1.5 Z" stroke="none"/><path d="M 6.2 12.8 A 1.8 1.8 0 0 0 9.8 12.8 Z" stroke="none"/>')
    if off:
        return '<g%s>%s</g>' % (DIM, b) + line([(2, 2), (14, 14)], 1.6)
    return b


def s_updates():
    """Two arrows around a circle, as on the System Updates tile."""
    return (arc(8, 8, 5.4, 200, 325, 1.7) + arc(8, 8, 5.4, 20, 145, 1.7) +
            poly([(15.1, 3.4), (14.5, 8.2), (10.6, 5.4)]) + poly([(0.9, 12.6), (1.5, 7.8), (5.4, 10.6)]))


def s_wifi(k):
    """k = number of lit arcs, 0-3 (plus the dot); None = offline."""
    out = '<circle cx="8" cy="13" r="1.6" stroke="none"%s/>' % ("" if k else DIM)
    for i, r in enumerate((4.2, 7.4, 10.6)):
        lit = k is not None and k > i
        out += '<g%s>%s</g>' % ("" if lit else DIM, arc(8, 13.6, r, 225, 315, 1.7))
    if k is None:
        out += line([(10.5, 9.5), (14.5, 13.5)], 1.5) + line([(14.5, 9.5), (10.5, 13.5)], 1.5)
    return out


def s_wired(off=False):
    g = (rrect(5.5, 1.5, 5, 4, 1, None, ' stroke="none"') + rrect(1, 10.5, 5, 4, 1, None, ' stroke="none"') +
         rrect(10, 10.5, 5, 4, 1, None, ' stroke="none"') +
         '<path d="M 8 5.5 L 8 8 M 3.5 10.5 L 3.5 8 L 12.5 8 L 12.5 10.5" fill="none" stroke-width="1.3"/>')
    if off:
        return '<g%s>%s</g>' % (DIM, g) + line([(1.5, 1.5), (14.5, 14.5)], 1.6)
    return g


def s_bang(x):
    """A small exclamation mark at x (connected, but no route / limited)."""
    return rrect(x - 0.9, 8.6, 1.8, 3.6, 0.9, None, ' stroke="none"') + '<circle cx="%s" cy="14" r="1" stroke="none"/>' % n(x)


def s_wired_partial(lit_top, bang=False):
    """The wired glyph with only the upper box lit (connecting) or with the
    right box replaced by "!" (no route to the internet)."""
    top = rrect(5.5, 1.5, 5, 4, 1, None, ' stroke="none"')
    left = rrect(1, 10.5, 5, 4, 1, None, ' stroke="none"')
    right = rrect(10, 10.5, 5, 4, 1, None, ' stroke="none"')
    links = '<path d="M 8 5.5 L 8 8 M 3.5 10.5 L 3.5 8 L 12.5 8 L 12.5 10.5" fill="none" stroke-width="1.3"/>'
    if bang:
        links = '<path d="M 8 5.5 L 8 8 M 3.5 10.5 L 3.5 8 L 8 8" fill="none" stroke-width="1.3"/>'
        return top + left + links + s_bang(12.5)
    return top + '<g%s>%s%s%s</g>' % (DIM, left, right, links) if lit_top else ""


def s_battery(level, charging=False):
    frac = {"full": 1.0, "good": 0.7, "low": 0.35, "caution": 0.18, "empty": 0.0}[level]
    # body drawn upright (a phone-style battery), the cap on top
    out = (rrect(4, 2.5, 8, 12.5, 1.6, "none", ' stroke-width="1.3"') + rrect(6, 0.8, 4, 1.7, 0.6, None, ' stroke="none"'))
    if frac > 0:
        h = 10 * frac
        col = "#E5484D" if level in ("caution", "low") and not charging else FROST
        out += rrect(5.6, 13.4 - h, 4.8, h, 0.8, col, ' stroke="none"')
    if charging:
        out += '<path d="M 8.9 4.2 L 5.6 9.2 L 7.8 9.2 L 7.1 12.8 L 10.4 7.8 L 8.2 7.8 Z" fill="#1C1F26" stroke="#E8ECF4" stroke-width="0.6"/>'
    return out


STATUS = {}


def _st(name, body, aliases=()):
    taken = set(STATUS) | {a for _, al in STATUS.values() for a in al}
    clash = taken & ({name} | set(aliases))
    assert not clash, "status icon name defined twice: %s" % sorted(clash)
    STATUS[name] = (body, list(aliases))


for lv in ("high", "medium", "low", "muted"):
    _st("audio-volume-" + lv, lambda lv=lv: s_volume(lv),
        ["audio-volume-%s-panel" % lv, "audio-volume-%s-symbolic" % lv] + (["audio-volume-off"] if lv == "muted" else []))
_st("notifications", lambda: s_bell(), ["notification", "notifications-symbolic", "notification-symbolic",
                                         "preferences-system-notifications-symbolic"])
_st("notifications-disabled", lambda: s_bell(True), ["notifications-disabled-symbolic", "notification-disabled"])
for k, nm in enumerate(("none", "weak", "ok", "good", "excellent")):
    _st("network-wireless-signal-" + nm, lambda k=k: s_wifi(min(k, 3) if k else 0),
        ["network-wireless-signal-%s-symbolic" % nm,
         "network-wireless-signal-%s-secure" % nm, "network-wireless-signal-%s-secure-symbolic" % nm,
         "network-wireless-connected-%s" % ("00", "25", "50", "75", "100")[k],
         "network-wireless-connected-%s-symbolic" % ("00", "25", "50", "75", "100")[k],
         # NetworkManager-applet spellings (other applets, and the Papirus panel set)
         "nm-signal-%s" % ("00", "25", "50", "75", "100")[k],
         "nm-signal-%s-secure" % ("00", "25", "50", "75", "100")[k]] +
        (["network-wireless-acquiring", "network-wireless-acquiring-symbolic"] if k == 1 else []) +
        (["network-wireless-hotspot", "network-wireless-hotspot-symbolic",
          "network-wireless-encrypted", "network-wireless-encrypted-symbolic"] if k == 4 else []))
_st("software-update-available", lambda: s_updates(), ["software-update-available-symbolic"])
_st("network-wireless-offline", lambda: s_wifi(None), ["network-wireless-disconnected", "network-wireless-offline-symbolic",
                                                       "network-wireless-disabled", "network-wireless-disconnected-symbolic",
                                                       "network-wireless-disabled-symbolic",
                                                       "network-wireless-hardware-disabled",
                                                       "network-wireless-hardware-disabled-symbolic"])
_st("network-wireless-no-route", lambda: s_wifi(0) + s_bang(14), ["network-wireless-no-route-symbolic"])
_st("network-vpn", lambda: (rrect(3, 7, 10, 7.5, 1.6, None, ' stroke="none"') +
                             '<path d="M 5.2 7.5 L 5.2 5.5 A 2.8 2.8 0 0 1 10.8 5.5 L 10.8 7.5" fill="none" stroke-width="1.5"/>'),
    ["network-vpn-symbolic", "nm-vpn-active-lock", "nm-vpn-standalone-lock", "network-vpn-acquiring",
     "network-vpn-acquiring-symbolic"])
_st("network-wired", lambda: s_wired(), ["network-wired-symbolic", "network-wired-activated", "network-transmit-receive",
                                          "network-idle", "network-transmit-receive-symbolic", "network-idle-symbolic",
                                          "network-transmit", "network-receive", "network-transmit-symbolic",
                                          "network-receive-symbolic",
                                          # NetworkManager-applet spellings (other applets, the Papirus panel set;
                                          # the pass-8 grey tile was nm-tray's bundled fallback, not these)
                                          "nm-device-wired", "nm-device-wired-secure", "nm-device-wired-autoip"])
_st("network-wired-acquiring", lambda: s_wired_partial(True),
    ["network-wired-acquiring-symbolic"] +
    ["nm-stage%02d-connecting%02d" % (st, fr) for st in (1, 2, 3) for fr in range(1, 12)] +
    ["nm-vpn-connecting%02d" % fr for fr in range(1, 15)])
_st("network-wired-no-route", lambda: s_wired_partial(False, bang=True), ["network-wired-no-route-symbolic"])
_st("network-offline", lambda: s_wired(True), ["network-wired-disconnected", "network-wired-offline",
                                               "network-offline-symbolic", "network-error", "network-error-symbolic",
                                               "network-wired-disconnected-symbolic", "network-wired-offline-symbolic",
                                               "nm-no-connection"])
for lv in ("full", "good", "low", "caution", "empty"):
    _st("battery-" + lv, lambda lv=lv: s_battery(lv), ["battery-%s-symbolic" % lv])
    _st("battery-%s-charging" % lv, lambda lv=lv: s_battery(lv, True),
        ["battery-charging-%s" % lv, "battery-%s-charging-symbolic" % lv] + (["battery-charging"] if lv == "good" else []))
_st("battery-missing", lambda: '<g%s>%s</g>' % (DIM, s_battery("empty")) + line([(2, 2), (14, 14)], 1.6),
    ["battery-missing-symbolic"])


def gen_status():
    for name, (body, aliases) in STATUS.items():
        write("symbolic/status", name, sym(body()), aliases)


# --------------------------------------------------------------- weather --


def w_defs():
    return (lin("sun", "#FFD86B", "#FF9F1A") + lin("moon", "#D5DCFF", "#A3B1F5") + lin("cloud", "#E6ECF7", "#A3B3D0") +
            lin("dark", "#B4C0D6", "#71809F") + lin("rain", "#7DB8FF", "#1F6BFF") + lin("bolt", "#FFE07A", "#FFA61A"))


def w_sun(cx, cy, r, rays=range(0, 360, 45)):
    out = '<circle cx="%s" cy="%s" r="%s" fill="url(#sun)"/>' % (n(cx), n(cy), n(r))
    if rays:
        pts = "".join(line([(cx + r * 1.42 * math.cos(math.radians(a)), cy + r * 1.42 * math.sin(math.radians(a))),
                            (cx + r * 1.85 * math.cos(math.radians(a)), cy + r * 1.85 * math.sin(math.radians(a)))], r * 0.27)
                      for a in rays)
        out = '<g stroke="#FFB833">%s</g>' % pts + out
    return out


def w_moon(x, y, k):
    return ('<path transform="translate(%s %s) scale(%s)" fill="url(#moon)" '
            'd="M 5 -19 A 20 20 0 1 0 19 8 A 16 16 0 0 1 5 -19 Z"/>' % (n(x), n(y), n(k)))


def w_cloud(x=0, y=0, k=1.0, fill="cloud"):
    return ('<g transform="translate(%s %s) scale(%s)"><path d="%s" fill="#0B1230" opacity="0.14" transform="translate(0 1.6)"/>'
            '<path d="%s" fill="url(#%s)"/></g>' % (n(x), n(y), n(k), CLOUD, CLOUD, fill))


def w_drops(xs, y, length=7.5, w=3.4):
    """Slanted rain strokes; solid, as a gradient on a line has no box in Qt."""
    return '<g stroke="#4B93FF">%s</g>' % "".join(
        line([(x, y + dy), (x - length * 0.36, y + dy + length)], w) for x, dy in xs)


def w_flakes(pts, r=3.6):
    return '<g stroke="#8FC1FF">%s</g>' % "".join(
        line([(x - r * math.cos(math.radians(a)), y - r * math.sin(math.radians(a))),
              (x + r * math.cos(math.radians(a)), y + r * math.sin(math.radians(a)))], 1.9)
        for x, y in pts for a in (30, 90, 150))


def w_bars():
    return '<g stroke="#93A5C6">%s</g>' % (line([(13, 50), (40, 50)], 3.6) + line([(47, 50), (52, 50)], 3.6) +
                                           line([(19, 57), (24, 57)], 3.6) + line([(31, 57), (47, 57)], 3.6))


BACK = w_cloud(19, -1, 0.72, "dark")      # a second, darker cloud behind
WET = [(22, 0), (33, 3), (44, 0)]
WEATHER = {
    "weather-clear": (lambda: w_sun(32, 32, 14), []),
    "weather-clear-night": (lambda: w_moon(31, 33, 1.12), []),
    "weather-few-clouds": (lambda: w_sun(41, 22, 10.5, range(-180, 90, 45)) + w_cloud(-2, 13, 0.88), []),
    "weather-few-clouds-night": (lambda: w_moon(41, 23, 0.82) + w_cloud(-2, 13, 0.88), []),
    "weather-overcast": (lambda: BACK + w_cloud(-2, 10, 0.94), ["weather-clouds", "weather-clouds-night"]),
    "weather-fog": (lambda: w_cloud(3, -5, 0.9), []),
    "weather-showers-scattered": (lambda: w_cloud(0, -7, 1) + w_drops([(26, 0), (40, 0)], 47), []),
    "weather-showers": (lambda: w_cloud(0, -9, 1, "dark") + w_drops(WET, 44, 10, 3.8), []),
    "weather-freezing-rain": (lambda: w_cloud(0, -9, 1, "dark") + w_drops([(22, 0), (45, 0)], 45, 10) +
                              w_flakes([(32, 51)], 4.4), ["weather-snow-rain"]),
    "weather-snow": (lambda: w_cloud(0, -9, 1) + w_flakes([(20, 46), (32, 52), (44, 46)], 4.4), []),
    "weather-storm": (lambda: w_cloud(0, -9, 1, "dark") + w_drops([(19, 0), (48, 0)], 44, 9) +
                      '<path d="M 35 33 L 24.5 47 L 31.5 47 L 28.5 59 L 41 43 L 33.5 43 L 38.5 33 Z" fill="url(#bolt)"/>', []),
}


def gen_weather():
    for name, (body, aliases) in WEATHER.items():
        text = body() + (w_bars() if name == "weather-fog" else "")
        defs = "".join(g + "</linearGradient>" for g in w_defs().split("</linearGradient>")[:-1]
                       if "url(#%s)" % g.split('"')[1] in text)
        write("scalable/status", name, doc(64, text, defs), aliases)


# ------------------------------------------------------------------ main --


def gen_apps():
    for name, (hue, glyph, aliases) in APPS.items():
        write("scalable/apps", name, tile(hue, glyph()), aliases)


def gen_settings():
    for name, (hue, glyph, aliases) in SETTINGS.items():
        write("scalable/apps", name, tile(hue, glyph()), aliases)


GENERATORS = {"apps": gen_apps, "settings": gen_settings, "places": gen_places, "mimes": gen_mimes,
              "status": gen_status, "weather": gen_weather}
GROUPS = ("apps", "settings", "places", "mimes", "status", "weather")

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
    ("Status", "scalable/status", 64, 16, 512),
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
