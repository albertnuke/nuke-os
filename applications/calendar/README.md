# Nuke Calendar

Month, week and day, and your events. Nothing is online: there are no accounts
and no network requests.

- Double-click a day or an hour, or **New event** (Ctrl+N), to add an event.
  Events have a time or last all day, and can repeat every day, week, month or
  year, for ever or until a date.
- Arrow keys move the day, Page Up and Page Down the month, week or day, T goes
  to today, Ctrl+1, 2, 3 change the view.
- **Import and export** reads `.ics` files from Downloads, Documents, the
  desktop and the home folder, and writes all events as one file to Documents.
  `.ics` files can also be opened from Files or dropped on the window.

Events are kept in `~/.local/share/nukeos/calendar.ics`, an ordinary iCalendar
file (RFC 5545) that only the user can read; a copy of it is a backup. Times
are wall-clock times: nine o'clock stays nine o'clock in another time zone.
Imported times are converted to local time.

Limits: no reminders, no changes to a single repeat of a series (delete removes
every repeat), no rules such as "every second Tuesday". Such an event is
imported once, on its first day, and the app says so. If the events file itself
holds something the app cannot read in full, it shows what it can and saves
nothing, so that nothing is lost.

Qt 6 Quick on the design kit (`applications/nuke-ui`). Built by
`build/scripts/blfs/98-apps.sh`. MIT.

## Development

Build as `applications/weather/README.md` shows; `-D NUKE_CALENDAR_TESTS=ON`
adds `tst_event` and `tst_store`. `--view month|week|day` opens a view, `--window-size <W>x<H>`
sets the size, `NUKE_CALENDAR_NOW=2026-12-10T10:20` stops the clock. Set
`XDG_DATA_HOME` to try it without touching your own events.
