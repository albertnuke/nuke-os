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

| Colour | Hex | Use |
|---|---|---|
| Night | `#03060C` | deepest background: wallpaper corner, splash, login |
| Navy | `#0B111D` | windows (Qt palette, KvNuke) |
| Base | `#090E19` | text fields, lists |
| Surface | `#0C1322` | title bars, cards, menus |
| Line | `#22304A` | borders, separators |
| Cyan | `#22D3EE` | accent, focus, highlights |
| Sky | `#0EA5E9` | gradients |
| Ice | `#A5F3FC` | nucleus, light accents |
| Text | `#E6EDF7` | text on dark |
| Highlight | `#0E7490` | selection behind white text |

Typefaces: Inter for the interface, JetBrains Mono for terminals and code
(fontconfig defaults, `fonts/56-nukeos-fonts.conf`); DejaVu Sans in the
artwork's wordmark (bold "NUKE", regular cyan "OS") and the GRUB menu.

## Files and where they end up

| Source | Installed as |
|---|---|
| `artwork/nukeos-mark*.svg` | icon theme `hicolor` (`nukeos`, 16–512 px + scalable), `/usr/share/pixmaps/nukeos.png`, os-release `LOGO=nukeos` |
| `artwork/nukeos-logo.svg`, `nukeos-wordmark.svg` | `/usr/share/nukeos/artwork/` |
| `artwork/nukeos-wallpaper.svg` | `/usr/share/backgrounds/nukeos/` (SVG, 3840×2160 and 1920×1080 PNG); default desktop wallpaper "Nucleus" (no text) |
| `artwork/nukeos-wallpaper-{centre,midnight}.svg` | variants "Nucleus Centre" and "Midnight" (SVG + 3840×2160 PNG), listed in LXQt's wallpaper picker (`/usr/share/lxqt/wallpapers/nukeos-*.png`) |
| `artwork/grub-background.svg` | GRUB menu and login screen background (the default wallpaper) |
| `artwork/lock-background.svg` | lock screen background (darkened wallpaper with the mark) |
| `plymouth/nuke/`, `artwork/splash-*.svg` | boot splash, `/usr/share/plymouth/themes/nuke` |
| `grub/nuke/theme.txt` | boot menu theme on the ISO (`/boot/grub/themes/nuke`) |
| `sddm/nuke/` | login screen theme, `/usr/share/sddm/themes/nuke` |
| `lock/` | lock screen: swaylock look (`/etc/swaylock/config`), `nuke-lock`, `nuke-idle` and its autostart entry |
| `kvantum/kvnuke-colors.sed` | Qt widget style: Kvantum theme `KvNuke`, Kvantum's KvAdaptaDark recoloured (GPL-3.0-or-later, like its source) |
| `fonts/` | default fonts (fontconfig) |
| `qterminal/` | terminal colour scheme `Nuke` and defaults |
| `lxqt/` | LXQt theme `nuke` (derived from LXQt's "dark", with `nuke-*.qss` appended), palette `Nuke`, panel layout |
| `labwc/Nuke/` | window decorations (labwc/openbox theme `Nuke`) |
| `labwc/rc.xml`, `menu.xml`, `autostart` | the LXQt session's labwc defaults (`/usr/share/lxqt/wayland/labwc/`, copied to `~/.config/labwc/` at first login): theme, fonts, keyboard shortcuts (listed at the top of `rc.xml`), root menu |
| `gtk/` | GTK 3/4 defaults (`/etc/xdg/gtk-{3,4}.0/settings.ini`) and GSettings defaults (`90_nukeos.gschema.override`): dark, same icons, cursor and fonts |
| `fastfetch/` | `fastfetch` logo and default config; `neofetch` runs fastfetch |
| `boot/grub.cfg`, `boot/issue` | boot menu entries, console banner |

Icons are Papirus-Dark (upstream, GPL-3.0) with its folders switched to the
cyan variant; cursors are Adwaita's.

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
