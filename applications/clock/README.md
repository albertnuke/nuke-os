# Nuke Clock

The time here and in other cities, a timer and a stopwatch. Nothing is online:
the time zones are the system's own.

- **World**: add a city with + (Ctrl+N). A light face means day there (7 to 19
  o'clock), a dark one night. Cities with no time zone of their own are not
  listed; pick the nearest large one.
- **Timer**: choose a length with the arrows, the mouse wheel, the arrow keys or
  a ready-made length. At the end the window comes forward, a notification
  stays until it is closed, and a chime plays (`pw-play`, part of PipeWire).
- **Stopwatch**: L takes a lap; the fastest and the slowest are marked.
- Ctrl+1, 2, 3 change the view.

The timer runs only while the window is open or minimized; closing the window
asks first. Time asleep counts, but a sleeping computer does not wake up for
it. That is also why there are no alarms: an alarm that depends on an open
window and a computer that is awake would be a promise the app cannot keep.

The cities are kept in `~/.config/nukeos/clock.conf`. `sounds/make-timer.py`
makes the chime.

Qt 6 Quick on the design kit (`applications/nuke-ui`). Built by
`build/scripts/blfs/98-apps.sh`. MIT.

## Development

Build as `applications/weather/README.md` shows; `-D NUKE_CLOCK_TESTS=ON` adds
`tst_timekeeping`. `--view world|timer|stopwatch` opens a view, `--window-size
<W>x<H>` sets the size, `NUKE_CLOCK_NOW=2026-12-10T15:20:40Z` stops the world
clocks.
