#!/usr/bin/env python3
"""GRUB theme pixmaps for Nuke OS: 9-slice pieces (nw n ne w c e sw s se).

  python3 branding/grub/nuke/make-pixmaps.py   (rewrites branding/grub/nuke/pixmaps/)

Original work for Nuke OS, MIT. Each shape is drawn once as a whole and every
piece is the same drawing seen through its own viewBox, so corners, edges and
gradients meet exactly when GRUB stretches the edges and the centre.
pieces.txt lists "name width height" for the build (95-branding.sh renders
each SVG to PNG at that size with nuke-svg2png). SVG Tiny only.

  select_*             the selected entry: an Ion Blue pill (8 px corners, a
                       slightly lighter top, a faint light rim), 38 px tall
                       like theme.txt's item_height
  menu_*               the menu: a Graphite glass card, 18 px corners, a thin
                       light edge (the dock/launcher radius)
  progress_bar_*       the time-out track: a 6 px Ion Deep pill
  progress_highlight_* its fill: an Ion Blue pill
"""
from pathlib import Path

OUT = Path(__file__).resolve().parent / "pixmaps"


def n(v):
    return ("%.3f" % v).rstrip("0").rstrip(".")


def slices(W, H, r):
    """(name, x, y, w, h) of the nine pieces; edges and centre are 2 units."""
    m = 2
    cx, cy = W / 2 - m / 2, H / 2 - m / 2
    return [("nw", 0, 0, r, r), ("n", cx, 0, m, r), ("ne", W - r, 0, r, r),
            ("w", 0, cy, r, m), ("c", cx, cy, m, m), ("e", W - r, cy, r, m),
            ("sw", 0, H - r, r, r), ("s", cx, H - r, m, r), ("se", W - r, H - r, r, r)]


def shape(prefix, W, H, r, body, defs, stretch_h=None):
    """Write the nine pieces. stretch_h: the pixel height GRUB is expected to
    stretch w/c/e to (rendered at that height so a vertical gradient keeps
    its look); otherwise they are rendered 1 px tall."""
    rows = []
    for name, x, y, w, h in slices(W, H, r):
        if name in ("w", "c", "e") and stretch_h:
            # the full middle band (r .. H-r), so its gradient matches
            y, h = r, H - 2 * r
        svg = ('<svg xmlns="http://www.w3.org/2000/svg" version="1.2" baseProfile="tiny" '
               'width="%s" height="%s" viewBox="%s %s %s %s" preserveAspectRatio="none">'
               '<defs>%s</defs>%s</svg>\n') % (n(w), n(h), n(x), n(y), n(w), n(h), defs, body)
        (OUT / ("%s_%s.svg" % (prefix, name))).write_text(svg)
        pw = int(round(w)) if name not in ("n", "c", "s") else 1
        ph = int(round(h)) if name not in ("w", "c", "e") else (int(round(h)) if stretch_h else 1)
        rows.append("%s_%s %d %d" % (prefix, name, pw, ph))
    return rows


def rr(x, y, w, h, r, extra):
    return '<rect x="%s" y="%s" width="%s" height="%s" rx="%s" ry="%s" %s/>' % (
        n(x), n(y), n(w), n(h), n(r), n(r), extra)


def grad(gid, stops):
    return ('<linearGradient id="%s" x1="0" y1="0" x2="0" y2="1">%s</linearGradient>' % (
        gid, "".join('<stop offset="%s" stop-color="%s" stop-opacity="%s"/>' % (n(o), c, n(a))
                     for o, c, a in stops)))


def main():
    OUT.mkdir(exist_ok=True)
    for old in OUT.glob("*.svg"):
        old.unlink()
    rows = []

    # Selected entry: 38 px tall (item_height), 8 px corners.
    W, H, r = 40, 38, 8
    defs = (grad("sel", [(0, "#3D82FF", 1), (1, "#1F6BFF", 1)]) +
            grad("rim", [(0, "#FFFFFF", 0.42), (1, "#FFFFFF", 0.10)]))
    body = (rr(0, 0, W, H, r, 'fill="url(#sel)"') +
            rr(0.5, 0.5, W - 1, H - 1, r - 0.5, 'fill="none" stroke="url(#rim)" stroke-width="1"'))
    rows += shape("select", W, H, r, body, defs, stretch_h=True)

    # Menu card: Graphite glass, 18 px corners, a thin light edge.
    W, H, r = 60, 60, 18
    defs = grad("edge", [(0, "#FFFFFF", 0.16), (1, "#FFFFFF", 0.06)])
    body = (rr(0, 0, W, H, r, 'fill="#0E121C" fill-opacity="0.72"') +
            rr(0.5, 0.5, W - 1, H - 1, r - 0.5, 'fill="none" stroke="url(#edge)" stroke-width="1"'))
    rows += shape("menu", W, H, r, body, defs)

    # Time-out bar: a 6 px pill, track and fill.
    W, H, r = 12, 6, 3
    rows += shape("progress_bar", W, H, r, rr(0, 0, W, H, r, 'fill="#FFFFFF" fill-opacity="0.16"'), "")
    rows += shape("progress_highlight", W, H, r, rr(0, 0, W, H, r, 'fill="#3D82FF"'), "")

    (OUT / "pieces.txt").write_text("\n".join(rows) + "\n")
    print("make-pixmaps: %d pieces in %s" % (len(rows), OUT))


if __name__ == "__main__":
    main()
