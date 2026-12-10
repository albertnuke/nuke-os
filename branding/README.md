# Nuke OS brand and artwork

All artwork here is original work for Nuke OS, under the project's MIT license
(LICENSES/README.md). It is drawn as SVG and rendered to PNG during the build by
`tools/nuke-svg2png.cpp` (Qt's SVG module, built against the distribution's own
Qt 6 in `build/scripts/blfs/95-branding.sh`), so the build does not depend on
an image tool of the build host.

## Identity

**Logo mark** (`artwork/nukeos-mark.svg`): a hexagonal core cell with a bold "N",
one tilted orbit with its electron, and a glowing nucleus where the N's
diagonal crosses the centre. Use `nukeos-mark-small.svg` (no orbit, heavier
strokes) at 16–48 px.

Palette **"Ion"**: dark graphite glass on a luminous electric-blue
field. One bright accent (Ion Blue) marks the current thing everywhere: the
selected sidebar pill, the primary button, the focused field, progress.

| Name | Hex | Use |
|---|---|---|
| Ion Deep | `#04105E` | darkest blue: wallpaper corner, boot splash, GRUB |
| Ion Field | `#0A2BD6` | the wallpaper's blue field |
| Ion Glow | `#1E4DFF` | the wallpaper's bright corner and bloom |
| Ion Blue | `#1F6BFF` | accent: selection pills, primary buttons, focus, progress |
| Ion Hover | `#3D82FF` | accent hover / pressed-light |
| Halo | `#9FE6FF` | orb rim, links, light accents |
| Graphite | `#1C1F26` | window surfaces, title bars, menus |
| Slate | `#252A33` | cards, raised rows, hover |
| Abyss | `#15181F` | text fields, lists, terminal background |
| Seam | `#343A46` | borders and separators (about white at 8%) |
| Dock Glass | `#16191F` at 82% | dock, launcher, notifications (translucent, no blur) |
| Frost | `#E8ECF4` | text |
| Mist | `#9AA3B2` | secondary text |
| Flare Red | `#E5484D` | destructive actions, errors |
| Reactor Cyan | `#22D3EE` | logo artwork and the terminal's cyan only, never the desktop theme (below) |

Why: graphite surfaces stay neutral, so the colourful Papirus icons and the
blue wallpaper carry the colour; a single saturated accent keeps the
"current item" obvious; radii are 8 px (buttons, fields), 12 px (cards,
windows' content), 14 px (window corners) and 18 px (dock, launcher).

For apps, [design-kit.md](design-kit.md) turns this palette into tokens, a light variant and ready-made controls.

**Reactor Cyan** `#22D3EE` is used in exactly these places (the KvNuke
build fails if the widget theme contains it, `kvantum/kvnuke-ion.py`):

| Where | What | Shown in |
|---|---|---|
| `artwork/nukeos-mark.svg`, `nukeos-mark-small.svg`, `nukeos-logo.svg`, `splash-mark.svg` | the glow around the nucleus (radial gradient `glow`, 70 % to 0 % opacity) | the `nukeos` icon and pixmap, `/usr/share/nukeos/artwork/`, the boot splash, the installer's welcome image |
| `artwork/nukeos-wordmark.svg`, `nukeos-logo.svg` | the "OS" of the wordmark | the boot splash (under the mark), the installer's welcome image |
| `artwork/splash-electron.svg` | the outer halo of the orbiting electron (60 % to 0 %) | the boot splash |
| `qterminal/Nuke.colorscheme` | ANSI colour 6, cyan (`34,211,238`) | QTerminal; fastfetch's logo and keys use it (`fastfetch/config.jsonc`, "cyan") |

The mark's edge and orbit are not Reactor Cyan: they are a gradient of its
lighter and deeper neighbours, `#67E8F9` to `#0EA5E9`. The nucleus runs from
white through `#A5F3FC` to `#06B6D4`, the "N" from white to `#A5F3FC`, and
the electron dot is `#E0FCFF`. `#67E8F9` is also the terminal's bright cyan
(colour 6 intense, fastfetch's "bright_cyan"). The GRUB text-mode fallback's
`menu_color_highlight=black/cyan` (`boot/grub.cfg`) is the firmware's own
VGA cyan, used only when the graphical theme is missing.

Typefaces: Inter for the interface, JetBrains Mono for terminals and code
(fontconfig defaults, `fonts/56-nukeos-fonts.conf`); DejaVu Sans in the
artwork's wordmark (bold "NUKE", regular Reactor Cyan "OS") and the GRUB menu.

## Files and where they end up

| Source | Installed as |
|---|---|
| `artwork/nukeos-mark*.svg` | icon theme `hicolor` (`nukeos`, 16–512 px + scalable), `/usr/share/pixmaps/nukeos.png`, os-release `LOGO=nukeos` |
| `artwork/nukeos-logo.svg`, `nukeos-wordmark.svg` | `/usr/share/nukeos/artwork/` |
| `artwork/nukeos-wallpaper.svg` | `/usr/share/backgrounds/nukeos/` (SVG, 3840×2160 and 1920×1080 PNG); wallpaper "Ion" (no text) |
| `artwork/nukeos-wallpaper-{centre,midnight}.svg` | "Ion Centre" and **"Ion Night", the default desktop wallpaper** (SVG + 3840×2160 PNG), listed in LXQt's wallpaper picker (`/usr/share/lxqt/wallpapers/nukeos-*.png`) |
| `artwork/grub-background.svg` | GRUB menu and login screen background (the default "Ion Night" wallpaper) |
| `artwork/lock-background.svg` | lock and login screen background ("Ion Centre", dimmed) |
| `plymouth/nuke/`, `artwork/splash-*.svg` | boot splash, `/usr/share/plymouth/themes/nuke` |
| `grub/nuke/theme.txt`, `grub/nuke/pixmaps/` (from `grub/nuke/make-pixmaps.py`) | boot menu theme on the ISO (`/boot/grub/themes/nuke`): glass menu card, rounded Ion Blue selection pill, time-out bar (9-slice pieces) |
| `sddm/nuke/` | login screen theme, `/usr/share/sddm/themes/nuke` |
| `lock/` | lock screen: swaylock look (`/etc/swaylock/config`), `nuke-lock`, `nuke-idle` and its autostart entry |
| `kvantum/kvnuke-colors.sed` | Qt widget style: Kvantum theme `KvNuke`, Kvantum's KvAdaptaDark recoloured (GPL-3.0-or-later, like its source) |
| `kvantum/kvnuke-ion.py` | KvNuke's Ion shapes: its own `ion-*` SVG elements (8 px buttons and fields, blue pill selection and tabs, round blue progress/slider, pill scroll bars, quiet view frames) and the kvconfig sections that use them; run by `tools/nuke-ion-extras.sh` |
| `labwc/Nuke/openbox-3/*.xbm`, `lxqt/nuke-dock-*.svg` | window button glyphs (10 px lines), the dock's running/active marks, orbit rail and launcher-core backdrop; installed by `tools/nuke-ion-extras.sh` |
| `icons/Nuke/` (from `icons/make-icons.py`) | icon theme `Nuke` (`/usr/share/icons/Nuke`), the default in LXQt, GTK, GSettings, pcmanfm-qt and labwc; inherits Papirus-Dark |
| `fonts/` | default fonts (fontconfig) |
| `qterminal/` | Nuke Terminal: QTerminal's colour schemes `Nuke` (default) and `NukeLight`, defaults, name and icon |
| `lxqt/` | LXQt theme `nuke` (derived from LXQt's "dark", with `nuke-*.qss` appended: panel/dock and launcher, notifications, runner, Configuration Center), palette `Nuke`, panel layout |
| `labwc/Nuke/` | window decorations (labwc/openbox theme `Nuke`) |
| `labwc/rc.xml`, `menu.xml`, `autostart` | the LXQt session's labwc defaults (`/usr/share/lxqt/wayland/labwc/`, copied to `~/.config/labwc/` at first login): theme, fonts, keyboard shortcuts (listed at the top of `rc.xml`), root menu |
| `gtk/` | GTK 3/4 defaults (`/etc/xdg/gtk-{3,4}.0/settings.ini`) and GSettings defaults (`90_nukeos.gschema.override`): dark, same icons, cursor and fonts |
| `fastfetch/` | `fastfetch` logo and default config; `neofetch` runs fastfetch |
| `boot/grub.cfg`, `boot/issue` | boot menu entries, console banner |

Icons are the **"Nuke" icon theme** (`icons/make-icons.py`, original, MIT):
Nuke OS's own apps, settings, folders, file types and tray icons, drawn to
the rules in that script (rounded-square tiles with a soft sheen and shadow,
Ion Blue folders with depth, pages with a folded corner and a type band,
flat Frost tray glyphs on a 16 px grid). Every other icon comes from
Papirus-Dark (upstream, GPL-3.0), which "Nuke" inherits. Cursors are Adwaita's.

The system-wide defaults that select these (LXQt, Kvantum, panel, pcmanfm-qt
wallpaper, cursor, labwc theme, terminal, lock command) are generated in
`/etc/xdg` by `95-branding.sh` from the upstream defaults; SDDM and Plymouth are selected in
`configuration/rootfs/etc/{sddm.conf.d,plymouth}`.

## Changing the artwork

Edit `artwork/make-artwork.py` and run it (`python3 artwork/make-artwork.py`);
it rewrites the SVGs deterministically. Keep to the SVG Tiny 1.2 subset (no
filters, no CSS): that is what Qt's renderer draws. Then rebuild the branding
step (`rm build/checkpoints/blfs.nuke-branding.done; make desktop BATCH=95`) and
the ISO.
