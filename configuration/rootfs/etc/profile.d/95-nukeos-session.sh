# Start the graphical session on tty1 when the boot entry asks for it (kernel
# command line nuke.session=labwc) and the compositor is installed; any other
# login, or a failure, stays on the text console.
if [ "$(tty 2>/dev/null)" = /dev/tty1 ] && [ -z "${WAYLAND_DISPLAY:-}" ] &&
   grep -qw 'nuke.session=labwc' /proc/cmdline && command -v labwc >/dev/null 2>&1; then
  /usr/lib/nukeos/nuke-session
fi
