# Nuke Settings

One window for the settings of Nuke OS (Super+I, the gear in the dock). It has
its own controls where Nuke OS needs them and opens the right tool for the
rest. Tiles whose program is not installed are left out.

| Page | Here | Opens |
|---|---|---|
| Appearance | dark or light, accent, reduce motion, wallpaper | desktop preferences, LXQt appearance |
| Displays | connected screens | Nuke Displays, brightness |
| Network | connections and addresses | Nuke Wi-Fi, `nmtui` |
| Sound and notifications | – | PulseAudio volume control, LXQt notifications |
| Keyboard and mouse | the desktop's shortcuts | LXQt input |
| Power | battery | LXQt power management, leave |
| Users | accounts | `passwd` in a terminal |
| Date, time and language | clock, time zone, automatic time | LXQt locale |
| Apps and startup | – | Nuke Software, default apps, startup, System Monitor, Welcome Center, LXQt's own settings window |
| About | version, computer, kernel | Credits |

What it writes, always for the current user unless noted:

- `~/.config/nukeos/ui.conf`: `theme`, `accent`, `reducedMotion`. Every open
  Nuke app follows at once.
- `~/.config/gtk-3.0/settings.ini` and `gtk-4.0/settings.ini`:
  `gtk-application-prefer-dark-theme` and `gtk-theme-name`, nothing else in
  them; and `color-scheme` and `gtk-theme` of `org.gnome.desktop.interface` in
  GSettings.
- Wallpaper: `pcmanfm-qt --set-wallpaper`.
- Time zone and automatic time, for the whole computer: `timedatectl`, which
  asks for a password through polkit.

The LXQt side (dock, Files, Terminal, title bars) has only a dark theme so far
and does not follow the light choice; the page says so.

Qt 6 Quick on the design kit (`applications/nuke-ui`). It makes no network
requests. Built by `build/scripts/blfs/98-apps.sh`. MIT.

## Development

Build as `applications/weather/README.md` shows; `-D NUKE_SETTINGS_TESTS=ON`
adds `tst_inifile`. `nuke-settings <page>` opens a page (`appearance`,
`display`, `network`, `sound`, `keyboard`, `power`, `users`, `time`, `apps`,
`about`), `--window-size <W>x<H>` sets the size, and
`NUKE_SETTINGS_WALLPAPERS=<dir>` names another wallpaper folder.
