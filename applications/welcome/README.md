# Nuke Welcome

The window that greets a user at their first login on the installed system
(never by itself in the live session). It is in the menu as **Welcome**
everywhere, the live system included.

- **Install Nuke OS** (live system only) starts the installer.
- **Wi-Fi**, **Displays**, **Software**, **Settings** open Nuke Wi-Fi, Nuke
  Displays, Nuke Software and LXQt's configuration center.
- **Getting started** shows `/usr/share/doc/nukeos/GETTING-STARTED.md`
  (`docs/GETTING-STARTED.md`): keyboard shortcuts and first steps.

Buttons whose program is not installed are left out. At login
(`/etc/xdg/autostart/nuke-welcome-autostart.desktop`, `nuke-welcome
--first-run`) it opens only the first time, or every time if "Show this
window at every login" is ticked; the state is kept in
`~/.config/nukeos/welcome.conf` (delete it to see the window again). In the
live system (`/run/nukeos/live`) `--first-run` exits at once.

Qt 6 Widgets, plus Qt 6 Network for `QLocalServer` (the single-instance
socket in `$XDG_RUNTIME_DIR`); no other libraries. Built by
`build/scripts/blfs/98-apps.sh`. MIT.
