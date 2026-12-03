#!/bin/bash
# Desktop stage, batch 96 — the lock screen. Runs in the chroot.
#   swaylock 1.8.6 (with the Nuke OS clock patch) on the ext-session-lock
#   protocol, swayidle 1.9.1 for idle/suspend locking, and the nuke-lock /
#   nuke-idle commands that tie them to LXQt. Not in BLFS 13.1; release
#   signatures checked (packages/sources/sources.list). The look lives in
#   /etc/swaylock/config and the background (95-branding.sh).
source "$(dirname "$0")/../lib/common.sh"
source "$NUKE_SCRIPTS/lib/blfs.sh"

b_swaylock() {
  unpack swaylock-1.8.6.tar.gz
  patch -Np1 -i "$NUKE_ROOT/packages/patches/swaylock-1.8.6-clock.patch"
  # PAM, not setuid: authentication goes through pam_unix's helper.
  meson_build -D pam=enabled -D gdk-pixbuf=disabled -D man-pages=disabled \
    -D zsh-completions=false -D fish-completions=false
  ninja install
  # The distribution's authentication stack (delay and lock-out after failures).
  install -v -m644 /dev/stdin /etc/pam.d/swaylock <<'PAM'
# Begin /etc/pam.d/swaylock (Nuke OS lock screen)
auth      include     system-auth
# End /etc/pam.d/swaylock
PAM
  [[ ! -u /usr/bin/swaylock ]]
  grep -q -- '--clock-font' <(swaylock --help 2>&1 || true)
}

b_swayidle() {
  unpack swayidle-1.9.1.tar.gz
  meson_build -D logind=enabled -D logind-provider=systemd -D man-pages=disabled \
    -D zsh-completions=false -D fish-completions=false
  ninja install
}

b_nuke-lock() {
  local L=$NUKE_ROOT/branding/lock
  install -v -m755 "$L/nuke-lock" "$L/nuke-idle" /usr/bin/
  install -v -m644 "$L/nuke-idle.desktop" /etc/xdg/autostart/
  # (The look: /etc/swaylock/config and /usr/share/nukeos/lock/, from batch 95.)
  [[ -f /etc/swaylock/config ]]
}

step blfs.swaylock   b_swaylock   /usr/bin/swaylock /etc/pam.d/swaylock
step blfs.swayidle   b_swayidle   /usr/bin/swayidle
step blfs.nuke-lock  b_nuke-lock  /usr/bin/nuke-lock /usr/bin/nuke-idle
log "batch 96 (lock screen) complete"
