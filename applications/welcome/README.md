# Nuke Welcome Center

The window that greets a user at their first login on the installed system
(never by itself in the live session). It is in the menu as **Welcome Center**
everywhere, the live system included.

- **Install Nuke OS** (live system only) starts the installer.
- **Wi-Fi**, **Displays**, **Software**, **Settings** open Nuke Wi-Fi, Nuke
  Displays, Nuke Software and Nuke Settings (LXQt's configuration center if
  that is missing). Tiles whose program is not installed are left out.
- **Get apps** explains Flatpak and Flathub and suggests two media players with
  their `nuke install` commands. It installs nothing itself.
- **Getting started** lays out `/usr/share/doc/nukeos/GETTING-STARTED.md`
  (`docs/GETTING-STARTED.md`): keyboard shortcuts and first steps.
- **Credits** says who made Nuke OS.

At login (`/etc/xdg/autostart/nuke-welcome-autostart.desktop`, `nuke-welcome
--first-run`) it opens only the first time, or every time if "Show this
window at every login" is on; the state is kept in
`~/.config/nukeos/welcome.conf` (delete it to see the window again). In the
live system (`/run/nukeos/live`) `--first-run` exits at once. A second start
raises the open window (a socket in `$XDG_RUNTIME_DIR`).

Qt 6 Quick on the design kit (`applications/nuke-ui`), plus Qt 6 Network for
the socket; it makes no network requests. Built by
`build/scripts/blfs/98-apps.sh`. MIT.

## Development

Build as `applications/weather/README.md` shows; `-D NUKE_WELCOME_TESTS=ON`
adds `tst_guide`.

| Option or variable | Effect |
|---|---|
| `--view home\|apps\|guide\|credits` | open this page |
| `--window-size <W>x<H>` | open with this size (screenshots) |
| `NUKE_WELCOME_DOCS=<dir>` | read the guide from here, e.g. the repository's `docs` |
| `NUKE_WELCOME_LIVE=1` | behave as in the live system |
| `NUKE_UI_OS_RELEASE=<file>` | another os-release (every app on the kit) |
