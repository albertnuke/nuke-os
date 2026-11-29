#!/bin/bash
# Desktop stage, batch 92 — display configuration. Runs in the chroot.
#   LXQt's monitor settings use libkscreen, which cannot configure labwc (a
#   wlroots compositor): on Nuke OS they only showed "use kanshi". This batch
#   ships what the wlroots world uses instead and a settings window on top:
#   wlr-randr 0.5.0 (reads and applies layouts over wlr-output-management),
#   kanshi 1.9.0 with libscfg 0.2.0 (restores saved layouts at login and on
#   hot-plug) and Nuke Displays (applications/displays). Not in BLFS 13.1;
#   release signatures checked (packages/sources/sources.list).
source "$(dirname "$0")/../lib/common.sh"
source "$NUKE_SCRIPTS/lib/blfs.sh"

b_kanshi() {
  unpack kanshi-1.9.0.tar.gz
  # No varlink remote control (kanshictl): Nuke Displays reloads kanshi with
  # SIGHUP. Man pages need scdoc, which is not built.
  meson_build -D ipc=disabled -D man-pages=disabled
  ninja install
}

b_nuke-displays() {
  local A=$NUKE_ROOT/applications/displays
  mkdir -p "$NUKE_STEP_SRC/nuke-displays"; cd "$NUKE_STEP_SRC/nuke-displays"
  cmake "$A" -G Ninja -D CMAKE_INSTALL_PREFIX=/usr -D CMAKE_BUILD_TYPE=None
  ninja
  ninja install
  nuke-displays --help | grep -q -- '--save'
}

step blfs.libscfg        "mb libscfg-0.2.0.tar.gz"   /usr/lib/libscfg.so
step blfs.wlr-randr      "mb wlr-randr-0.5.0.tar.gz" /usr/bin/wlr-randr
step blfs.kanshi         b_kanshi                    /usr/bin/kanshi
step blfs.nuke-displays  b_nuke-displays             /usr/bin/nuke-displays /usr/lib/nukeos/nuke-kanshi /etc/xdg/autostart/nuke-kanshi.desktop
log "batch 92 (displays) complete"
