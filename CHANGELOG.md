# Changelog

## 0.3.2 Alpha (development build), released 2026-12-11 as pre-release v0.3.2-alpha.1: Nuke apps (wave 1)

Built and published as the GitHub pre-release
[v0.3.2-alpha.1](https://github.com/albertnuke/nuke-os/releases/tag/v0.3.2-alpha.1)
on 2026-12-11. The first wave of Nuke OS's own apps, on a new design kit,
and upstream apps in Nuke OS's colours. Tested in QEMU with the BIOS and
UEFI install tests; real hardware has not been tested. Reviewed by SENTINEL
(NUKE-021, verdict GO WITH NOTES; notes N1-N3 are fixed in this release).

### Security
- **7-Zip 26.06** (was 26.02 during development; SENTINEL N1):
  CVE-2026-125742 (LZX decoder heap out-of-bounds write via a crafted
  multi-volume CAB, CVSS 7.8, fixed in 26.06) and CVE-2026-104086 (SquashFS
  handler uninitialised memory disclosure, CVSS 5.5, fixed in 26.03). Both
  need the user to open a crafted archive. The tarball is pinned by the BLFS
  MD5 and SHA-256.

### Added
- **Design kit Nuke.Ui**: a QML module (Qt 6 Quick) with the colours, sizes
  and controls the Nuke apps share (`applications/nuke-ui`,
  `branding/design-kit.md`).
- **Welcome Center** on the design kit (replaces the 0.3.0 Welcome window
  under the same program name), with Get apps and Credits ("Made by Albert",
  https://github.com/albertnuke).
- **Weather**: current conditions, the next 24 hours and 7 days for the
  cities you choose, data from Open-Meteo (no key; your location is never
  looked up; see `docs/PRIVACY.md`). In the dock and the menu's favourites
  of new accounts.
- **System Monitor**: processor, memory and processes, read from `/proc`.
- **Settings**: one window for the system's settings (Super+I), with an
  opt-in **Reset desktop layout** that backs up a user's dock, Files and
  labwc files and replaces them with those of a new account.
- **Calendar**: month, week and day with local events, `.ics` import and
  export; nothing online.
- **Screenshot**: whole screen, part of it or a window, with grim and the
  Print keys; pictures go to `Pictures/Screenshots`.
- **Clock**: world clocks, a timer and a stopwatch.
- **Notes**: plain text notes that save as you type.
- **Update Notifier** ("System Updates"): says how updates work before 0.4;
  no network requests.
- **Text Editor**: FeatherPad 1.6.4 in Nuke OS's colours, with hunspell and
  the en_CA, en_US and fr_CA dictionaries.
- **Image Viewer**: LXImage-Qt 2.4.0 (its imgbb.com Upload is taken out of
  the menu).
- **Archives**: lxqt-archiver 1.4.0 with 7-Zip 26.06 (zip, 7z and tar files;
  7-Zip built without its RAR code).
- **Calculator**: Qalculate! (qalculate-qt 5.13.0, libqalculate 5.13.2);
  exchange rates are downloaded only when the user agrees.

### Changed
- **Nuke Terminal**: QTerminal under a new name and icon, with a light
  colour scheme to choose; the program and its Ion defaults are unchanged.
- **Files**: PCManFM-Qt named "Files", with larger icons and more room
  (new accounts).
- **New dock layout for new accounts only**: the new dock and the Files
  settings are installed to `/etc/skel` (step `nuke-layout` in
  `build/scripts/blfs/98-apps.sh`); `/etc/xdg/lxqt/panel.conf` keeps the
  0.3.0 dock, so existing accounts keep theirs unless their user chooses
  Reset desktop layout in Settings.
- **FeatherPad replaces the nano Text Editor** as "Text Editor" in the
  menu, the dock of new accounts and as the default for text files; nano's
  launcher stays, hidden, for accounts whose dock refers to it (including
  the 0.3.0 dock in `/etc/xdg`).
- **Default applications** (`/etc/xdg/mimeapps.list`): text files open in
  FeatherPad, images in LXImage-Qt, zip, 7z, tar and compressed files in
  lxqt-archiver, `.ics` files in Calendar. A user's own choice still wins.

## 0.3.1 Alpha (development build), released 2026-12-10 as pre-release v0.3.1-alpha.1: security refresh

Built and published as the GitHub pre-release
[v0.3.1-alpha.1](https://github.com/albertnuke/nuke-os/releases/tag/v0.3.1-alpha.1)
on 2026-12-10: `NukeOS-x86_64.iso`, 1,655,693,312 bytes, SHA-256
`9dd535a1fb9931fdc7fa06daf57d024a7d33ba4e55ae07f51e5f441982fb04d2`
(volume label `NUKEOS_01`). A security refresh of 0.3.0 that follows the
SENTINEL post-release review of v0.3.0-alpha.1 (2026-12-08, verdict PASS
WITH NOTES; finding numbers F1-F16 below are that review's). Tested in QEMU:
BIOS and UEFI live boots, install tests BIOS 27/27 and UEFI 29/29,
`check-config` 25/26 (machine-id-blank is expected to fail on a booted
system). Real hardware has not been tested. It also adds a native x86_64
Linux build host, on which 0.3.1 was built.

### Security
- **Linux 6.18.67 LTS** (was 6.18.66; F1, HIGH). Per OSV, cross-checked
  against the upstream ChangeLog, 6.18.67 fixes 319 CVEs that affect 6.18.66
  (drm, net, bpf, Bluetooth, mm, smb client, ...). OSV lists a further 195
  CVEs affecting 6.18.66 with no 6.18.x fix yet; 6.18.67 does not close them.
  Both amdgpu patches in `kernel/patches/` are still needed and still apply.
- **libxml2 2.15.4** (was 2.15.3; F2): CVE-2026-86138, -86139, -86140,
  -86142, -86143, -86144 (overflows in dict.c, uri.c, valid.c, xpointer,
  xinclude, xmlIO; NVD 7.3-8.0).
- **expat 2.11.0** (was 2.8.3; F3): CVE-2026-66046, -115506, -113351,
  -117610, -118370, -76957, -76956 (mostly denial of service on crafted XML,
  one signed integer overflow in `storeAtts()`).
- **SQLite 3.55.0** (was 3.53.4; F4): CVE-2026-119373 and -119374 (FTS5
  heap overflows, fixed in 3.54.0; FTS5 is enabled here), CVE-2026-119586
  (sqlite3 CLI `.recover`, through 3.54.1).
- **PCRE2 10.49** (was 10.47 in 0.3.0; F5, SENTINEL S1). Fixed in 10.48:
  CVE-2026-89161 (JIT, NVD 7.8); CVE-2026-89157 (32-bit only, not applicable
  to x86_64). Fixed in 10.49: CVE-2026-103111 / GHSA-r9hj-j2rw-4q3m (JIT
  out-of-bounds write, CVSS 7.6). The tarball is pinned by SHA-256 and
  GPG-verified with the key already vendored in `packages/keys/`.
- **rsync 3.5.2** (was 3.5.0; F11): CVE-2026-119741 (sender-side denial of
  service; no rsync daemon is enabled).
- **GRUB 2.14, CVE-2025-61662** (F6): checked, not affected. GRUB 2.14 already
  contains the upstream fix (commit 8ed78fd), so no patch is needed; see
  `security/advisories/CVE-2025-61662.md`. Confirmed by SENTINEL.
- Source integrity for the updates: Linux and libxml2 have upstream SHA-256
  entries (kernel.org `sha256sums.asc`, GNOME `.sha256sum`); expat, PCRE2
  and rsync are checked by their upstream GPG signatures (three keys added
  to `packages/keys/`, fingerprints taken from upstream pages); SQLite
  publishes only a SHA3-256, which was compared by hand and is recorded in
  `sources.list` (the entry is pinned SHA-256, `tofu`).
- **Firewall** (F10): reloading `nftables.conf` replaces only
  `table inet nuke_filter` instead of `flush ruleset` (other tools' tables,
  e.g. Flatpak, libvirt, Docker, survive; stopping the service deletes only
  our table); the loopback anti-spoof rules now match the **source**
  (`ip saddr 127.0.0.0/8`, `ip6 saddr ::1` on non-loopback interfaces, before
  conntrack accepts a flow) instead of the destination. Two new static checks
  in `tests/security/check-config.sh`.
- **Initramfs** (F9): the `root=` value is no longer interpolated into
  `bash -c` (it was executed as shell code); it is passed as an argument.
  The kernel command line is split without pathname expansion.
- **Package signatures**: the packaging stage signs every package and the
  repository database with an ephemeral per-build GnuPG key (created in the
  build's work directory, deleted afterwards, never in the image or the
  repository) and registers the image's package database with pacman at
  `SigLevel = Required` / `LocalFileSigLevel = Required` against a
  throwaway keyring that trusts only that key (was `SigLevel = Never`).
  Limit: the key does not outlive the build, so these signatures are not yet
  a trust anchor for updates; a persistent release key remains 0.4 work.
  The image's `/etc/pacman.conf` sets no `SigLevel`, so pacman's built-in
  default (signatures required) applies.
- `/usr/share/alsa` is owned by root (F14: 1,172 entries had the build host's
  uid/gid 50501); alsa-ucm-conf is extracted with `--no-same-owner`.
- `/usr/share/icons/Nuke` is owned by root (SENTINEL S2: its 499 files had
  uid/gid 1000 from the build checkout); the icon theme is copied with
  `--no-preserve=ownership`.
- Kernel banner: built as `nukeos@nukeos` (KBUILD_BUILD_USER/HOST) instead
  of the build VM's user and host name (F16).

### Build
- Stages re-verify their sources (F13): `toolchain`, `base`, `desktop` and
  `kernel` depend on `make verify`; `unpack()` and `src()` check every
  tarball and patch against its SHA-256 pin before use and stop on a
  mismatch or a missing pin; the pin file is mounted read-only inside the
  chroot; the strip scratch file uses `mktemp -d` instead of the fixed
  `/tmp/nuke-strip`.
- Fixed a build hang: `grep PATTERN $(find ...)` in the glibc and binutils
  steps read standard input when `find` matched nothing; it now reads
  `/dev/null`.
- rsync 3.5.2 is built with `--disable-idn`: its new IDN support needs
  libidn2, which is not in the image.
- **Native x86_64 Linux build host**: `make NUKE_HOST=native
  LIMA="sudo /path/to/runner --" NUKE_XCC=0 ...` runs every stage in a
  Debian 13 x86_64 build root through an operator-supplied runner, without
  Lima, Rosetta or the swap file (docs/BUILDING.md). The Lima/macOS path is
  the default and unchanged.
- `BUILD_REPORT.md` states the actual build host (it said Apple Silicon, Lima
  and Rosetta for a native build) and records the git commit (SENTINEL S3,
  partial: `SHA256SUMS` coverage and signing are unchanged).

### Not changed (still open from the review)
- No base-system update path (F7), MD5-only upstream checks for most LFS/BLFS
  sources (F8), build tools in the image (F12), no detached signature for the
  ISO checksum (F15), GNU tar and coreutils CVEs without upstream fixes (F11).

## 0.3.0 Alpha (development build), released 2026-12-08 as pre-release v0.3.0-alpha.1: desktop overhaul

Built and published as the GitHub pre-release
[v0.3.0-alpha.1](https://github.com/albertnuke/nuke-os/releases/tag/v0.3.0-alpha.1)
on 2026-12-08: `NukeOS-x86_64.iso`, 1,640,871,936 bytes, SHA-256
`7cfd72ccfa3a04747ec0c5dba05f9ea29d2306bf417aca19fc7c38f55585ad89`
(volume label `NUKEOS_01`). The ISO boots to the live desktop in QEMU under
both BIOS and UEFI; installing 0.3.0 to disk has not been tested. The number
0.3.0 (first planned as 0.2.2) is a development build toward the 0.3
milestone, which is still in progress (ROADMAP.md). A post-release security
review (SENTINEL, 2026-12-08) led to the 0.3.1 refresh above.

### Security
- Linux 6.18.66 LTS (was 6.18.65), OpenSSL 4.0.4 (was 4.0.1), curl 8.23.0
  (was 8.21.0).
- Backported upstream security fixes: glibc 2.44 (10 patches), Python
  3.14.7 (12 patches), GLib 2.88.3 (3 patches), sudo 1.9.17p2
  (CVE-2026-35535, hand-ported). Each patch directory has a README with the
  upstream commits.
- Sources: a download fails when a source has no SHA-256 pin (no trust on
  first use); 16 of the 36 sources without upstream integrity data now have
  an upstream SHA-256 or GPG signature (keys pinned by fingerprint in
  `packages/keys/`); intltool and libndp are fetched over HTTPS.
- The installed system removes the live-session setup files, so booting it
  with `nuke.live` cannot create the passwordless live account.

### Added
- **Welcome window** at the first login on the installed system (not in
  the live session; in the menu everywhere): install (live only), Wi-Fi, Displays, Software, Settings, a getting-started guide with
  the keyboard shortcuts (`/usr/share/doc/nukeos/GETTING-STARTED.md`).
- **Keyboard shortcuts**: Super opens the menu, Super+E files, Super+T /
  Ctrl+Alt+T terminal, Super+Space run, Super+I settings, Super+P displays,
  Super+L lock, Super+arrows snap/maximize, Super+Shift+arrows move to the
  next screen, microphone mute key.
- **New look "Ion"**: dark graphite glass on a luminous electric-blue
  wallpaper (original artwork: an orb holding the Nuke core cell, light
  ribbons; three variants, the darker "Ion Night" is the default, also
  behind GRUB and the login screen). Ion Blue accent
  everywhere: selections, primary buttons, focus, progress.
- **"Reactor Islands" dock**: separate floating shapes instead of a bar. A
  round launcher "core" (the Nuke logo with an orbit and electron), a glass
  island of pinned apps, a thin orbit rail on which running apps sit as glass
  chips (the focused one Ion Blue with an orbit-arc mark), and a status
  island: tray, volume, and the clock as time over a small date.
- **Icon theme "Nuke"**: original icons (`branding/icons/make-icons.py`) for
  apps, launcher categories, folders and places, devices, file types,
  settings modules, dialogs, and tray and status glyphs drawn on a 16 px
  grid, including the icon names nm-tray uses (taken from its source). Everything else comes from
  Papirus-Dark, which it inherits; folders keep Papirus' blue.
- **Network icon at the first login**: nm-tray started by the session at
  boot sometimes showed its own grey fallback tile instead of a themed icon.
  It now starts through `/usr/lib/nukeos/nm-tray-start`, which waits for the
  tray, checks the icon nm-tray publishes and restarts it, at most three
  times (after 5, 15 and 40 s), only while it shows the tile. Shown working
  in a configuration preview; not yet confirmed on a built image.
- **Launcher**: "Search anything", Nuke OS's own menu categories as pill
  chips, apps as a grid of 48 px icons, pre-filled favourites; the run
  dialog (Super+Space) opens in the middle of the screen as a large search
  field. Alt+Tab shows window thumbnails.
- **Login screen** with a big stacked clock (hours over minutes, light
  digits sized to the screen, the date small on top) on a glass card; the
  **lock screen** shows the same stacked clock (swaylock clock patch, new
  `clock-font` option) with a thin ring only while typing. Boot menu (glass
  card, selection pill), boot splash (Ion halo, rounded progress bar),
  installer, notifications (top right, 18 px cards), terminal and Welcome
  window in the same palette.
- **Qt widgets in the Ion shapes**: 8 px rounded buttons, fields and combo
  boxes, blue pill selection in lists and menus, the current tab a blue
  pill, round-ended blue progress bars and sliders with a white knob, thin
  pill scroll bars, no accent frame around whole file views, a rounded focus
  ring (Kvantum KvNuke, `kvantum/kvnuke-ion.py`).
- **Text Editor** (nano) as the default for text files; GTK and GSettings
  dark defaults (blue accent).
- Installer: two more slides; each slide now stays 6 s instead of 2 s.

### Changed
- Windows: 14 px rounded corners, title bar in the window colour with a
  small centred title, thin line minimize/maximize/close glyphs on the right
  with round hover pills, readable inactive titles, a larger
  soft shadow; new windows open centred; snapped windows keep a 10 px gap.
- Panel clock: 24-hour with a leading zero and the date; the terminal opens
  at 980x600 (was 600x400).

### Fixed
- LXQt's labwc autostart ran swaybg and wlopm, which are not installed, and
  a second swayidle; its root menu could start a second LXQt session; the
  window keys for featherpad and screengrab pointed at missing programs.
- The panel loaded the X11-only system tray; pcmanfm-qt named the
  elementary icon theme, lxqt-archiver and lxsudo, none of them installed;
  the title bar layout asked for a window icon although labwc is built
  without window icons. KNOWN_ISSUES still said nmtui was missing.
- No more "running for the first time" and (on machines without a battery)
  "No battery!" notifications from Power Management at the first login.
- The application menu's own styling never applied (its rules targeted the
  panel button, not the menu window).
- The "Install Nuke OS" autostart entry was not a valid Desktop Entry (a
  quoted `sh -c` line in `Exec=`); it now runs a small helper script.

### Build and tests
- Hard 2 GiB limit on the ISO (`NUKE_ISO_MAX_BYTES`): `make iso` fails and
  moves an oversized image aside. `NukeOS-x86_64.iso.sha256` is now written
  next to the ISO (`sha256sum -c` format), besides `SHA256SUMS`.
- Patch loops fail when an expected patch is missing; build guards fail
  when the pattern they check finds nothing.
- New static tests in `tests/build/` (run in CI): ISO size gate, ISO label
  and file name consistency, lock-screen contrast, tray icon names,
  `nm-tray-start`. The desktop boot test now also requires the network icon
  to be a Nuke glyph.
- Version 0.3.0. New README with screenshots of the configuration preview.

## 0.2.1 Alpha (development build)

Fixes for problems found on the first real computer that ran Nuke OS.

### Added
- **Wi-Fi window** (Nuke Wi-Fi): a click on the network icon in the panel
  lists the networks in range. Connect, with a password dialog (WPA, WPA2,
  WPA3-Personal; open and OWE networks directly), disconnect, forget, hidden
  networks, Wi-Fi on/off. **Advanced…** and the new **Network connections**
  menu entry open nmtui (now built) for work and school networks (802.1X),
  static addresses and saved connections.
- **Displays** (Nuke Displays): arrange several monitors by dragging,
  resolution, refresh rate, scale, rotation, turning screens on and off. A
  change is reverted after 15 seconds unless kept, and a kept layout is saved
  for that set of monitors and restored at login and on re-plug (kanshi).
  Replaces LXQt's monitor settings in the menu, which cannot configure labwc.
- wlr-randr, kanshi (with libscfg), nmtui (with popt, S-Lang, newt);
  wpa_supplicant with access-point mode (Wi-Fi hotspots).

### Fixed
- The network applet never started: nm-tray installed its autostart entry
  under `/usr/etc`. `make security` now fails if anything is installed there.
- A click on the network icon did nothing: a tray applet cannot open a
  pop-up on Wayland (nm-tray issue 72). It opens the Wi-Fi window instead.
- Saving a Wi-Fi network asked for an administrator password, which the live
  user does not have. Administrators may now change network connections from
  their own active session without one (a polkit rule; SECURITY.md).
- A second monitor stayed black: pcmanfm-qt put every desktop on the first
  screen with Qt 6.11.2 and later (upstream fix 1e47f660, applied).

### Tests
- The desktop test finds the applet's icon in the panel, clicks it, and
  joins a WPA2 network in the Wi-Fi window with the keyboard (two virtual
  radios, one an access point), checking the address it gets.
- A fifth desktop run with two monitors: the desktop on both screens, a
  layout applied and saved in Displays, then restored by kanshi after being
  changed.
- Thermal and fan drivers are checked in every desktop run.

## 0.2 Alpha — exit criteria met 2026-11-29 (QEMU only)

Published as a development build (pre-release `v0.2.0-alpha-dev`, 2026-11-29):
the tested ISO from the clean-checkout build, with its sources.

### Added
- `make xcc`: a native-speed GCC 16.2 + binutils 2.47 for the chroot, whose
  output `make xcc-check` proves byte-identical to the chroot compiler's
  (17 checks). Compiles C 8× and C++ 2.7× faster than under Rosetta.
- `make desktop`: the desktop stage. 90 BLFS 13.1 packages in five batches:
  foundation libraries, X11 libraries, Wayland and input, graphics (LLVM 22,
  Mesa 26.1 with AMD/Intel/NVIDIA/virtual GPU drivers, Vulkan), and the
  compositor (wlroots 0.20, labwc 0.20.3, XWayland 24.1, DejaVu fonts). Each
  package is one checkpoint with its own log, file manifest and hardening flags.
- Qt 6.11 (desktop modules, in `/usr`), LXQt 2.4 on Wayland (panel,
  pcmanfm-qt desktop and file manager, QTerminal, runner, notifications,
  policykit agent, power management, configuration center), polkit, UPower,
  Breeze icons, the freedesktop MIME database.
- Sound: ALSA (with UCM profiles), PipeWire + WirePlumber with PulseAudio
  compatibility and Bluetooth audio, pavucontrol-qt, the panel's volume control.
- Networking: NetworkManager (Wi-Fi via wpa_supplicant, GnuTLS), nm-tray applet,
  wireless regulatory database; replaces systemd-networkd on the desktop
  system. Privacy defaults: no connectivity checks, hostname not sent over
  DHCP, randomised Wi-Fi MAC addresses, IPv6 privacy addresses.
- Bluetooth: BlueZ (service enabled; `bluetoothctl`).
- Firmware: linux-firmware 20261124 (kernel.org signature verified),
  zstd-compressed, without ARM SoC and datacenter blobs (527 MB). The kernel
  loads compressed firmware and gains common Wi-Fi drivers (ath9k/10k/12k,
  rtw88/89 chips, rtl8xxxu, mt7921/7925, brcmsmac) and Bluetooth profiles.
- Nuke OS branding, all original artwork (branding/README.md):
  - logo and icons;
  - wallpaper "Nucleus";
  - Plymouth boot splash with the animated orbit;
  - GRUB menu theme;
  - SDDM login theme;
  - LXQt theme and palette, labwc window theme;
  - Breeze Dark icons, Adwaita cursors;
  - fastfetch with the Nuke logo (`neofetch` runs it).
- CPU, network, sensor and system-statistics panel plugins (libstatgrab,
  libsysstat, lm-sensors).
- Hardware support:
  - the kernel is configured from a mainstream distribution kernel's
    configuration (Arch Linux `linux-lts` for the same release) plus Nuke OS's
    hardening: about 6,350 driver modules instead of 320 (GPUs, Wi-Fi,
    Ethernet, laptop platforms, touchpads and touchscreens, Thunderbolt/USB4,
    sound, cameras, storage controllers, virtual machine guests);
  - two upstream amdgpu fixes for GPU job submissions failing under memory
    pressure;
  - Intel VMD built in (NVMe drives behind Intel RST);
  - early CPU microcode for Intel and AMD (`/boot/microcode.img`);
  - Intel Sound Open Firmware (laptop audio DSPs);
  - hardware video decoding (VA-API): Intel media driver (Broadwell and
    newer), the older Intel VA-API driver, and Mesa's for AMD and NVIDIA
    (nouveau);
  - drawing tablets (libwacom), `lspci` and `lsusb`.
- Lock screen: swaylock with a clock, matching the login screen; locks from
  the menu, Super+L, Ctrl+Alt+L, after 10 minutes idle and before suspend.
  An account without a password (the live user) is not locked, with a notice.
- A darker, more modern desktop:
  - the Kvantum widget style with the KvNuke theme (Qt applications);
  - Inter as the interface font, JetBrains Mono in the terminal;
  - Papirus-Dark icons with cyan folders;
  - a restyled panel (application menu with search, launchers, grouped
    windows) and notifications;
  - window frames with rounded corners, shadows and a flat dark title bar;
  - a redesigned login screen (clock, avatar, password field) and darker
    wallpaper, boot splash and terminal colours.
- Stability: compressed swap in RAM (zram) and systemd-oomd, which stops a
  runaway application before memory pressure stalls the whole system.
- Installer: Nuke Installer (Calamares 3.4.3) in the Nuke OS theme. Erase a
  disk, install alongside another system, or partition by hand; ext4 on GPT;
  UEFI (with the removable-media fallback loader) and BIOS; GRUB with the
  Nuke theme, early microcode and other systems (os-prober) in its menu. The
  user made in the installer administers with sudo; root stays locked. No
  telemetry module and no location lookup. Started from the live desktop or
  the boot menu's "Install Nuke OS".
- Applications: Flatpak 1.18 with Flathub preconfigured, desktop portals
  (LXQt), and two front ends: **Nuke Software**, a store in the Nuke OS theme
  (featured apps, search, installed, updates), and the `nuke` command
  (`nuke install firefox`, `nuke update`, ...). Apps install for the user,
  without a password. Nothing contacts Flathub until you use them.
- File manager services: USB drives and other disks mount for the logged-in
  user (udisks2), the Trash and trusted desktop launchers work (gvfs, local
  backends only). cryptsetup and device-mapper are installed.
- Laptops: the brightness keys work without setuid helpers (brightnessctl
  through logind); tap-to-click; volume keys through the panel.
- `make test-install`: installs the ISO with the real installer onto a blank
  virtual disk, boots the installed system and logs in.
- `tools/blfs-check-deps.py`: checks BLFS required dependencies of a batch
  before it is built.
- SDDM 0.21 graphical login on Wayland (greeter inside a locked-down labwc);
  the live system logs in automatically to "LXQt (Wayland)".
  "Advanced options > Try Nuke OS (text console only)" boots without it.
- `make test-desktop`: QEMU test of the graphical session with screenshots
  (standard VGA, virtio-gpu, Safe Graphics Mode): SDDM, LXQt panel, desktop,
  a QTerminal window, X11 through XWayland, and the login screen.
- `VERSION`: one file for the version shown everywhere ("0.2 Alpha
  (development)").
- Mozilla CA certificates (pinned to NSS 3.126) and curl.

### Changed
- The build VM has an 8 GiB swap file and logs crashed processes.
- A build step that hits a crash signal is retried once (NUKE-019).

### Fixed
- Found by the clean-checkout build of 0.2:
  - a clean build's MIME database lacked the types that libfm-qt and
    kcoreaddons install after it is built (a rebuilt tree had them by
    accident). The configure stage now regenerates the MIME, desktop and
    GSettings caches, and the desktop test checks the MIME database;
  - HarfBuzz's cairo helper and libva's GLX interface depended on build
    order; both are pinned off (nothing uses them);
  - resuming `make all` after chapter 7 stopped with "command not found";
  - two Rosetta faults on the build Mac stopped the build: a crashed child
    of a GLib tool (now retried like other crashes) and an empty entry in
    Rosetta's translation cache (now deleted before each stage; NUKE-019).
- `mkiso` died with SIGPIPE once several checkpoints were newer than the cached
  SquashFS (`find | head` under pipefail).
- Build processes inherited the chroot lock's file descriptor.
- Plymouth showed only boot messages: with a serial console on the kernel
  command line it forces text mode everywhere; the graphical entries pass
  `plymouth.ignore-serial-consoles`.
- GRUB theme fonts were not loaded (GRUB's `for` does not expand wildcards).
- UEFI Safe Graphics Mode showed a garbled screen once the GRUB menu became
  graphical: GRUB's own driver for QEMU's standard graphics card changed the
  display mode behind the firmware's back, and Linux used the firmware's stale
  mode. On UEFI GRUB now uses only the firmware's video drivers. The desktop
  tests now require the Nuke wallpaper's colours on screen, so a garbled
  picture fails (it used to pass).
- A Plymouth rebuild replaced the splash selection; it now lives in the
  configuration overlay, which is applied last.
- A fresh install's login screen preselected the bare labwc session (black
  screen after login); LXQt on Wayland is now the only session offered (the
  X11 session needed an X server that is not shipped).
- The SBOM listed lm-sensors without a license (its dashed version
  `3-6-2` was misread as part of the name).
- libdrm silently built without Intel support when built before libpciaccess,
  and cairo without X11 when built before the X libraries. The GPU and X11
  components are now required, so a missing dependency fails the build.

## 0.1 Alpha — exit criteria met 2026-11-27 (QEMU only)

### Added
- Isolated build environment: Lima VM (Debian 13 aarch64) with Rosetta x86_64
  emulation and AOT cache; project shared read-only into the chroot.
- Resumable build system: `make` targets, per-step logs, build-id-bound
  checkpoints, output validation, `make status`.
- Source manifest for LFS 13.1-systemd + BLFS/upstream extras with MD5/SHA-256
  verification and SHA-256 pinning; declared license table.
- LFS 13.1 toolchain (ch. 5–6) and base system (ch. 7–8) build scripts, with
  Linux-PAM, PAM-enabled shadow and systemd, sudo, nftables, ISO tooling.
- Linux 6.18.65 LTS kernel config: hardening options, LSM stack, signed and
  compressed modules, live-boot drivers built in, broad desktop/laptop drivers.
- Live ISO pipeline: `nuke-mkinitramfs`, live init (SquashFS + tmpfs overlay,
  to-RAM, media check), GRUB hybrid BIOS/UEFI menu with Try/Install/Safe
  Graphics/Recovery entries.
- Security baseline: default-deny nftables firewall, sysctl hardening, root
  locked, sudo/su via wheel, faillock, private homes, no core dumps, no SSH.
- Privacy defaults: no fallback DNS, hostname not sent via DHCP, IPv6 privacy
  addresses, empty machine-id.
- QEMU boot test harness (BIOS/UEFI × CD/USB, Recovery Mode), static security
  checks, SBOM/manifest/report generators.

### Changed
- ping, ping6 and traceroute use the `cap_net_raw` file capability instead of
  setuid root. Python's test suite is not shipped.
- Normal users get `/usr/sbin` in `PATH`.
- GRUB menu gains "Advanced options > Recovery Mode (serial console)".
- Boot tests mark a run INVALID if the host computer slept during it.
- Build log timestamps are UTC (`[nuke 23:45:17Z]`); chroot and VM lines
  used to mix UTC and local time.
- Downloads retry transient HTTP errors and fall back to the official LFS
  package mirror (checksums are still enforced).

### Fixed
- `BUILD_REPORT.md` listed "0 of 0" steps after a clean `make all`: it read a
  cache file that only `make status` writes. It now reads the checkpoints.
- A clean checkout needed hidden manual steps (VM path, preserving the cross
  compiler for the kernel). `make all` now runs with none; verified by a full
  clean-checkout build.
- NUKE-017: booting from a USB stick or disk stopped in the initramfs (wrong
  device chosen); all four boot modes now pass.
- Build steps running at the same time (kernel cross build on the VM next to a
  chroot build) shared `/work/src`, and one step's cleanup deleted the other's
  tree. Each step now uses its own `/work/src.<pkg>`.
- `mkiso`: the SquashFS cache check tripped `pipefail` on a first build.
- `grub-mkrescue` needs `unicode.pf2`: GPG-verified GNU Unifont (NUKE-016).
- Concurrent chroot sessions unmounted each other's mounts (lock + retries).
- NUKE-001: glibc built with `--enable-kernel=5.4` so `access()` works under
  Rosetta (which lacks `faccessat2`).
