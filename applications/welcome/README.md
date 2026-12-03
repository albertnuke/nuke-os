# Nuke Welcome

The window that greets a user at their first login, in the live system and
after installing. It is in the menu as **Welcome**.

- **Install Nuke OS** (live system only) starts the installer.
- **Wi-Fi**, **Displays**, **Software**, **Settings** open Nuke Wi-Fi, Nuke
  Displays, Nuke Software and LXQt's configuration center.
- **Getting started** shows `/usr/share/doc/nukeos/GETTING-STARTED.md`
  (`docs/GETTING-STARTED.md`): keyboard shortcuts and first steps.

Buttons whose program is not installed are left out. At login
(`/etc/xdg/autostart/nuke-welcome-autostart.desktop`, `nuke-welcome
--first-run`) it opens only the first time, or every time if "Show this
window at every login" is ticked; the state is kept in
`~/.config/nukeos/welcome.conf` (delete it to see the window again). When the
live system was booted with "Install Nuke OS" it stays closed: the installer
opens instead.

Qt 6 Widgets only (no other libraries); built by
`build/scripts/blfs/98-apps.sh`. MIT.
