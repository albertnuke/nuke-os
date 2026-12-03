#!/bin/bash
# Configure the throw-away live session. Runs only when booted with 'nuke.live';
# everything it writes lands in the RAM overlay and disappears at shutdown, and
# none of it is part of the read-only system image an installer would copy.
set -eu
mkdir -p /run/nukeos
touch /run/nukeos/live
grep -qw nuke.install /proc/cmdline && touch /run/nukeos/install-requested

if ! id nuke >/dev/null 2>&1; then
  useradd -m -u 1000 -c "Nuke OS Live User" -G wheel,video,audio,input,users -s /bin/bash nuke
  passwd -d nuke >/dev/null           # passwordless live account (live image only)
fi
install -m 0440 /dev/stdin /etc/sudoers.d/90-nukeos-live <<'SUDO'
# Live session only: the live user may administer the system without a password.
nuke ALL=(ALL) NOPASSWD: ALL
SUDO

# Console autologin drop-ins come from the nukeos-live generator.

# Graphical login (SDDM): the live user is logged in automatically into the
# LXQt Wayland session. Written at boot, so it exists only in the live session.
if [ -f /usr/lib/systemd/system/sddm.service ]; then
  mkdir -p /etc/sddm.conf.d
  cat > /etc/sddm.conf.d/20-nukeos-live.conf <<'SDDM'
[Autologin]
User=nuke
Session=lxqt-wayland.desktop
SDDM
fi

[ -x /usr/lib/nukeos/nuke-power-defaults ] && /usr/lib/nukeos/nuke-power-defaults || true   # no "No battery!" on desktops

# "Install Nuke OS" on the live user's desktop: a link to the system's menu
# entry. pcmanfm-qt treats desktop launchers as untrusted until marked; the
# installer's autostart entry marks this one (gvfs metadata) when the session
# starts.
if [ -f /usr/share/applications/nuke-installer.desktop ]; then
  install -d -o nuke -g nuke -m 0700 /home/nuke/Desktop
  ln -sfn /usr/share/applications/nuke-installer.desktop /home/nuke/Desktop/nuke-installer.desktop
  chown -h nuke:nuke /home/nuke/Desktop/nuke-installer.desktop
fi
