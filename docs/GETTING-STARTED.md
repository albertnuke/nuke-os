# Getting started with Nuke OS

Nuke OS runs the LXQt desktop on the labwc Wayland compositor. The dock at
the bottom holds the menu (the Nuke OS mark), pinned apps, open windows,
status icons (network, volume) and the clock. USB drives and other
removable media appear in the Files side pane.

## First steps

- **Wi-Fi**: click the network icon in the panel, or open **Wi-Fi** from the
  menu. Work and school networks: **Network connections**.
- **Screens**: **Displays** arranges monitors and sets resolution and scale.
- **Apps**: **Nuke Software** installs applications from Flathub. In a
  terminal: `nuke search NAME`, `nuke install NAME`, `nuke help`.
- **Look and feel**: **Settings** (Super+I) has the dark or light theme, the
  accent colour and the wallpaper, and leads to the sound, keyboard, power
  and other system settings. **Reset desktop layout** on its Appearance page
  goes back to the dock, Files view and shortcuts of a new account, after a backup.
- **Calendar**, **Clock**, **Notes**, **Weather**, **Calculator**, **System Monitor** and
  **Screenshot** are in the menu. Calendar and Notes keep what you write on this computer.
- **Live system only**: **Install Nuke OS** on the desktop puts the system on
  this computer's disk.

## Keyboard shortcuts

| Keys | Action |
|---|---|
| Super (alone) or Alt+F1 | open the menu |
| Super+E | files |
| Super+T, Ctrl+Alt+T, Super+Enter | terminal |
| Super+Space, Alt+F2 | run a command |
| Super+I | settings |
| Super+P | displays |
| Print | screenshot |
| Shift+Print | screenshot of a part of the screen |
| Alt+Print | screenshot of one window |
| Super+L, Ctrl+Alt+L | lock the screen |
| Super+D | show the desktop |
| Super+Left / Super+Right | snap the window to the left / right half |
| Super+Up / Super+Down | maximize / restore the window |
| Super+Shift+Left / Right | move the window to the next screen |
| Alt+Tab, Alt+Shift+Tab | switch windows |
| Alt+F4 | close the window |
| Alt+Space | window menu |
| Ctrl+Shift+R | reload the window manager settings |

Drag a window to the left or right screen edge to snap it, to the top edge to
maximize it. Volume, microphone mute and screen brightness keys work as
labelled.

The shortcuts live in `~/.config/labwc/rc.xml` (copied from
`/usr/share/lxqt/wayland/labwc/rc.xml` at your first login); edit that file
and press Ctrl+Shift+R to apply.

## Good to know

- Text files open in **Text Editor** (FeatherPad). In a terminal there are
  `nano` (Ctrl+O saves, Ctrl+X quits) and `vim`.
- **F2** in Text Editor checks the spelling, in Canadian English at first. For
  American English or French choose `en_US.dic` or `fr_CA.dic` in
  `/usr/share/hunspell` under Options, Preferences, Text, Spell Checking. `fr_CA`
  is the dictionary made in France: there is no separate one for Canadian French.
- Pictures open in **Image Viewer**, zip, 7z and tar files in **Archives**.
  Right-click files in Files to pack or unpack them. RAR files need an app
  from Nuke Software.
- The screen locks after 10 minutes without input and before suspend.
- Administration uses `sudo` in a terminal; the root account is locked.
- More: `LIVE.md`, `SECURITY.md` and `KNOWN_ISSUES.md` in
  `/usr/share/doc/nukeos/`.
