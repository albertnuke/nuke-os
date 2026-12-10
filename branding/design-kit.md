# Nuke design kit

How Nuke OS's own apps look and behave. The identity is the "Ion" palette of
[README.md](README.md); this page turns it into tokens, controls and
conventions an app can use directly.

| Part | Where |
|---|---|
| Tokens (the one source) | `applications/nuke-ui/tokens.json` |
| Generator and checks | `applications/nuke-ui/make-tokens.py` |
| QML module `Nuke.Ui` | `applications/nuke-ui/` |
| Colours for Qt Widgets apps | `applications/nuke-ui/widgets/nuketokens.h` (generated) |
| Gallery of everything | `nuke-ui-gallery` (built with `-D NUKE_UI_GALLERY=ON`, never installed) |
| Apps on the kit | `applications/`: `weather`, `welcome`, `system-monitor`, `settings`, `calendar`, `screenshot`, `clock`, `notes`, `update-notifier` |

The tables below are generated. To change a value, edit `tokens.json` and run
`python3 applications/nuke-ui/make-tokens.py`. CI
(`tests/build/design-kit-test.sh`) fails when a derived file is stale, a brand
colour differs from README.md, a colour misses its contrast, the logo's
Reactor Cyan appears in the kit, or an app on the kit has colour literals.

## Colours

Dark is the default, like the desktop. "Ion Light" keeps the same accent on
light neutral surfaces. Contrast is WCAG 2 and is given for the surface where
the colour is hardest to see. Text tokens keep 4.5:1 (AA), edges and data
colours 3:1.

<!-- tokens:colors -->
| Token | Brand name | Dark | Light | Use | Lowest contrast, dark | Lowest contrast, light |
| --- | --- | --- | --- | --- | --- | --- |
| `window` | Graphite | `#1C1F26` | `#F3F5F9` | window surface, header bar | – | – |
| `card` | Slate | `#252A33` | `#FFFFFF` | cards, secondary buttons, popups | – | – |
| `cardHover` | – | `#2C313B` | `#E9EDF5` | hovered row or secondary button | – | – |
| `field` | Abyss | `#15181F` | `#FFFFFF` | text fields, wells, tracks | – | – |
| `border` | Seam | `#343A46` | `#D3DAE6` | borders and separators | – | – |
| `text` | Frost | `#E8ECF4` | `#161A22` | text | 11.0 on cardHover | 14.9 on cardHover |
| `textMuted` | Mist | `#9AA3B2` | `#566072` | secondary text, quiet icons | 5.1 on cardHover | 5.4 on cardHover |
| `accent` | Ion Blue | `#1F6BFF` | `#1F6BFF` | the current thing: primary button, selection, focus ring, progress | 3.2 on card | 4.2 on window |
| `accentHover` | Ion Hover | `#3D82FF` | `#3D82FF` | accent while hovered | 4.0 on card | 3.3 on window |
| `accentPressed` | – | `#1A56D6` | `#1A56D6` | accent while pressed | – | – |
| `accentInk` | – | `#FFFFFF` | `#FFFFFF` | text and icons on the accent | 4.6 on accent | 4.6 on accent |
| `link` | Halo | `#9FE6FF` | `#1A56D6` | links, info icons, light accents | 9.5 on cardHover | 5.3 on cardHover |
| `danger` | Flare Red | `#E5484D` | `#E5484D` | error edges and tints (never body text) | 3.7 on card | 3.6 on window |
| `dangerText` | – | `#FF8A8E` | `#C2262E` | error text, destructive button label | 5.8 on cardHover | 5.0 on cardHover |
| `success` | – | `#3FD47F` | `#0F7A43` | done, connected | 6.8 on cardHover | 4.6 on cardHover |
| `warning` | – | `#FFC24D` | `#8A5300` | warnings, offline | 8.1 on cardHover | 5.4 on cardHover |
| `heroDayTop` | Ion Glow | `#1E4DFF` | `#1E4DFF` | hero card gradient, clear day (top) | – | – |
| `heroDayBottom` | Ion Field | `#0A2BD6` | `#0A2BD6` | hero card gradient, clear day (bottom) | – | – |
| `heroNightTop` | – | `#14309E` | `#14309E` | hero card gradient, night (top) | – | – |
| `heroNightBottom` | Ion Deep | `#04105E` | `#04105E` | hero card gradient, night (bottom) | – | – |
| `heroDullTop` | – | `#46587F` | `#46587F` | hero card gradient, overcast or wet (top) | – | – |
| `heroDullBottom` | – | `#273350` | `#273350` | hero card gradient, overcast or wet (bottom) | – | – |
| `heroInk` | – | `#FFFFFF` | `#FFFFFF` | text and icons on a hero card | 5.9 on heroDayTop | 5.9 on heroDayTop |
| `heroInkMuted` | – | `#DDE6FF` | `#DDE6FF` | secondary text on a hero card | 4.7 on heroDayTop | 4.7 on heroDayTop |
| `heroWarm` | – | `#FFC24D` | `#FFC24D` | a warm mark on a hero card, such as a second hand | 3.7 on heroDayTop | 3.7 on heroDayTop |
| `dataCold` | – | `#6CB2FF` | `#2F6BEA` | data: cold end of a range | 6.5 on card | 4.8 on card |
| `dataMild` | – | `#3FD47F` | `#139455` | data: middle of a range | 7.5 on card | 3.9 on card |
| `dataWarm` | – | `#FFC24D` | `#B87000` | data: warm | 9.0 on card | 3.9 on card |
| `dataHot` | – | `#FF6B70` | `#C9303A` | data: hot end of a range | 5.2 on card | 5.3 on card |
<!-- /tokens:colors -->

- One accent: Ion Blue marks the current thing (primary button, selected row,
  focus, progress) and nothing else.
- White on Ion Hover is 3.6:1, below AA for small text. It is the brand's hover
  colour and shows only under the pointer; at rest the label has 4.6:1.
- `danger` is for edges and tints. Write error text in `dangerText`.
- Never show state by colour alone: banners also have an icon and a title.

The user may pick another accent in Nuke Settings. Each is made to the same
measure as Ion Blue, so it works wherever `accent` is used:

<!-- tokens:accents -->
| Accent | Rest | Hover | Pressed | White on it | Lowest on a dark surface |
| --- | --- | --- | --- | --- | --- |
| Ion Blue | `#1F6BFF` | `#3D82FF` | `#1A56D6` | 4.6 | 3.2 |
| Indigo | `#6760F2` | `#7F79F4` | `#4C43F0` | 4.6 | 3.1 |
| Violet | `#9151EC` | `#A26BEF` | `#7A2CE8` | 4.6 | 3.2 |
| Orchid | `#C038C0` | `#CE56CE` | `#9F2E9F` | 4.6 | 3.1 |
| Rose | `#DF2261` | `#E65183` | `#BA1B50` | 4.6 | 3.1 |
| Ember | `#CD4911` | `#EC5413` | `#AA3D0E` | 4.6 | 3.1 |
| Green | `#0F864F` | `#119B5B` | `#0C6F41` | 4.6 | 3.1 |
<!-- /tokens:accents -->

**No colour literals in app sources.** Use `Theme.<token>` (QML) or
`NukeTokens::Dark::<token>` (Widgets), with `Qt.alpha(Theme.x, 0.1)` for a
tint. A colour that is missing belongs in `tokens.json`.

## Type

Inter; JetBrains Mono (`Theme.monoFamily`) for code and hex values.

<!-- tokens:type -->
| Token | Size | Weight | Use |
| --- | --- | --- | --- |
| `fontDisplay` | 72 px | 300 | one big number per window |
| `fontTitle` | 24 px | 600 | page or hero title |
| `fontHeading` | 16 px | 600 | section and card headings, header bar |
| `fontBody` | 14 px | 400 | everything else |
| `fontCaption` | 12 px | 400 | secondary details, footers |
<!-- /tokens:type -->

## Spacing, radii, motion

<!-- tokens:spacing -->
| Token | px | Use |
| --- | --- | --- |
| `spaceXs` | 4 | icon to label, tight stacks |
| `spaceS` | 8 | between controls in a row |
| `spaceM` | 12 | between cards, inside rows |
| `spaceL` | 16 | card padding, window margin |
| `spaceXl` | 24 | between sections, wide window margin |
| `spaceXxl` | 32 | around empty states |
<!-- /tokens:spacing -->

<!-- tokens:radii -->
| Token | px | Use |
| --- | --- | --- |
| `radiusControl` | 8 | buttons, fields, rows |
| `radiusCard` | 12 | cards, banners, popups |
| `radiusWindow` | 14 | window corners (drawn by labwc) |
| `radiusHero` | 18 | hero cards; dock and launcher on the desktop |
<!-- /tokens:radii -->

Durations in milliseconds:

<!-- tokens:motion -->
| Token | ms | Use |
| --- | --- | --- |
| `motionFast` | 90 | hover and press colour |
| `motionNormal` | 160 | switches, segments, popups |
| `motionSlow` | 260 | views and banners appearing |
<!-- /tokens:motion -->

**Reduced motion.** When the user asks for it (Nuke Settings, or
`NUKE_UI_REDUCED_MOTION=1`) every `motion*` token is 0, so animations that use
the tokens just end at once. An animation that loops must also check
`Theme.reducedMotion` and stand still.

**Elevation.** Surfaces are told apart by colour and a 1 px `border`, not by
shadow: window, then card, then hover. Only things that float over the window
(tool tips, popups) have a shadow (`Shadow`).

## Controls (`import Nuke.Ui`)

| Type | Use |
|---|---|
| `Theme` | the tokens; `Theme.dark`; `Theme.mode` = `"auto"`, `"dark"` or `"light"` |
| `AppWindow` | the window: 960×720, at least 420×600, `header:` and `footer:` |
| `PageView` | a view that fades and rises in when `current`; stack several, one is current |
| `BrandHero` | the Nuke OS banner: ion artwork, mark, wordmark, title and text; Welcome, About |
| `HeaderBar` | title, `subtitle`, optional back button, actions as children |
| `AppText` | text with `role:` `display`, `title`, `heading`, `body`, `caption`; `muted` |
| `AppIcon` | an icon by freedesktop name, `size`, `color` |
| `PushButton` | `variant:` `primary` (one per view), `secondary`, `flat`, `destructive`; `iconName` |
| `IconButton` | icon only; `text` is its tool tip and accessible name; `busy` |
| `ActionTile` | a card that is a button: icon, title, `subtitle`; `primary`, `checked`, `vertical` |
| `InputField`, `SearchField` | one-line text; `error`; search adds a clear button and `busy` |
| `EditArea` | text of many lines: an editor, or with `readOnly` a page (Markdown) |
| `CommandLine` | a terminal command to read and copy; the app never runs it |
| `KeyCaps` | shortcuts as key caps: `text: "Super+T, Ctrl+Alt+T"` |
| `Toggle` | a setting that applies at once |
| `SegmentedControl` | two to four exclusive choices (°C / °F) |
| `Card`, `Divider`, `SectionHeader` | group content; a heading above each card |
| `ListRow` | a clickable row: icon, title, `subtitle`, trailing items, `highlighted` |
| `Banner` | `kind:` `info`, `success`, `warning`, `error`, `offline`; optional action |
| `EmptyState` | the middle of an empty view; `error: true` when something failed |
| `Sheet` | a question or a short form over the window: `title`, `text`, fields, `actionText`, `destructive`, `iconName`, `iconColor` |
| `BusySpinner` | work of unknown length |
| `Links` | `open(link)`: the browser or mail program, for `https:` and `mailto:` only; never `Qt.openUrlExternally` |
| `Programs` | `has(name)`, `start(name, args)`: other programs; leave out what is not installed |
| `OsInfo` | `prettyName`, `version`, `value(key)` from os-release |
| `AttributionFooter` | where data comes from, as a link |
| `ThinScrollBar`, `Tip`, `FocusRing`, `Shadow` | parts for an app's own controls |

The theme is `Theme.mode` if the app sets it, else `NUKE_UI_THEME=dark|light`,
else the user's choice in Nuke Settings, else the desktop's colour scheme when
Qt knows it, else dark. The user's choices are in `~/.config/nukeos/ui.conf`:
`theme=dark|light|auto`, `accent=<name>` and `reducedMotion=true|false`. Open
apps follow a change at once. Only Nuke Settings writes them
(`Theme.preference`, `Theme.accentName`, `Theme.reducedMotion`).

**Icons.** `AppIcon` asks the icon theme first (Nuke, then Papirus-Dark), then
the app's own `fallback` file, then the kit's glyphs (`icons/*.svg`). Use
freedesktop names, with `-symbolic` for one-colour icons that take `color`.
`nuke:<glyph>` is a kit glyph with no freedesktop name (wind, pressure).
App icons are tiles drawn in `icons/make-icons.py` under the name of the
binary; the app also installs its SVG to `hicolor`, for other icon themes.

## App conventions

- **Window.** The title bar is labwc's. Below it: `HeaderBar` (what is shown,
  then its actions at the right), content with a 24 px margin (16 px when
  narrow) and at most about 1040 px wide. It must work at 420×600.
- **Buttons.** The primary action is at the right, "Cancel" to its left,
  destructive actions apart from both. Labels are verbs in sentence case
  ("Try again", "Remove"), not "OK".
- **Empty.** Say what belongs here and offer the one action that fills it.
- **Error.** Say what failed in plain words and offer "Try again". Keep what
  was already on screen and put a `Banner` above it; use a full `EmptyState`
  only when there is nothing to show. Never a blank window.
- **Offline.** Show saved data with an `offline` banner and "Last updated
  <time>".
- **Network.** Only requests the user would expect, each listed in
  `docs/PRIVACY.md`.
- **Keyboard.** Everything is reachable with Tab and shows the focus ring;
  Ctrl+F finds, F5 refreshes, Escape goes back, Ctrl+Q quits.

- **What the user writes** (events, notes) goes to `~/.local/share/nukeos/` in
  an ordinary format, mode 600, saved at once. Never write over a file that
  changed or that the app cannot read in full.
- **Version.** The system's name and version come from `OsInfo`
  (`/etc/os-release`), never from a string in the app.

| What | Convention | Example |
|---|---|---|
| Source | `applications/<name>/` | `applications/weather/` |
| Binary | `nuke-<name>` | `/usr/bin/nuke-weather` |
| Desktop file | `nuke-<name>.desktop`, `Name=` without "Nuke" | `/usr/share/applications/nuke-weather.desktop` |
| Wayland app_id | `QGuiApplication::setDesktopFileName("nuke-<name>")` | `nuke-weather` |
| Icon | `nuke-<name>` | `Nuke/scalable/apps/`, `hicolor/scalable/apps/` |
| Settings | `QSettings("nukeos", "<name>")` | `~/.config/nukeos/weather.conf` |
| Cache | organization `nukeos`, application `nuke-<name>` | `~/.cache/nukeos/nuke-weather/` |
| QML module | `Nuke.<Name>`, inside the binary | `Nuke.Weather` |
| The kit | `Nuke.Ui` | `/usr/lib/qt6/qml/Nuke/Ui/` |

## Starting an app on the kit

The kit is a QML plugin: an app imports it and links nothing.

```cmake
find_package(Qt6 6.5 REQUIRED COMPONENTS Gui Qml Quick)
qt_standard_project_setup(REQUIRES 6.5)
qt_add_executable(nuke-example src/main.cpp)
qt_add_qml_module(nuke-example URI Nuke.Example VERSION 1.0
  RESOURCE_PREFIX /qt/qml
  IMPORT_PATH ${NUKE_UI_IMPORT_PATH}   # only when the kit is not installed
  NO_IMPORT_SCAN
  QML_FILES Main.qml)
target_link_libraries(nuke-example PRIVATE Qt6::Gui Qt6::Qml Qt6::Quick)
```

```qml
import QtQuick
import Nuke.Ui

AppWindow {
    title: qsTr("Example")
    header: HeaderBar {
        title: qsTr("Example")
        IconButton { iconName: "view-refresh-symbolic"; text: qsTr("Refresh") }
    }
    EmptyState {
        anchors.centerIn: parent
        iconName: "list-add-symbolic"
        title: qsTr("Nothing here yet")
        actionText: qsTr("Add something")
    }
}
```

Then add the app to `build/scripts/blfs/98-apps.sh` after `blfs.nuke-ui`, and
its directory to the list in `tests/build/design-kit-test.sh`.

**Qt Widgets apps** (Welcome, Software, Wi-Fi, Displays) keep KvNuke as their
style. They can include `nuketokens.h` in place of the hex values in their
style sheets; none does yet.
