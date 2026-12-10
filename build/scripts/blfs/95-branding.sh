#!/bin/bash
# Desktop stage, batch 95 — Nuke OS look and feel. Runs in the chroot.
#   * icon and cursor themes (hicolor, Adwaita), the panel's monitor plugins
#     (libstatgrab, libsysstat, lm-sensors) and volume plugin: BLFS 13.1;
#   * Plymouth (boot splash), fastfetch (system summary), Kvantum (Qt widget
#     style), Inter and JetBrains Mono (fonts), Papirus (icons): upstream releases;
#   * nuke-branding: renders the artwork in branding/ and installs the Nuke OS
#     logo, icons, wallpaper, boot splash, GRUB/SDDM/LXQt/labwc themes and the
#     distribution defaults that select them.
source "$(dirname "$0")/../lib/common.sh"
source "$NUKE_SCRIPTS/lib/blfs.sh"

b_adwaita-icon-theme() {
  # Deviation: only the Adwaita cursor theme is installed. Nuke OS uses Papirus
  # icons; Adwaita's icon set needs GTK (gtk-update-icon-cache, and librsvg to
  # display its SVG icons). The cursors ship ready-made (Xcursor files).
  unpack adwaita-icon-theme-50.0.tar.xz
  rm -rf /usr/share/icons/Adwaita
  install -vd /usr/share/icons/Adwaita
  cp -a Adwaita/cursors /usr/share/icons/Adwaita/
  rm -f /usr/share/icons/Adwaita/cursors/*.{cur,ani}       # Windows copies
  # The legacy X11 names, exactly as Adwaita's meson.build links them.
  local src dst
  while read -r src dst; do
    for d in $dst; do ln -sfv "$src" "/usr/share/icons/Adwaita/cursors/$d"; done
  done <<'LINKS'
all-resize fleur
crosshair cross cross_reverse diamond_cross tcross
context-menu dnd-ask
default arrow dnd-move left_ptr top_left_arrow move
e-resize right_side
ew-resize sb_h_double_arrow
grab hand1
help question_arrow
n-resize top_side
ne-resize top_right_corner
nesw-resize fd_double_arrow
ns-resize sb_v_double_arrow
nw-resize top_left_corner
nwse-resize bd_double_arrow
pointer hand2
s-resize bottom_side
se-resize bottom_right_corner
sw-resize bottom_left_corner
text xterm
w-resize left_side
wait watch
LINKS
  printf '[Icon Theme]\nName=Adwaita\nComment=Adwaita cursor theme\n' > /usr/share/icons/Adwaita/index.theme
  install -vDm644 -t /usr/share/licenses/adwaita-icon-theme COPYING COPYING_CCBYSA3 COPYING_LGPL
  ls /usr/share/icons/Adwaita/cursors | wc -l
}

b_libstatgrab() {
  unpack libstatgrab-0.92.1.tar.gz
  autobuild --docdir=/usr/share/doc/libstatgrab-0.92.1
  make install
}

b_lm_sensors() {
  unpack lm-sensors-3-6-2.tar.gz
  make PREFIX=/usr BUILD_STATIC_LIB=0 MANDIR=/usr/share/man CFLAGS="$CFLAGS" LDFLAGS="$LDFLAGS"
  make PREFIX=/usr BUILD_STATIC_LIB=0 MANDIR=/usr/share/man install
}

b_lxqt-panel-plugins() {
  # lxqt-panel again (batch 70 built it without these), now with all plugins:
  # volume (PulseAudio API, served by PipeWire), CPU/network monitors, sensors,
  # system statistics.
  cm lxqt-panel-2.4.1.tar.xz -D VOLUME_USE_ALSA=OFF
  ls /usr/lib/lxqt-panel/
}

b_plymouth() {
  # Not in BLFS 13.1. Started by its own systemd units (plymouth-start.service)
  # once the root filesystem is up; the live initramfs does not run it.
  unpack plymouth-26.134.222.tar.xz
  meson_build -D logo=/usr/share/icons/hicolor/128x128/apps/nukeos.png \
    -D background-color=0x070C17 -D background-start-color-stop=0x03060C \
    -D background-end-color-stop=0x070C17 -D release-file=/etc/os-release \
    -D runstatedir=/run -D systemd-integration=true -D udev=enabled -D pango=enabled \
    -D freetype=enabled -D gtk=disabled -D drm=true -D docs=false -D tracing=true \
    -D upstart-monitoring=false
  ninja install
  ls /usr/lib/plymouth/
}

b_kvantum() {
  # Not in BLFS 13.1: the SVG-based Qt widget style that draws the Nuke OS
  # look (theme KvNuke, made in nuke-branding below).
  unpack Kvantum-1.1.9.tar.xz
  cd Kvantum
  cmake_build -D ENABLE_QT5=OFF
  ninja install
  ls /usr/lib/qt6/plugins/styles/
}

# unzip_to ZIP DIR — extract a zip archive (no unzip in the system; Python's
# zipfile module does it).
unzip_to() { rm -rf "$2"; mkdir -p "$2"; python3 -I -m zipfile -e "$(src "$1")" "$2"; }

b_inter() {
  # Interface font. Static instances (cairo/pango/Qt all handle them alike).
  local w=$NUKE_STEP_SRC/inter
  unzip_to Inter-4.1.zip "$w"
  install -v -dm755 /usr/share/fonts/inter
  install -v -m644 "$w"/extras/ttf/Inter-*.ttf /usr/share/fonts/inter/
  install -v -Dm644 "$w/LICENSE.txt" /usr/share/licenses/inter/LICENSE.txt
  fc-cache -f /usr/share/fonts/inter
  fc-list | grep -c 'Inter'
}

b_jetbrains-mono() {
  local w=$NUKE_STEP_SRC/jbm f
  unzip_to JetBrainsMono-2.304.zip "$w"
  install -v -dm755 /usr/share/fonts/jetbrains-mono
  for f in Regular Italic Medium MediumItalic Bold BoldItalic; do
    install -v -m644 "$w/fonts/ttf/JetBrainsMono-$f.ttf" /usr/share/fonts/jetbrains-mono/
  done
  install -v -Dm644 "$w/OFL.txt" /usr/share/licenses/jetbrains-mono/OFL.txt
  fc-cache -f /usr/share/fonts/jetbrains-mono
}

b_papirus() {
  # Icon theme (Papirus-Dark; Papirus holds the shared icons). Folders keep
  # Papirus' own blue, which matches the Ion accent (Albert, 2026-12-02; until
  # then they were relinked to the -cyan variants).
  unpack papirus-icon-theme-20260801.tar.gz
  rm -rf /usr/share/icons/{Papirus,Papirus-Dark}
  cp -a Papirus Papirus-Dark /usr/share/icons/
  install -v -Dm644 LICENSE /usr/share/licenses/papirus-icon-theme/LICENSE
  gtk-update-icon-cache -q -f /usr/share/icons/Papirus 2>/dev/null || true
}

b_fastfetch() {
  # Not in BLFS 13.1: neofetch's maintained successor (neofetch was archived).
  cm fastfetch-2.71.0.tar.gz -D BUILD_FLASHFETCH=OFF -D ENABLE_LTO=OFF
}

# ---------------------------------------------------------------------------
# Nuke OS branding. Artwork sources: branding/artwork/*.svg (original, MIT),
# rendered with nuke-svg2png (Qt SVG, built here; kept in /usr/lib/nukeos).
b_nuke-branding() {
  local B=$NUKE_ROOT/branding A=$NUKE_ROOT/branding/artwork W=$NUKE_STEP_SRC R s
  mkdir -p "$W"; cd "$W"
  g++ $CXXFLAGS -fPIC "$B/tools/nuke-svg2png.cpp" -o nuke-svg2png \
    $(pkg-config --cflags --libs Qt6Svg Qt6Gui) $LDFLAGS
  R=$W/nuke-svg2png
  # (Kept as a tool: the installer step renders its slides with it.)
  install -v -Dm755 "$R" /usr/lib/nukeos/nuke-svg2png

  # Icon theme "Nuke" (branding/icons/make-icons.py, original): Nuke OS's own
  # app, settings, folder, file-type and tray icons; everything else from
  # Papirus-Dark, which it inherits (installed above, step blfs.papirus).
  rm -rf /usr/share/icons/Nuke
  cp -a "$B/icons/Nuke" /usr/share/icons/Nuke
  [[ -f /usr/share/icons/Papirus-Dark/index.theme ]] || die "icon theme Nuke inherits Papirus-Dark, which is missing"
  grep -q '^Inherits=Papirus-Dark,hicolor$' /usr/share/icons/Nuke/index.theme
  if find -L /usr/share/icons/Nuke -name '*.svg' -type l | grep -q .; then die "icon theme Nuke has dangling links"; fi
  gtk-update-icon-cache -q -f /usr/share/icons/Nuke 2>/dev/null || true

  # Logo, icons, pixmap.
  install -vd /usr/share/nukeos/artwork
  install -vm644 "$A"/nukeos-{mark,mark-small,logo,wordmark}.svg /usr/share/nukeos/artwork/
  $R "$A/nukeos-logo.svg" /usr/share/nukeos/artwork/nukeos-logo.png 1060 256
  install -vDm644 "$A/nukeos-mark.svg" /usr/share/icons/hicolor/scalable/apps/nukeos.svg
  for s in 16 22 24 32 48; do
    install -d /usr/share/icons/hicolor/${s}x${s}/apps
    $R "$A/nukeos-mark-small.svg" /usr/share/icons/hicolor/${s}x${s}/apps/nukeos.png $s $s
  done
  for s in 64 96 128 256 512; do
    install -d /usr/share/icons/hicolor/${s}x${s}/apps
    $R "$A/nukeos-mark.svg" /usr/share/icons/hicolor/${s}x${s}/apps/nukeos.png $s $s
  done
  install -vDm644 /usr/share/icons/hicolor/128x128/apps/nukeos.png /usr/share/pixmaps/nukeos.png

  # Wallpapers (all listed in LXQt's wallpaper picker). The default is
  # "Ion Night" (nukeos-wallpaper-midnight; Albert, 2026-12-02).
  install -vd /usr/share/backgrounds/nukeos
  install -vm644 "$A/nukeos-wallpaper.svg" /usr/share/backgrounds/nukeos/
  $R "$A/nukeos-wallpaper.svg" /usr/share/backgrounds/nukeos/nukeos-wallpaper.png 3840 2160
  $R "$A/nukeos-wallpaper.svg" /usr/share/backgrounds/nukeos/nukeos-wallpaper-1920x1080.png 1920 1080
  ln -sfv ../../backgrounds/nukeos/nukeos-wallpaper.png /usr/share/lxqt/wallpapers/nukeos.png
  # Variants (4K only: the desktop scales them; PNG does not shrink in the
  # squashfs, so no extra 1080p copies).
  for s in centre midnight; do
    install -vm644 "$A/nukeos-wallpaper-$s.svg" /usr/share/backgrounds/nukeos/
    $R "$A/nukeos-wallpaper-$s.svg" /usr/share/backgrounds/nukeos/nukeos-wallpaper-$s.png 3840 2160
    ln -sfv ../../backgrounds/nukeos/nukeos-wallpaper-$s.png /usr/share/lxqt/wallpapers/nukeos-$s.png
  done
  ls -la /usr/share/backgrounds/nukeos/

  # Boot splash (Plymouth "nuke" theme).
  local P=/usr/share/plymouth/themes/nuke
  install -vd $P
  install -vm644 "$B"/plymouth/nuke/nuke.{plymouth,script} $P/
  $R "$A/splash-mark.svg" $P/mark.png 512 512
  $R "$A/splash-electron.svg" $P/electron.png 96 96
  $R "$A/nukeos-wordmark.svg" $P/wordmark.png 760 160
  $R "$A/splash-track.svg" $P/track.png 16 4
  $R "$A/splash-fill.svg" $P/fill.png 16 4
  # The halo, the bar's round ends, the password field and its bullets.
  $R "$B/plymouth/nuke/glow.svg" $P/glow.png 256 256   # a smooth gradient: scaled up by the script
  $R "$B/plymouth/nuke/cap-track.svg" $P/cap-track.png 32 32
  $R "$B/plymouth/nuke/cap-fill.svg" $P/cap-fill.png 32 32
  $R "$B/plymouth/nuke/field.svg" $P/field.png 720 104
  $R "$B/plymouth/nuke/bullet.svg" $P/bullet.png 32 32
  # Every image the script loads exists.
  local img
  for img in $(grep -o 'Image("[a-z-]*\.png")' $P/nuke.script | cut -d'"' -f2 | sort -u); do
    [[ -f $P/$img ]] || die "Plymouth theme nuke: $img missing"
  done
  # (The theme is selected in /etc/plymouth/plymouthd.conf from the
  # configuration overlay, applied after all packages: a Plymouth rebuild
  # reinstalls its own commented-out file.)

  # GRUB menu theme: installed here, copied onto the ISO by mkiso.sh; its fonts
  # are converted from DejaVu by grub-font.sh.
  local G=/usr/share/nukeos/grub-theme
  install -vd $G
  install -vm644 "$B/grub/nuke/theme.txt" $G/
  $R "$A/grub-background.svg" $G/background.png 1920 1080
  $R "$A/nukeos-mark.svg" $G/logo.png 144 144
  # Rounded 9-slice pieces (branding/grub/nuke/make-pixmaps.py): the selected
  # pill, the glass menu card, the time-out bar; "name width height" per line.
  local name w h
  while read -r name w h; do
    $R "$B/grub/nuke/pixmaps/$name.svg" "$G/$name.png" "$w" "$h"
  done < "$B/grub/nuke/pixmaps/pieces.txt"
  [[ $(ls $G/{select,menu,progress_bar,progress_highlight}_*.png | wc -l) == 36 ]] || die "GRUB theme: 9-slice pieces missing"

  # Login screen (SDDM "nuke" theme): the wallpaper without its wordmark,
  # darkened by the theme itself.
  local S=/usr/share/sddm/themes/nuke
  install -vd $S
  install -vm644 "$B"/sddm/nuke/{Main.qml,metadata.desktop,theme.conf} $S/
  install -vm644 "$A/nukeos-mark.svg" $S/logo.svg
  $R "$A/grub-background.svg" $S/background.png 1920 1080

  # Lock screen look (swaylock, batch 96): darkened wallpaper with the mark.
  install -vd /usr/share/nukeos/lock /etc/swaylock
  $R "$A/lock-background.svg" /usr/share/nukeos/lock/background.png 1920 1080
  install -vm644 "$B/lock/swaylock.config" /etc/swaylock/config

  # Qt widget style: Kvantum theme "KvNuke", KvAdaptaDark (Kvantum's own,
  # GPL-3.0-or-later) recoloured to the Nuke palette and made a little rounder.
  local K=/usr/share/Kvantum/KvNuke
  rm -rf $K; install -vd $K
  sed -f "$B/kvantum/kvnuke-colors.sed" /usr/share/Kvantum/KvAdaptaDark/KvAdaptaDark.svg > $K/KvNuke.svg
  # (kvnuke-ion.sed sets the comment, text/highlight/link colours and shadows)
  sed -f "$B/kvantum/kvnuke-colors.sed" /usr/share/Kvantum/KvAdaptaDark/KvAdaptaDark.kvconfig > $K/KvNuke.kvconfig
  sed -i -f "$B/kvantum/kvnuke-ion.sed" $K/KvNuke.kvconfig; grep -q '^highlight.color=#1f6bff' $K/KvNuke.kvconfig
  install -vDm644 /dev/stdin /etc/xdg/Kvantum/kvantum.kvconfig <<< $'[General]\ntheme=KvNuke'

  # LXQt theme "nuke" (derived from LXQt's "dark", then the Nuke overrides
  # appended) and palette (the same colours as KvNuke).
  local L=/usr/share/lxqt/themes/nuke
  rm -rf $L; cp -a /usr/share/lxqt/themes/dark $L
  find $L -name '*.qss' -exec sed -i -f "$B/lxqt/theme-colors.sed" {} +
  cat "$B/lxqt/nuke-panel.qss" >> $L/lxqt-panel.qss
  cat "$B/lxqt/nuke-notificationd.qss" >> $L/lxqt-notificationd.qss
  cat "$B/lxqt/nuke-runner.qss" >> $L/lxqt-runner.qss
  cat "$B/lxqt/nuke-config.qss" >> $L/lxqt-config.qss
  install -vm644 "$B/lxqt/nuke-search.svg" $L/nuke-search.svg
  install -vm644 "$A/nukeos-mark-small.svg" $L/mainmenu.svg
  printf 'wallpapers/size=1\nwallpapers/1/file=../../../backgrounds/nukeos/nukeos-wallpaper-midnight.png\n' > $L/wallpaper.cfg
  $R "$A/nukeos-wallpaper-midnight.svg" $L/preview.png 400 225
  install -vm644 "$B/lxqt/Nuke.palette" /usr/share/lxqt/palettes/Nuke

  # labwc window theme "Nuke".
  install -vDm644 "$B/labwc/Nuke/openbox-3/themerc" /usr/share/themes/Nuke/openbox-3/themerc
  bash "$B/tools/nuke-ion-extras.sh" "$B"   # window button glyphs, dock marks, Kvantum Ion radii

  # GTK applications (Flatpak apps, anything GTK-based a user adds): the same
  # dark look, icons, cursor and fonts as the Qt side. GSettings defaults are
  # compiled in the configure stage (finalize.sh).
  install -vDm644 "$B/gtk/settings.ini" /etc/xdg/gtk-3.0/settings.ini
  install -vDm644 "$B/gtk/settings.ini" /etc/xdg/gtk-4.0/settings.ini
  install -vDm644 "$B/gtk/90_nukeos.gschema.override" /usr/share/glib-2.0/schemas/90_nukeos.gschema.override

  # Fonts: Inter (interface) and JetBrains Mono (terminal, code) by default.
  install -vm644 "$B/fonts/56-nukeos-fonts.conf" /usr/share/fontconfig/conf.avail/
  # (56: after 50-user.conf, so a user's own choice wins, and before
  # 60-latin.conf, whose DejaVu-first list would otherwise come first.)
  rm -f /usr/share/fontconfig/conf.avail/60-nukeos-fonts.conf /etc/fonts/conf.d/60-nukeos-fonts.conf
  ln -sfv /usr/share/fontconfig/conf.avail/56-nukeos-fonts.conf /etc/fonts/conf.d/56-nukeos-fonts.conf
  fc-cache -f
  [[ $(fc-match sans-serif) == Inter* && $(fc-match monospace) == JetBrainsMono* ]]
  [[ $(fc-match system-ui) == Inter* ]]

  # Nuke Terminal: QTerminal with the Nuke colour schemes (NukeLight is there
  # to choose), JetBrains Mono, no tab bar for one tab, its own name and icon.
  install -vm644 "$B"/qterminal/{Nuke,NukeLight}.colorscheme /usr/share/qtermwidget6/color-schemes/
  sed -i -f "$B/qterminal/nuke-terminal.sed" /usr/share/applications/qterminal.desktop /usr/share/applications/qterminal-drop.desktop
  grep -qx 'Name=Nuke Terminal' /usr/share/applications/qterminal.desktop
  grep -qx 'Name=Nuke Terminal (drop-down)' /usr/share/applications/qterminal-drop.desktop
  desktop-file-validate /usr/share/applications/qterminal.desktop /usr/share/applications/qterminal-drop.desktop
  install -vDm644 "$B/qterminal/qterminal.ini" /etc/xdg/qterminal.org/qterminal.ini
  grep -q '^MenuVisible=false$' /etc/xdg/qterminal.org/qterminal.ini

  # Files: PCManFM-Qt under the name the guide uses.
  sed -i -f "$B/pcmanfm-qt/files.sed" /usr/share/applications/pcmanfm-qt.desktop
  grep -qx 'Name=Files' /usr/share/applications/pcmanfm-qt.desktop
  desktop-file-validate /usr/share/applications/pcmanfm-qt.desktop

  # Distribution defaults (/etc/xdg overrides the upstream files in /usr/share;
  # LXQt uses the first file it finds along /etc:/etc/xdg:/usr/share).
  install -vd /etc/xdg/lxqt /etc/xdg/pcmanfm-qt/lxqt /etc/xdg/fastfetch
  sed -e 's/^theme=.*/theme=nuke/' -e 's/^icon_theme=.*/icon_theme=Nuke/' \
      -e 's/^style=.*/style=kvantum/' -e 's/^font=.*/font="Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"/' \
      /usr/share/lxqt/lxqt.conf > /etc/xdg/lxqt/lxqt.conf
  grep -q '^icon_theme=Nuke$' /etc/xdg/lxqt/lxqt.conf
  printf '\n' >> /etc/xdg/lxqt/lxqt.conf; cat "$B/lxqt/Nuke.palette" >> /etc/xdg/lxqt/lxqt.conf
  # Lock screen command (lxqt-leave --lockscreen, Super+L, the menu's Lock).
  printf '\n[Screensaver]\nlock_command_wayland=nuke-lock\n' >> /etc/xdg/lxqt/lxqt.conf
  sed -e 's/^cursor_theme=.*/cursor_theme=Adwaita/' -e 's/^cursor_size=.*/cursor_size=24/' \
      /usr/share/lxqt/session.conf > /etc/xdg/lxqt/session.conf
  grep -q '^cursor_size=24' /etc/xdg/lxqt/session.conf
  install -vm644 "$B/lxqt/panel.conf" /etc/xdg/lxqt/panel.conf
  # The launcher's categories (panel.conf menu_file): Nuke OS's own menu
  # file, no separators, one Settings category, and their titles and icons.
  install -vDm644 "$B/lxqt/launcher/nuke-launcher.menu" /etc/xdg/menus/nuke-launcher.menu
  install -vd /usr/share/desktop-directories
  install -vm644 "$B"/lxqt/launcher/nuke-*.directory /usr/share/desktop-directories/
  grep -q '^menu_file=/etc/xdg/menus/nuke-launcher.menu$' /etc/xdg/lxqt/panel.conf
  # The dock's launcher core shows the small logo mark (artwork installed above).
  [[ -f $(sed -n 's/^icon=//p' /etc/xdg/lxqt/panel.conf) ]] || die "panel launcher icon missing"
  # The dock clock: time over date as rich text (lxqt-panel worldclock advanced format).
  grep -q '^useAdvancedManualFormat=true$' /etc/xdg/lxqt/panel.conf
  grep -q "^customFormat=\"'<span .*'HH:mm'.*'ddd d MMM'" /etc/xdg/lxqt/panel.conf
  # (The Nuke apps are built later, in batch 98; finalize.sh checks their launchers.)
  for s in pcmanfm-qt qterminal; do
    [[ -f /usr/share/applications/$s.desktop ]] || die "panel launcher $s.desktop missing"
  done
  sed -e 's|^Wallpaper=.*|Wallpaper=/usr/share/backgrounds/nukeos/nukeos-wallpaper-midnight.png|' \
      -e 's/^WallpaperMode=.*/WallpaperMode=zoom/' -e 's/^BgColor=.*/BgColor=#03060C/' \
      -e 's/^DesktopShortcuts=.*/DesktopShortcuts=Home, Trash/' \
      -e 's/^Font=.*/Font="Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"/' \
      -e 's/^IconThemeName=.*/IconThemeName=Nuke/' -e 's/^Terminal=.*/Terminal=qterminal/' \
      -e 's/^Archiver=.*/Archiver=lxqt-archiver/' -e 's/^SuCommand=.*/SuCommand=/' \
      -e 's/^\(LastWindowWidth\|FixedWidth\)=.*/\1=1000/' -e 's/^\(LastWindowHeight\|FixedHeight\)=.*/\1=640/' \
      -e 's/^FallbackIconThemeName=.*/FallbackIconThemeName=Papirus-Dark/' \
      -e 's/^BigIconSize=.*/BigIconSize=64/' -e 's/^SplitterPos=.*/SplitterPos=210/' \
      -e '/^\[FolderView\]$/a FolderViewCellMargins=@Size(8 6)' \
      -e '/^\[Window\]$/a ShowMenuBar=false' \
      /usr/share/pcmanfm-qt/lxqt/settings.conf > /etc/xdg/pcmanfm-qt/lxqt/settings.conf
  # (Upstream names the elementary icon theme and the lxsudo tool, neither of
  # which is installed: replaced and cleared rather than pointing at missing
  # programs. lxqt-archiver is built later, in batch 98. Window size: room for the side pane and a grid. No
  # menu bar row: its menus are under the toolbar's "Menu" button, as in the
  # reference's integrated window headers; Ctrl+M shows the bar again. Larger
  # icons with more room, and a narrower side pane.)
  grep -q '^IconThemeName=Nuke$' /etc/xdg/pcmanfm-qt/lxqt/settings.conf
  grep -q '^Terminal=qterminal' /etc/xdg/pcmanfm-qt/lxqt/settings.conf
  [[ $(grep -c '^ShowMenuBar=false$' /etc/xdg/pcmanfm-qt/lxqt/settings.conf) == 1 ]]
  [[ $(grep -cE '^(BigIconSize=64|SplitterPos=210|FolderViewCellMargins=@Size\(8 6\))$' /etc/xdg/pcmanfm-qt/lxqt/settings.conf) == 3 ]]
  # LXQt's labwc defaults (copied to each user's ~/.config/labwc on first
  # login), replaced by Nuke OS's own: theme Nuke, Inter titles, keyboard
  # shortcuts (Super opens the menu, Super+E files, Super+T terminal, Super+L
  # lock, Super+arrows snap; list at the top of rc.xml), a root menu that
  # leaves through LXQt, and an autostart without the swaybg/wlopm calls of
  # upstream's (neither tool is in the image). Brightness keys use
  # brightnessctl (through logind; LXQt's own tool needs the setuid pkexec,
  # which Nuke OS ships without).
  local X=/usr/share/lxqt/wayland/labwc
  [[ -f $X/rc.xml ]] || die "LXQt's labwc configuration is missing (lxqt-wayland-session)"
  install -vm644 "$B/labwc/rc.xml" "$B/labwc/menu.xml" "$B/labwc/autostart" $X/
  grep -q '<name>Nuke</name>' $X/rc.xml
  # Cursor theme and size for the compositor itself (title bars, desktop
  # edges): the same as LXQt (session.conf), GTK and the login screen.
  grep -q 'XCURSOR_THEME=Adwaita' /usr/share/lxqt/wayland/labwc/environment ||
    printf '\n# Nuke OS default cursor\nXCURSOR_THEME=Adwaita\n' >> /usr/share/lxqt/wayland/labwc/environment
  grep -q '^XCURSOR_SIZE=' /usr/share/lxqt/wayland/labwc/environment ||
    printf 'XCURSOR_SIZE=24\n' >> /usr/share/lxqt/wayland/labwc/environment

  # fastfetch with the Nuke OS logo; "neofetch" runs it.
  install -vDm644 "$B/fastfetch/logo.txt" /usr/share/nukeos/fastfetch/logo.txt
  install -vm644 "$B/fastfetch/config.jsonc" /etc/xdg/fastfetch/config.jsonc
  # The greeting in new terminal windows (/etc/bashrc).
  install -vm644 "$B/fastfetch/greeting.jsonc" /usr/share/nukeos/fastfetch/greeting.jsonc
  install -vm755 "$B/fastfetch/neofetch" /usr/bin/neofetch

  grep -n '^theme\|^icon_theme' /etc/xdg/lxqt/lxqt.conf
  ls -la $P $G $S
}

step blfs.hicolor-icon-theme  "mb hicolor-icon-theme-0.18.tar.xz" /usr/share/icons/hicolor/index.theme
step blfs.adwaita-icon-theme  b_adwaita-icon-theme  /usr/share/icons/Adwaita/cursors/left_ptr
step blfs.libstatgrab         b_libstatgrab         /usr/lib/libstatgrab.so
step blfs.libsysstat          "cm libsysstat-1.1.0.tar.xz"
step blfs.lm_sensors          b_lm_sensors          /usr/lib/libsensors.so
step blfs.lxqt-panel-plugins  b_lxqt-panel-plugins  /usr/bin/lxqt-panel
step blfs.plymouth            b_plymouth            /usr/sbin/plymouthd /usr/bin/plymouth
step blfs.fastfetch           b_fastfetch           /usr/bin/fastfetch
step blfs.kvantum             b_kvantum             /usr/lib/qt6/plugins/styles/libkvantum.so /usr/share/Kvantum/KvAdaptaDark/KvAdaptaDark.svg
step blfs.inter               b_inter               /usr/share/fonts/inter/Inter-Regular.ttf
step blfs.jetbrains-mono      b_jetbrains-mono      /usr/share/fonts/jetbrains-mono/JetBrainsMono-Regular.ttf
step blfs.papirus             b_papirus             /usr/share/icons/Papirus-Dark/index.theme
step blfs.nuke-branding       b_nuke-branding       /usr/share/plymouth/themes/nuke/mark.png /usr/share/sddm/themes/nuke/background.png /usr/share/nukeos/grub-theme/background.png /usr/share/Kvantum/KvNuke/KvNuke.svg /usr/share/nukeos/lock/background.png
log "batch 95 (branding) complete"
