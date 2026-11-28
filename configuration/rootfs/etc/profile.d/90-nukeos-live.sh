# Shown on interactive logins in the live environment only.
if [ -n "$PS1" ] && [ -f /run/nukeos/live ]; then
  printf '\n  \033[1;36mNuke OS live session\033[0m — changes are kept in RAM and lost on reboot.\n'
  printf '  Administrator commands: sudo <command>   (live user has no password)\n'
  if [ -f /run/nukeos/install-requested ]; then
    printf '\n  \033[1;33mNuke Installer is not part of this build.\033[0m The graphical installer is\n'
    printf '  planned for 0.3 Alpha. Nothing on this computer'"'"'s disks has been changed.\n'
  fi
  printf '\n'
fi
