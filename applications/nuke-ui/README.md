# Nuke.Ui

The Nuke design kit as a QML module. Tokens, controls and app conventions are
described in [branding/design-kit.md](../../branding/design-kit.md).

- `tokens.json`: every colour, size and duration. After a change run
  `python3 make-tokens.py`, which rewrites `qml/Theme.qml`,
  `widgets/nuketokens.h` and the tables in the document.
- `qml/`: the controls, on Qt Quick Templates (no Qt Quick Controls style is
  loaded). `src/`: the theme choice and the icon lookup.
- `icons/`: one-colour glyphs for names the icon theme does not have.
- `gallery/`: `nuke-ui-gallery [--theme dark|light] [--scroll start|end]`, a
  development tool that is never installed.

```sh
cmake -S applications/nuke-ui -B <build dir> -G Ninja -D NUKE_UI_GALLERY=ON
cmake --build <build dir>
<build dir>/gallery/nuke-ui-gallery --theme light
```

`-D NUKE_UI_TESTS=ON` adds `tst_links`.

Installed as `/usr/lib/qt6/qml/Nuke/Ui` by `build/scripts/blfs/98-apps.sh`.
Qt 6.5 or later: Gui, Qml, Quick, and at run time the SVG icon engine (qtsvg).
`QT_LOGGING_RULES="nuke.ui.icons.debug=true"` prints where each icon came
from. MIT.
