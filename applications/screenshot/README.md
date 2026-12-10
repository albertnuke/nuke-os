# Nuke Screenshot

Takes a picture of the whole screen, a part of it or one window, at once or
after a few seconds, then saves it to `Pictures/Screenshots` or copies it.

| Keys | |
|---|---|
| Print | whole screen |
| Shift+Print | part of the screen: drag a rectangle, Esc cancels |
| Alt+Print | list of windows to choose from |

The keys are in `branding/labwc/rc.xml`. From a script:
`nuke-screenshot --mode screen --save` saves the picture and prints its path;
`--delay 5` waits first.

On Wayland the picture comes from [grim](https://gitlab.freedesktop.org/emersion/grim),
which is in the image for this. A part of the screen is cut from a still
picture, so what you see while dragging is what you get. Windows are offered
only if the compositor has the protocols for it (`ext-foreign-toplevel-list`,
`ext-image-copy-capture`). Nothing is uploaded anywhere, and only the user can
read the saved files. After **Copy** the
program stays, without a window, until something else is copied: on Wayland
the clipboard lives in the program that filled it.

Qt 6 Quick on the design kit (`applications/nuke-ui`). Built by
`build/scripts/blfs/98-apps.sh`. MIT; `protocol/` holds a copy of a
wayland-protocols file under its own licence, installed in
`/usr/share/licenses/nuke-screenshot`.

## Development

Build as `applications/weather/README.md` shows; `-D NUKE_SCREENSHOT_TESTS=ON`
adds `tst_capture`. On X11 Qt takes the picture,
without grim and without single windows.
