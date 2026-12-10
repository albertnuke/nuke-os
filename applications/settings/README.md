# Nuke Settings

One window for the settings of Nuke OS (Super+I, the gear in the dock). It has
its own controls where Nuke OS needs them and opens the right tool for the
rest. Tiles whose program is not installed are left out.

| Page | Here | Opens |
|---|---|---|
| Appearance | dark or light, accent, reduce motion, wallpaper, reset desktop layout | desktop preferences, LXQt appearance |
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
- "Reset desktop layout": the four files below, and their backup.
- Time zone and automatic time, for the whole computer: `timedatectl`, which
  asks for a password through polkit.

The LXQt side (dock, Files, Terminal, title bars) has only a dark theme so far
and does not follow the light choice; the page says so.

## Desktop layout: new accounts, existing accounts, reset

A new layout is for new accounts. An existing account keeps its own until its
user chooses "Reset desktop layout" on the Appearance page.

| File in `~/.config` | How an account gets it | Later changes of the default |
|---|---|---|
| `labwc/rc.xml`, `labwc/menu.xml` | `startlxqtwayland` copies `/usr/share/lxqt/wayland/labwc` at the first login, only when `~/.config/labwc` does not exist | do not reach the account |
| `lxqt/panel.conf` (dock) | `useradd -m` copies `/etc/skel` | do not reach it |
| `pcmanfm-qt/lxqt/settings.conf` (Files, desktop, wallpaper) | `useradd -m` copies `/etc/skel` | do not reach it |

Accounts from 0.3.0 were made before `/etc/skel` had the last two. lxqt-panel
reads every key that the user has not changed from `/etc/xdg/lxqt/panel.conf`,
and Files reads `/etc/xdg/pcmanfm-qt/lxqt/settings.conf` as long as it has saved
nothing itself. So these two files stay as they were in 0.3.0
(`branding/lxqt/panel.conf`), and the new layout is only in `/etc/skel`
(`branding/lxqt/panel-new-accounts.conf`, `branding/pcmanfm-qt/new-accounts.sed`,
step `nuke-layout`). Put layout changes there, not in `/etc/xdg`.

The reset (`src/layoutreset.cpp`) copies the four files to
`~/.local/share/nukeos/layout-backups/<date>-<time>/` and then replaces them
with those of a new account. Each is replaced in one step, and if one fails the
others are put back. It stops without a change when a default is missing or when
one of the files is a symbolic link. It restarts nothing: the new layout is
complete after logging out and in. Files writes its settings when it ends, over
the new ones; a second copy in `layout-backups/at-next-login/` is therefore moved
into place by `/usr/lib/nukeos/finish-layout-reset`, which `startlxqtwayland`
runs before the desktop starts. What you change in Files or the wallpaper between
the reset and that login is lost.

To go back, log out and in once, then copy the files from the backup to
`~/.config` in a text console while the desktop is not running.

Qt 6 Quick on the design kit (`applications/nuke-ui`). It makes no network
requests. Built by `build/scripts/blfs/98-apps.sh`. MIT.

## Development

Build as `applications/weather/README.md` shows; `-D NUKE_SETTINGS_TESTS=ON`
adds `tst_inifile` and `tst_layoutreset`. `nuke-settings <page>` opens a page (`appearance`,
`display`, `network`, `sound`, `keyboard`, `power`, `users`, `time`, `apps`,
`about`), `--window-size <W>x<H>` sets the size, and
`NUKE_SETTINGS_WALLPAPERS=<dir>` names another wallpaper folder.
`NUKE_SETTINGS_SYSTEM_ROOT=<dir>` takes the default layout from `<dir>/etc/skel`
and `<dir>/usr/share/lxqt` (set `XDG_CONFIG_HOME` and `XDG_DATA_HOME` too, so that
your own files are not replaced).
