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
