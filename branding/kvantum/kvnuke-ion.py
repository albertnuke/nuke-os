#!/usr/bin/env python3
"""KvNuke "Ion" widgets: the Ion radius scale and colours for Kvantum.

KvNuke is KvAdaptaDark recoloured (kvnuke-colors.sed, kvnuke-ion.sed); its
widget shapes keep KvAdaptaDark's small corners. This script appends Nuke OS's
own SVG elements (ids "ion-*", original work, MIT) to KvNuke.svg and points the
kvconfig sections of the controls the Ion look cares about at them:

  push buttons, combo boxes   8 px corners, Slate; Ion Blue when on/pressed
  text fields                 8 px corners, Abyss; an Ion Blue edge when focused
  list/tree selection, menus  an Ion Blue pill (8 px); a soft tile on hover
  tabs                        the current tab an Ion Blue pill
  progress bars, sliders      round ends; the filled part Ion Blue
  slider handle               a white knob with an Ion Blue ring
  scroll bar handles          thin round pills, Ion Blue while dragged
  scroll-area frames          one quiet Seam line, focused or not (no accent
                              frame around a whole file view)
  window size grip            not drawn (an empty element; the grip still
                              resizes): no dotted triangle in dialogs' corners
  keyboard focus              a thin solid Ion Hover ring instead of dots; on
                              push buttons it is the button's own 8 px edge
                              with a Frost keyline inside it (FOCUS_FRAME,
                              FOCUS_CONTRAST below)

Kvantum draws a frame from nine pieces, "<element>-<state>-<part>" (part:
top, bottom, left, right, topleft, topright, bottomleft, bottomright), and
the inside from "<element>-<state>"; states are normal, focused (hover),
pressed, toggled and disabled.

Corner size (Kvantum 1.1.9, style/rendering.cpp Style::renderFrame): the
pieces are drawn into boxes as thick as the section's frame.top/left/...
(KvAdaptaDark: 2-4 px), so an 8 px arc is squeezed to 2-4 px (:387-395).
Only an "expanded" frame gets corners of min(width, height,
frame.expansion) / 2 (:337-368), and a frame is expanded only when the
widget is no taller than frame.expansion (pills: thin bars) or when the SVG
also has "expand-<element>-<state>" (inside) and its "-<part>" pieces
(:281-291, :318-328; renderInterior :797-808 then leaves the inside to the
frame). So the 8 px elements below are emitted a second time under the
"expand-" name, with frame.expansion 16: 16 / 2 = 8 px corners drawn 1:1,
while the frame widths, and so every widget's padding, stay KvAdaptaDark's.
Where Kvantum itself caps the expansion for a cramped widget
(LIMITED_EXPANSION 14, Kvantum.cpp:68) the corners become 7 px.

  kvnuke-ion.py THEME_DIR      (edits THEME_DIR/KvNuke.svg and KvNuke.kvconfig)
Run by branding/tools/nuke-ion-extras.sh from the branding build step.
"""
import re
import sys
from pathlib import Path

R = 8          # the radius every piece is drawn for (SVG units = px at 1:1)
STATES = ("normal", "focused", "pressed", "toggled", "disabled")
CLEAR = None   # a state that draws nothing (an invisible box keeps its size)

# element -> state -> (fill, border); border None = no edge line
ELEMENTS = {
    "ion-button": {
        "normal": ("#2C313B", "#3A404C"), "focused": ("#343A46", "#4A5263"),
        "pressed": ("#1A56D6", "#1A56D6"), "toggled": ("#1F6BFF", "#1F6BFF"),
        "disabled": ("#22262D", "#2C313B")},
    "ion-field": {
        "normal": ("#15181F", "#343A46"), "focused": ("#15181F", "#1F6BFF"),
        "pressed": ("#15181F", "#1F6BFF"), "toggled": ("#15181F", "#1F6BFF"),
        "disabled": ("#191C22", "#2A2E37")},
    "ion-select": {   # list/tree items and menu items
        "normal": CLEAR, "focused": ("#2A303B", None),
        "pressed": ("#1F6BFF", None), "toggled": ("#1F6BFF", None),
        "disabled": CLEAR},
    "ion-tab": {
        "normal": CLEAR, "focused": ("#2A303B", None),
        "pressed": ("#1A56D6", None), "toggled": ("#1F6BFF", None),
        "disabled": CLEAR},
    "ion-groove": {   # progress and slider tracks; "toggled" = the filled part
        "normal": ("#2C313B", None), "focused": ("#343A46", None),
        "pressed": ("#343A46", None), "toggled": ("#1F6BFF", None),
        "disabled": ("#22262D", None)},
    "ion-fill": {     # progress bar contents
        "normal": ("#1F6BFF", None), "focused": ("#3D82FF", None),
        "pressed": ("#3D82FF", None), "toggled": ("#1F6BFF", None),
        "disabled": ("#3A404C", None)},
    "ion-thumb": {    # scroll bar handles
        "normal": ("#3A404C", None), "focused": ("#4A5263", None),
        "pressed": ("#1F6BFF", None), "toggled": ("#1F6BFF", None),
        "disabled": ("#2C313B", None)},
    "ion-frame": {    # scroll areas and plain frames: never an accent edge
        "normal": ("none", "#2C313B"), "focused": ("none", "#2C313B"),
        "pressed": ("none", "#2C313B"), "toggled": ("none", "#2C313B"),
        "disabled": ("none", "#262A31")},
    # (the keyboard focus ring, "ion-focus", has no states: focus_ring())
}

# 8 px elements that also get "expand-" copies (see the docstring). The pill
# elements (groove, fill, thumb) need none: their bars are thinner than
# PILL, so Kvantum already expands them to fully round ends.
EXPANDED = ("ion-button", "ion-field", "ion-select", "ion-tab")

# kvconfig section -> keys. Only sections KvAdaptaDark already has are edited
# (a new, incomplete section would lose the defaults the theme relies on).
PILL = "64"   # expansion large enough for fully round ends on thin bars
SECTIONS = {
    "PanelButtonCommand": {"frame.element": "ion-button", "interior.element": "ion-button",
                           "frame.expansion": "16", "text.press.color": "#FFFFFF",
                           "text.toggle.color": "#FFFFFF", "focusFrame": "true"},
    "ComboBox": {"frame.element": "ion-button", "interior.element": "ion-button",
                 "frame.expansion": "16", "text.press.color": "#FFFFFF",
                 "text.toggle.color": "#FFFFFF", "focusFrame": "false"},
    "LineEdit": {"frame.element": "ion-field", "interior.element": "ion-field",
                 "frame.expansion": "16"},
    "ItemView": {"frame.element": "ion-select", "interior.element": "ion-select",
                 "frame.expansion": "16", "text.press.color": "#FFFFFF",
                 "text.toggle.color": "#FFFFFF"},
    "MenuItem": {"frame.element": "ion-select", "interior.element": "ion-select",
                 "frame.expansion": "16", "text.focus.color": "#FFFFFF",
                 "text.press.color": "#FFFFFF"},
    "Tab": {"frame.element": "ion-tab", "interior.element": "ion-tab",
            "frame.expansion": "16", "text.toggle.color": "#FFFFFF",
            "text.press.color": "#FFFFFF", "focusFrame": "false"},
    "Progressbar": {"frame.element": "ion-groove", "interior.element": "ion-groove",
                    "frame.expansion": PILL},
    "ProgressbarContents": {"frame.element": "ion-fill", "interior.element": "ion-fill",
                            "frame.expansion": PILL},
    "Slider": {"frame.element": "ion-groove", "interior.element": "ion-groove",
               "frame.expansion": PILL, "focusFrame": "false"},
    "SliderCursor": {"interior": "true", "interior.element": "ion-knob", "frame": "false"},
    "ScrollbarSlider": {"frame.element": "ion-thumb", "interior.element": "ion-thumb",
                        "frame.expansion": PILL},
    "GenericFrame": {"frame.element": "ion-frame", "interior": "false",
                     "frame.expansion": "24"},
    "Focus": {"frame": "true", "frame.element": "ion-focus", "interior": "false",
              "frame.expansion": "16"},
    # CE_SizeGrip draws only "<indicator.element>-<state>" (Kvantum.cpp
    # :9593-9634): KvAdaptaDark's "resize-grip" is the dotted triangle in the
    # bottom-right corner of every dialog and of pcmanfm-qt's status bar.
    # "ion-grip-*" are empty boxes, so nothing is drawn; the QSizeGrip
    # widget is still there and still resizes the window.
    "SizeGrip": {"indicator.element": "ion-grip"},
    # FOCUS_FRAME: the other sections that inherit PanelButtonCommand's
    # focusFrame and read it keep their focus rect as before
    "PanelButtonTool": {"focusFrame": "false"},  # also ToolbarButton (ThemeConfig.cpp:151-152)
    "CheckBox": {"focusFrame": "false"},
    "RadioButton": {"focusFrame": "false"},
    "GroupBox": {"focusFrame": "false"},         # via GenericFrame
}

# FOCUS_FRAME: a push button with keyboard focus. Without focusFrame,
# CE_PushButtonBevel draws the Focus element with drawFocusRect() around
# the label (labelRect + 2 px, since frame.expansion > 0), and
# drawFocusRect() forces expansion 0 and at most 2 px pieces
# (Kvantum.cpp:10256-10272, :1654-1664): a square 1 px rectangle 3 px inside
# the rounded button (0.2.1 preview, p6-focus.png: x 352-435, y 581-604
# inside the Reset button's 349-438 x 578-607). With focusFrame=true the
# same code draws "<frame.element>-focus" over the whole button with the
# button's own frame spec instead; renderFrame finds no state in
# "ion-button-focus" and expands it (8 px corners) because
# "expand-ion-button-focus" and its pieces exist (rendering.cpp:238-312).
# So the ring is the button's 1 px edge in FOCUS, on every state, drawn
# after the bevel. focusFrame is inherited (ThemeConfig.cpp:102-122,
# :164-165), so every section that reads it is pinned in main().
FOCUS_FRAME_READERS = {  # section -> focusFrame it must resolve to
    "PanelButtonCommand": "true",  # CE_PushButtonBevel :10260
    "PanelButtonTool": "false",    # PE_PanelButtonTool :2790 (and ToolbarButton)
    "CheckBox": "false", "RadioButton": "false",  # CE_CheckBox/RadioButton :6627
    "Tab": "false",                # CE_TabBarTabShape/Label :7251, :7523
    "ComboBox": "false",           # CC_ComboBox :11938
    "Slider": "false",             # CC_Slider :12477
    "GroupBox": "false",           # CC_GroupBox :13016
}

FOCUS = "#3D82FF"  # Ion Hover: the keyboard focus ring (was #3A6FD8, not a palette colour)
# FOCUS_CONTRAST: Kvantum draws the one "ion-button-focus" element over a
# push button in every state (normal, hover, pressed, toggled), so a single
# line colour cannot stand out from both the Graphite window and the Ion Blue
# fills (pass 7: #3D82FF was 1.74:1 on pressed #1A56D6, 1.27:1 on toggled
# #1F6BFF). The ring is two lines: FOCUS on the button's edge, which stands
# out from the window around the button, and a Frost keyline just inside it,
# which stands out from every fill. Both must reach WCAG 3:1 (checked in
# main()).
FOCUS_KEYLINE = "#E8ECF4"  # Frost
WINDOW = "#1C1F26"         # Graphite: what is around a button (kvnuke-ion.sed window.color)
MIN_CONTRAST = 3.0

KNOB = {  # slider handle: state -> (fill, ring)
    "normal": ("#FFFFFF", "#1F6BFF"), "focused": ("#FFFFFF", "#3D82FF"),
    "pressed": ("#E8ECF4", "#1A56D6"), "toggled": ("#FFFFFF", "#1F6BFF"),
    "disabled": ("#6B7280", "#4A5263"),
}


def f(v):
    return ("%.3f" % v).rstrip("0").rstrip(".")


# PIECE_BOUNDS: Kvantum draws a piece with QSvgRenderer::render(painter, id,
# box) (rendering.cpp:143, corners :616-660), which maps the element's
# boundsOnElement() onto the box. QtSvg takes a stroked path's bounds from
# its stroke outline with square caps, so a 1 px stroked corner arc reached
# 0.5 px past its 8 px box: the piece measured 8.5 px and was drawn at 8/8.5,
# leaving its inner pixel column and row about half covered. That was the
# square "seam" inside every push-button corner in the 0.2.1 preview
# (#242831 = Slate fill at ~53 % over the window; the corner pixel ~28 %).
# So pieces use fills only, all inside the box (checked in svg_elements()).


def pieces(name, state, spec, x0, y0, keyline=None):
    """SVG for one state of a frame element: nine pieces plus the interior,
    laid out in a row from (x0, y0). Each piece's box is fixed by an invisible
    rectangle, and everything drawn inside is a fill within that box, so its
    bounds are exactly the box (PIECE_BOUNDS). keyline: an optional second
    1 px line in that colour just inside the edge (the focus ring's light
    inner line, FOCUS_FRAME)."""
    out = []

    def box(pid, x, y, inner):
        out.append('<g id="%s"><rect x="%s" y="%s" width="%d" height="%d" fill="#000000" fill-opacity="0"/>%s</g>'
                   % (pid, f(x), f(y), R, R, inner))

    def ring(cx, cy, sx, sy, ex, ey, ro, colour):
        # a filled 1 px quarter ring between radius ro-1 and ro, not a
        # stroke: see PIECE_BOUNDS
        ri = ro - 1
        return ('<path d="M %s %s A %s %s 0 0 1 %s %s L %s %s A %s %s 0 0 0 %s %s Z" fill="%s"/>' % (
            f(cx + sx * ro), f(cy + sy * ro), f(ro), f(ro), f(cx + ex * ro), f(cy + ey * ro),
            f(cx + ex * ri), f(cy + ey * ri), f(ri), f(ri), f(cx + sx * ri), f(cy + sy * ri), colour))

    fill, edge = spec if spec else ("none", None)
    fa = '' if fill == "none" else ' fill="%s"' % fill
    base = "%s-%s" % (name, state)
    x = x0
    # corners: a quarter disc of the fill and a quarter ring of the edge
    for part in ("topleft", "topright", "bottomright", "bottomleft"):
        # centre of the arc, and its start/end, for each corner
        cx, cy = {"topleft": (x + R, y0 + R), "topright": (x, y0 + R),
                  "bottomright": (x, y0), "bottomleft": (x + R, y0)}[part]
        sx, sy, ex, ey = {
            "topleft": (-1, 0, 0, -1), "topright": (0, -1, 1, 0),
            "bottomright": (1, 0, 0, 1), "bottomleft": (0, 1, -1, 0)}[part]
        inner = ""
        if fa:
            inner += '<path d="M %s %s L %s %s A %d %d 0 0 1 %s %s Z"%s/>' % (
                f(cx), f(cy), f(cx + sx * R), f(cy + sy * R), R, R,
                f(cx + ex * R), f(cy + ey * R), fa)
        if edge:
            inner += ring(cx, cy, sx, sy, ex, ey, R, edge)
        if keyline:
            inner += ring(cx, cy, sx, sy, ex, ey, R - 1, keyline)
        box("%s-%s" % (base, part), x, y0, inner)
        x += R + 2
    for part in ("top", "bottom", "left", "right"):
        inner = ""
        if fa:
            inner += '<rect x="%s" y="%s" width="%d" height="%d"%s/>' % (f(x), f(y0), R, R, fa)
        for colour, d in ((edge, 0), (keyline, 1)):
            if not colour:
                continue
            ln = {"top": (x, y0 + d, R, 1), "bottom": (x, y0 + R - 1 - d, R, 1),
                  "left": (x + d, y0, 1, R), "right": (x + R - 1 - d, y0, 1, R)}[part]
            inner += '<rect x="%s" y="%s" width="%d" height="%d" fill="%s"/>' % (
                f(ln[0]), f(ln[1]), ln[2], ln[3], colour)
        box("%s-%s" % (base, part), x, y0, inner)
        x += R + 2
    inner = '<rect x="%s" y="%s" width="%d" height="%d"%s/>' % (f(x), f(y0), R, R, fa) if fa else ""
    box(base, x, y0, inner)
    return out


def focus_ring(x0, y0):
    """The keyboard focus ring. PE_FrameFocusRect draws the Focus section's
    element with no state ("ion-focus-<part>"), expansion 0 and the frame
    capped at 2 px (Kvantum.cpp:3059-3071), so each piece is filled
    edge to edge: a solid ring as thick as Focus' frame (1 px)."""
    out, x = [], x0
    for part in ("topleft", "topright", "bottomright", "bottomleft", "top", "bottom", "left", "right"):
        out.append('<g id="ion-focus-%s"><rect x="%d" y="%d" width="4" height="4" fill="%s"/></g>'
                   % (part, x, y0, FOCUS))
        x += 6
    return out


# KvAdaptaDark's own focused scroll-area frame, "common-focused" (a 1.5 px
# accent line; the blue frame around pcmanfm-qt's file view in the 0.2.1
# preview): its accent becomes Seam, so no process, state or fallback can
# draw an accent frame around a view.
COMMON_FOCUSED = re.compile(r'(<g id="common-focused-(?:left|topleft)"[^>]*>)(.*?)(</g>)', re.S)


def quiet_common_focused(svg):
    n = 0

    def sub(m):
        nonlocal n
        body, k = re.subn(r"fill:#1f6bff", "fill:#2c313b", m.group(2), flags=re.I)
        n += k
        return m.group(1) + body + m.group(3)
    svg = COMMON_FOCUSED.sub(sub, svg)
    if n != 2:
        sys.exit("kvnuke-ion: expected 2 accent fills in common-focused-{left,topleft}, found %d" % n)
    return svg


def knob(state, x0, y0):
    fill, ring = KNOB[state]
    s = 20
    return ('<g id="ion-knob-%s"><rect x="%d" y="%d" width="%d" height="%d" fill="#000000" fill-opacity="0"/>'
            '<circle cx="%s" cy="%s" r="8.5" fill="%s" stroke="%s" stroke-width="2.5"/></g>'
            % (state, x0, y0, s, s, f(x0 + s / 2), f(y0 + s / 2), fill, ring))


def svg_elements():
    out = ['<!-- Nuke OS "Ion" widget elements (kvnuke-ion.py; original work, MIT) -->',
           '<g id="nuke-ion-elements">']
    y = 20000  # far below KvAdaptaDark's drawing
    for name, states in ELEMENTS.items():
        for prefix in ("", "expand-") if name in EXPANDED else ("",):
            for st in STATES:
                p = pieces(prefix + name, st, states[st], 0, y)
                if any("stroke" in s for s in p):  # PIECE_BOUNDS
                    sys.exit("kvnuke-ion: %s-%s: frame pieces must not use strokes" % (prefix + name, st))
                out += p
                y += R + 4
    # FOCUS_FRAME: "ion-button-focus", no fill, its 1 px edge in FOCUS and a
    # 1 px FOCUS_KEYLINE inside it; the same 8 px geometry as ion-button, so
    # it lies exactly on the button's edge
    for prefix in ("", "expand-"):
        p = pieces(prefix + "ion-button", "focus", ("none", FOCUS), 0, y, keyline=FOCUS_KEYLINE)
        if any("stroke" in s for s in p):
            sys.exit("kvnuke-ion: %sion-button-focus: frame pieces must not use strokes" % prefix)
        out += p
        y += R + 4
    for st in STATES:
        out.append(knob(st, 0, y))
        y += 24
    for st in STATES:  # the size grip: nothing visible (SECTIONS "SizeGrip")
        out.append('<g id="ion-grip-%s"><rect x="0" y="%d" width="12" height="12" '
                   'fill="#000000" fill-opacity="0"/></g>' % (st, y))
        y += 16
    out += focus_ring(0, y)
    out.append('</g>')
    return "\n".join(out) + "\n"


# Only Ion colours may survive the recolouring (kvnuke-colors.sed): any
# colour with HSV saturation >= 0.15 and value >= 0.15 (greys and white are
# below that) must have an Ion hue, 210-232 degrees (the Ion blues and the
# blue-tinted graphites sit at 215-229), or be one of the named exceptions.
# Anything else fails the build: KvAdaptaDark's cyan/teal (#00bcd4 is 187
# degrees, its blue-greys 195-200), the green "+" hover (#00c867, 151), the red
# "-" hover (#f44336, 4), the MDI traffic lights. Logo artwork is not part of
# KvNuke.
ION_HUE = (210, 232)
PALETTE_ALLOWED = {
    "#9fe6ff": "Halo",       # link.color (kvnuke-ion.sed)
    "#e5484d": "Flare Red",  # close buttons pressed / under the pointer
}
COLOUR = re.compile(r"#([0-9a-fA-F]{8}|[0-9a-fA-F]{6}|[0-9a-fA-F]{3})(?![0-9a-fA-F])"
                    r"|rgba?\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)")


def hue_family(hue):
    return ("red/orange" if hue < 45 or hue >= 330 else "yellow" if hue < 75 else
            "green" if hue < 160 else "cyan" if hue < ION_HUE[0] else "purple")


def off_palette(text):
    """Colours outside the Ion palette, as "#rrggbb (family)", sorted."""
    import colorsys
    found = set()
    for m in COLOUR.finditer(text):
        if m.group(1):
            h = m.group(1)
            h = "".join(c * 2 for c in h) if len(h) == 3 else h[:6]  # #rgb; #rrggbbaa
            c = "#" + h.lower()
        else:
            c = "#%02x%02x%02x" % tuple(min(int(m.group(i)), 255) for i in (2, 3, 4))
        hue, s, v = colorsys.rgb_to_hsv(*(int(c[i:i + 2], 16) / 255 for i in (1, 3, 5)))
        hue *= 360
        if s >= .15 and v >= .15 and not ION_HUE[0] <= hue <= ION_HUE[1] and c not in PALETTE_ALLOWED:
            found.add("%s (%s)" % (c, hue_family(hue)))
    return sorted(found)


def luminance(c):
    """WCAG 2 relative luminance of "#rrggbb"."""
    def lin(v):
        v /= 255
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = (lin(int(c[i:i + 2], 16)) for i in (1, 3, 5))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    la, lb = sorted((luminance(a), luminance(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


def focus_contrast_errors():
    """FOCUS_CONTRAST: the ring's outer line against the window around the
    button, its keyline against every push-button fill it is drawn on."""
    errs = []
    if contrast(FOCUS, WINDOW) < MIN_CONTRAST:
        errs.append("ring %s on window %s: %.2f" % (FOCUS, WINDOW, contrast(FOCUS, WINDOW)))
    for st, (fill, _) in ELEMENTS["ion-button"].items():
        if st == "disabled":  # a disabled button takes no focus
            continue
        if contrast(FOCUS_KEYLINE, fill) < MIN_CONTRAST:
            errs.append("keyline %s on %s fill %s: %.2f" % (FOCUS_KEYLINE, st, fill, contrast(FOCUS_KEYLINE, fill)))
    return errs


def set_keys(text, section, keys):
    """Set KEY=VALUE pairs in [section] of an INI text, keeping everything
    else. Returns None if there is no such section."""
    lines = text.split("\n")
    start = None
    for i, ln in enumerate(lines):
        if ln.strip() == "[%s]" % section:
            start = i
            break
    if start is None:
        return None
    end = len(lines)
    for j in range(start + 1, len(lines)):
        if re.match(r"\s*\[.*\]\s*$", lines[j]):
            end = j
            break
    todo = dict(keys)
    for j in range(start + 1, end):
        k = lines[j].split("=", 1)[0].strip()
        if k in todo:
            lines[j] = "%s=%s" % (k, todo.pop(k))
    ins = end
    while ins > start + 1 and lines[ins - 1].strip() == "":
        ins -= 1
    lines[ins:ins] = ["%s=%s" % kv for kv in todo.items()]
    return "\n".join(lines)


def resolve(text, section, key):
    """KEY of [section] as Kvantum reads it: the section's own value, else
    its "inherits" chain (ThemeConfig.cpp:102-122). None if unset."""
    secs, cur = {}, None
    for ln in text.split("\n"):
        m = re.match(r"\s*\[(.+)\]\s*$", ln)
        if m:
            cur = secs.setdefault(m.group(1), {})
        elif cur is not None and "=" in ln:
            k, v = ln.split("=", 1)
            cur[k.strip()] = v.strip()
    seen = []
    while section and section not in seen:
        if key in secs.get(section, {}):
            return secs[section][key]
        seen.append(section)
        section = secs.get(section, {}).get("inherits")
    return None


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    d = Path(sys.argv[1])
    svg, cfg = d / "KvNuke.svg", d / "KvNuke.kvconfig"
    s = svg.read_text()
    if 'id="nuke-ion-elements"' in s:
        sys.exit("kvnuke-ion: %s already has the Ion elements" % svg)
    cut = s.rstrip().rfind("</svg>")
    if cut < 0:
        sys.exit("kvnuke-ion: no </svg> in %s" % svg)
    s = quiet_common_focused(s[:cut]) + svg_elements() + s[cut:]
    c = cfg.read_text()
    done = {}
    for sec, keys in SECTIONS.items():
        if "interior.element" in keys and keys.get("interior") != "true" and sec != "SliderCursor":
            keys = dict(keys, frame="true", interior="true")
        n = set_keys(c, sec, keys)
        if n is None:
            print("kvnuke-ion: warning: no [%s] in %s, left alone" % (sec, cfg), file=sys.stderr)
            continue
        c, done[sec] = n, keys
    if "PanelButtonCommand" not in done:
        sys.exit("kvnuke-ion: %s has no [PanelButtonCommand]: not a Kvantum theme?" % cfg)
    # Every element the configuration now names must exist in the SVG.
    for sec, keys in done.items():
        for k in ("frame.element", "interior.element", "indicator.element"):
            el = keys.get(k)
            if not el:
                continue
            need = ["%s-normal" % el] if k != "frame.element" else \
                   ["%s-normal-%s" % (el, p) for p in ("top", "topleft", "bottomright")]
            if el in EXPANDED:
                need += ["expand-" + n for n in need]
                if keys.get("frame.expansion") != "%d" % (2 * R):
                    sys.exit("kvnuke-ion: [%s] needs frame.expansion=%d for %d px corners" % (sec, 2 * R, R))
            if sec == "Focus":  # drawn without a state (PE_FrameFocusRect)
                need = ["%s-%s" % (el, p) for p in ("top", "topleft", "bottomright")]
            for n in need:
                if 'id="%s"' % n not in s:
                    sys.exit("kvnuke-ion: [%s] %s names %s, which is not in the SVG" % (sec, k, n))
    # FOCUS_FRAME: each section Kvantum reads focusFrame from resolves as
    # intended (own key, else along "inherits"), and the push-button ring
    # exists, expanded and not
    for sec, want in FOCUS_FRAME_READERS.items():
        got = resolve(c, sec, "focusFrame")
        if (got or "false").lower() != want:
            sys.exit("kvnuke-ion: [%s] focusFrame resolves to %s, expected %s" % (sec, got, want))
    for n in ("ion-button-focus-top", "ion-button-focus-topleft", "expand-ion-button-focus",
              "expand-ion-button-focus-top", "expand-ion-button-focus-bottomright"):
        if 'id="%s"' % n not in s:
            sys.exit("kvnuke-ion: the push-button focus ring %s is not in the SVG" % n)
    errs = focus_contrast_errors()
    if errs:
        sys.exit("kvnuke-ion: the push-button focus ring is below %.0f:1 contrast: %s"
                 % (MIN_CONTRAST, "; ".join(errs)))
    for name, text in ((svg, s), (cfg, c)):
        left = off_palette(text)
        if left:
            sys.exit("kvnuke-ion: KvAdaptaDark colours outside the Ion palette left in %s: %s"
                     " (map them in kvnuke-colors.sed)" % (name, ", ".join(left)))
    svg.write_text(s)
    cfg.write_text(c)
    print("kvnuke-ion: %d sections set (%s), %d elements added" %
          (len(done), " ".join(done), s.count('id="ion-') + s.count('id="expand-ion-')))


if __name__ == "__main__":
    main()
