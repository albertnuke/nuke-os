#!/bin/bash
# Desktop stage, batch 95 — Nuke OS look and feel. Runs in the chroot.
#   * icon and cursor themes (hicolor, Adwaita), the panel's monitor plugins
#     (libstatgrab, libsysstat, lm-sensors) and volume plugin: BLFS 13.1;
#   * Plymouth (boot splash) and fastfetch (system summary): upstream releases;
#   * nuke-branding: renders the artwork in branding/ and installs the Nuke OS
#     logo, icons, wallpaper, boot splash, GRUB/SDDM/LXQt/labwc themes and the
#     distribution defaults that select them.
source "$(dirname "$0")/../lib/common.sh"
source "$NUKE_SCRIPTS/lib/blfs.sh"

b_adwaita-icon-theme() {
  # Deviation: only the Adwaita cursor theme is installed. Nuke OS uses Breeze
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
    -D background-color=0x0B1220 -D background-start-color-stop=0x050912 \
    -D background-end-color-stop=0x0B1220 -D release-file=/etc/os-release \
    -D runstatedir=/run -D systemd-integration=true -D udev=enabled -D pango=enabled \
    -D freetype=enabled -D gtk=disabled -D drm=true -D docs=false -D tracing=true \
    -D upstart-monitoring=false
  ninja install
  ls /usr/lib/plymouth/
}

b_fastfetch() {
  # Not in BLFS 13.1: neofetch's maintained successor (neofetch was archived).
  cm fastfetch-2.71.0.tar.gz -D BUILD_FLASHFETCH=OFF -D ENABLE_LTO=OFF
}

# ---------------------------------------------------------------------------
# Nuke OS branding. Artwork sources: branding/artwork/*.svg (original, MIT),
# rendered with nuke-svg2png (Qt SVG, built here, not installed).
b_nuke-branding() {
  local B=$NUKE_ROOT/branding A=$NUKE_ROOT/branding/artwork W=$NUKE_STEP_SRC R s
  mkdir -p "$W"; cd "$W"
  g++ $CXXFLAGS -fPIC "$B/tools/nuke-svg2png.cpp" -o nuke-svg2png \
    $(pkg-config --cflags --libs Qt6Svg Qt6Gui) $LDFLAGS
  R=$W/nuke-svg2png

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

  # Wallpaper (also listed in LXQt's wallpaper picker).
  install -vd /usr/share/backgrounds/nukeos
  install -vm644 "$A/nukeos-wallpaper.svg" /usr/share/backgrounds/nukeos/
  $R "$A/nukeos-wallpaper.svg" /usr/share/backgrounds/nukeos/nukeos-wallpaper.png 3840 2160
  $R "$A/nukeos-wallpaper.svg" /usr/share/backgrounds/nukeos/nukeos-wallpaper-1920x1080.png 1920 1080
  ln -sfv ../../backgrounds/nukeos/nukeos-wallpaper.png /usr/share/lxqt/wallpapers/nukeos.png

  # Boot splash (Plymouth "nuke" theme).
  local P=/usr/share/plymouth/themes/nuke
  install -vd $P
  install -vm644 "$B"/plymouth/nuke/nuke.{plymouth,script} $P/
  $R "$A/splash-mark.svg" $P/mark.png 512 512
  $R "$A/splash-electron.svg" $P/electron.png 96 96
  $R "$A/nukeos-wordmark.svg" $P/wordmark.png 760 160
  $R "$A/splash-track.svg" $P/track.png 16 4
  $R "$A/splash-fill.svg" $P/fill.png 16 4
  # (The theme is selected in /etc/plymouth/plymouthd.conf from the
  # configuration overlay, applied after all packages: a Plymouth rebuild
  # reinstalls its own commented-out file.)

  # GRUB menu theme: installed here, copied onto the ISO by mkiso.sh; its fonts
  # are converted from DejaVu by grub-font.sh.
  local G=/usr/share/nukeos/grub-theme
  install -vd $G
  install -vm644 "$B/grub/nuke/theme.txt" $G/
  $R "$A/nukeos-wallpaper.svg" $G/background.png 1920 1080
  $R "$A/nukeos-mark.svg" $G/logo.png 144 144
  $R "$A/splash-fill.svg" $G/select_c.png 16 4
  printf '<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16"><rect width="16" height="16" fill="#0B1220" fill-opacity="0.55"/></svg>' > menu.svg
  $R menu.svg $G/menu_c.png 16 16

  # Login screen (SDDM "nuke" theme).
  local S=/usr/share/sddm/themes/nuke
  install -vd $S
  install -vm644 "$B"/sddm/nuke/{Main.qml,metadata.desktop,theme.conf} $S/
  install -vm644 "$A/nukeos-mark.svg" $S/logo.svg
  $R "$A/nukeos-wallpaper.svg" $S/background.png 1920 1080

  # LXQt theme "nuke" (derived from LXQt's "dark") and palette.
  local L=/usr/share/lxqt/themes/nuke
  rm -rf $L; cp -a /usr/share/lxqt/themes/dark $L
  find $L -name '*.qss' -exec sed -i -f "$B/lxqt/theme-colors.sed" {} +
  install -vm644 "$A/nukeos-mark-small.svg" $L/mainmenu.svg
  printf 'wallpapers/size=1\nwallpapers/1/file=../../../backgrounds/nukeos/nukeos-wallpaper.png\n' > $L/wallpaper.cfg
  $R "$A/nukeos-wallpaper.svg" $L/preview.png 400 225
  install -vm644 "$B/lxqt/Nuke.palette" /usr/share/lxqt/palettes/Nuke

  # labwc window theme "Nuke".
  install -vDm644 "$B/labwc/Nuke/openbox-3/themerc" /usr/share/themes/Nuke/openbox-3/themerc

  # Distribution defaults (/etc/xdg overrides the upstream files in /usr/share;
  # LXQt uses the first file it finds along /etc:/etc/xdg:/usr/share).
  install -vd /etc/xdg/lxqt /etc/xdg/pcmanfm-qt/lxqt /etc/xdg/fastfetch
  sed -e 's/^theme=.*/theme=nuke/' -e 's/^icon_theme=.*/icon_theme=breeze-dark/' \
      /usr/share/lxqt/lxqt.conf > /etc/xdg/lxqt/lxqt.conf
  printf '\n' >> /etc/xdg/lxqt/lxqt.conf; cat "$B/lxqt/Nuke.palette" >> /etc/xdg/lxqt/lxqt.conf
  sed -e 's/^cursor_theme=.*/cursor_theme=Adwaita/' /usr/share/lxqt/session.conf > /etc/xdg/lxqt/session.conf
  sed -e 's|^Wallpaper=.*|Wallpaper=/usr/share/backgrounds/nukeos/nukeos-wallpaper.png|' \
      -e 's/^WallpaperMode=.*/WallpaperMode=zoom/' -e 's/^BgColor=.*/BgColor=#0B1220/' \
      /usr/share/pcmanfm-qt/lxqt/settings.conf > /etc/xdg/pcmanfm-qt/lxqt/settings.conf
  # LXQt's labwc defaults (copied to each user's ~/.config/labwc on first login).
  sed -i -e 's|<name>Vent</name>|<name>Nuke</name>|' -e 's|<icon>breeze</icon>|<icon>breeze-dark</icon>|' \
      /usr/share/lxqt/wayland/labwc/rc.xml
  grep -q 'XCURSOR_THEME=Adwaita' /usr/share/lxqt/wayland/labwc/environment ||
    printf '\n# Nuke OS default cursor\nXCURSOR_THEME=Adwaita\n' >> /usr/share/lxqt/wayland/labwc/environment

  # fastfetch with the Nuke OS logo; "neofetch" runs it.
  install -vDm644 "$B/fastfetch/logo.txt" /usr/share/nukeos/fastfetch/logo.txt
  install -vm644 "$B/fastfetch/config.jsonc" /etc/xdg/fastfetch/config.jsonc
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
step blfs.nuke-branding       b_nuke-branding       /usr/share/plymouth/themes/nuke/mark.png /usr/share/sddm/themes/nuke/background.png /usr/share/nukeos/grub-theme/background.png
log "batch 95 (branding) complete"
