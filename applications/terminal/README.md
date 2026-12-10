# Nuke Terminal

Nuke Terminal is QTerminal (LXQt, GPL-2.0-or-later) with Nuke OS's defaults.
There is no code here; the parts are:

| Part | Where |
|---|---|
| Build | `build/scripts/blfs/70-lxqt.sh` (`qterminal`, unpatched) |
| Colour schemes `Nuke` (default) and `NukeLight` | `branding/qterminal/*.colorscheme` |
| Defaults (`/etc/xdg/qterminal.org/qterminal.ini`) | `branding/qterminal/qterminal.ini` |
| Name and icon in the menu | `branding/qterminal/nuke-terminal.sed`, `branding/icons/make-icons.py` |
| Window chrome | Kvantum theme KvNuke, `branding/kvantum/` |

The program is still `qterminal`. A user's own choices (right-click >
Preferences) are kept in `~/.config/qterminal.org/qterminal.ini` and win over
the defaults; the light colours are Preferences > Appearance > NukeLight.
