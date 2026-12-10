# Nuke Update Notifier

"System Updates" in the menu. Nuke OS has no system updates before 0.4 (see
`ROADMAP.md`); this window says so, says what can be updated today (apps, in
Nuke Software) and shows the installed version. It looks for nothing and makes
no network requests.

**Icon in the panel** adds an icon with the menu *Open Nuke Software*, *About
updates* and *Hide*. It is off until the user turns it on: an icon that has
nothing to report would only take up room. Turning it on writes
`~/.config/autostart/nuke-update-notifier.desktop` (`nuke-update-notifier
--tray` at login); Hide or the switch removes that file.

In 0.4 this is the place for a real check against the package repository. Then
the icon should appear by itself when there is something to install.

Qt 6 Quick on the design kit (`applications/nuke-ui`); the icon is Qt's
`QSystemTrayIcon`, so it needs Qt Widgets. One process per session, with the
D-Bus name `org.nukeos.UpdateNotifier`; if the name cannot be had for another
reason than a running one, the program works without it. Built by
`build/scripts/blfs/98-apps.sh`. MIT.

## Development

Build as `applications/weather/README.md` shows;
`-D NUKE_UPDATE_NOTIFIER_TESTS=ON` adds `tst_instance`. `--window-size <W>x<H>` sets
the size.
