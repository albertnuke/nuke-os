# Shown on interactive logins in the live environment only.
if [ -n "$PS1" ] && [ -f /run/nukeos/live ]; then
  printf '\n  \033[1;36mNuke OS live session\033[0m — changes are kept in RAM and lost on reboot.\n'
  printf '  Administrator commands: sudo <command>   (live user has no password)\n'
  if command -v nuke-installer >/dev/null 2>&1; then
    printf '  To install Nuke OS on this computer: "Install Nuke OS" on the desktop.\n'
  fi
  printf '\n'
fi
