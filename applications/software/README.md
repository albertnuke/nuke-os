# applications/software — Nuke Software and the `nuke` command

Applications on Nuke OS are Flatpaks from [Flathub](https://flathub.org),
installed for the current user (no administrator password needed).

- `nuke` — command line: `nuke search`, `nuke install firefox`, `nuke remove`,
  `nuke update`, `nuke list`, `nuke run`. Run `nuke help`.
- Nuke Software (`src/main.cpp`) — the graphical store: Discover (featured
  apps and search), Installed, Updates. Qt 6 Widgets; the Flathub catalogue is
  read with AppStreamQt.
- `portals/` — desktop portal choice for the LXQt session.

Flathub is preconfigured from a pinned copy of its repository file
(`flathub.flatpakrepo`, in packages/sources/sources.list): adding it needs no
download. Nuke Software and `nuke` contact Flathub only when used (catalogue
refresh, installs, updates); nothing runs in the background. See
docs/PRIVACY.md.

Built by `build/scripts/blfs/98-apps.sh` (step `nuke-apps`).
