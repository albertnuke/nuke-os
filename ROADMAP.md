# Nuke OS — Roadmap

Milestones from the master specification, with what each one must deliver and
its current status. A milestone is reached only when its exit criteria are
**tested**, not when its files exist.

| Milestone | Scope | Status |
|---|---|---|
| **0.1 Alpha** — bootable base OS | LFS 13.1 base, PAM/sudo/nftables, hardened 6.18 LTS kernel, hybrid live ISO (BIOS/UEFI, CD/USB), 4-entry boot menu, console live session, build system, docs | **reached in QEMU** — all six exit criteria met (2026-11-27); not yet tested on physical hardware |
| 0.2 Alpha — graphical desktop | Mesa/Vulkan, Wayland + labwc + XWayland, LXQt/Qt 6 shell, PipeWire/WirePlumber, NetworkManager + Wi-Fi, BlueZ, linux-firmware, make-ca, curl, Nuke theme/wallpaper/icons/cursor, SDDM or greetd login, lock screen, Plymouth splash, GRUB theme | **exit criteria met in QEMU** (2026-11-29; see below); development build published as pre-release `v0.2.0-alpha-dev`; real hardware: one user report from a laptop; the fixes are verified only in QEMU |
| 0.3 Alpha — graphical installer | Calamares (Qt 6) branded as Nuke Installer: GPT/EFI, auto/manual partitioning, ext4 + optional Btrfs, LUKS2, users, hostname, bootloader; tested only on disposable virtual disks | **in progress** — the installer ships (ext4, GPT, UEFI/BIOS, users, GRUB) and is install-tested in QEMU; open: LUKS2 (NUKE-022), Btrfs |
| 0.4 Alpha — packages & apps | pacman/libalpm, makepkg recipes for every package, signed repositories (stable/testing/development), base rebuilt with full hardening flags, `nuke` CLI, Flatpak + Flathub + portals, Sober/Steam/Discord/Spotify/Firefox via Flatpak | **in progress** — Flatpak, Flathub, portals, the `nuke` command and Nuke Software ship; system updates (pacman, packages, signed repository): started 2026-11-29 (plan below); open: makepkg recipes, base updates (NUKE-023) |
| 0.5 Beta — integrated system | Nuke Settings, Files, Terminal, Monitor, Software, Update, Security; AppArmor profiles; Btrfs snapshot rollback | planned |
| 0.9 RC | integration and stability testing, full native-hardware test suites (NUKE-002), real-hardware matrix | planned |
| 1.0 | stable release once the release criteria are met; Secure Boot evaluated | planned |

A version number names the milestone a build works toward, not one it has
reached: the `VERSION` stage stays "Alpha (development)" until that
milestone's scope is tested. 0.3.0 (built and released as pre-release
v0.3.0-alpha.1 on 2026-12-08) works toward 0.3, which is in progress, as do
0.3.1 (a security refresh of 0.3.0 with kernel 6.18.67, released as
pre-release v0.3.1-alpha.1 on 2026-12-10) and 0.3.2 (the Nuke apps, wave 1;
released as pre-release v0.3.2-alpha.1 on 2026-12-11).

| Build | Status |
|---|---|
| 0.3.0 | built and released 2026-12-08 as pre-release v0.3.0-alpha.1 (boot-tested in QEMU, BIOS and UEFI) |
| 0.3.1 | built and released 2026-12-10 as pre-release v0.3.1-alpha.1 (tested in QEMU: BIOS and UEFI live boots, install tests BIOS 27/27 and UEFI 29/29): security refresh after the SENTINEL review of v0.3.0-alpha.1 (Linux 6.18.67, libxml2 2.15.4, expat 2.11.0, SQLite 3.55.0, PCRE2 10.49, rsync 3.5.2, firewall/initramfs/build fixes, signed packages in the packaging stage); first build on a native x86_64 host (CHANGELOG.md) |
| 0.3.2 | built and released 2026-12-11 as pre-release v0.3.2-alpha.1 (tested in QEMU: BIOS and UEFI install tests): Nuke apps wave 1 on the Nuke design kit, FeatherPad, LXImage-Qt, lxqt-archiver with 7-Zip 26.06, Qalculate! (CHANGELOG.md) |

## 0.1 Alpha exit criteria

1. `make all` builds the ISO from a clean checkout with no manual steps. **Met** (2026-11-27): a fresh
   `git clone` at 22b4235, built in a new VM (`make VM=nukeos-verify all`), ran every stage from host
   check to boot tests in one invocation and exited 0 after 2 h 21 min. 134/134 steps; all five boot tests
   pass on the resulting ISO; `make security` 23/23. An earlier attempt (at fee4012) stopped in the
   download stage on transient upstream HTTP errors, before anything was compiled; downloads now retry
   and fall back to the LFS package mirror (22b4235).
2. ISO boots to the live console under BIOS and UEFI, as CD and USB, in QEMU. **Met:** all four modes PASS, 15/15 checks each, on both the session-1 ISO and the clean-checkout ISO.
3. Recovery Mode reaches a root shell. **Met.**
4. Firewall active with default-deny inbound, hardening sysctls applied, root locked: verified by the boot test. **Met** (BIOS-CD run).
5. `make security` static checks pass. **Met** (23/23).
6. SBOM, package manifest, checksums, build/test reports generated. **Met.**

## 0.4 Alpha — system updates: plan

Exit criteria (all must be **tested**):

1. pacman is installed, and every file the build installs belongs to exactly
   one package in pacman's database (except generated caches, which hooks
   rebuild), so `pacman -Qk` finds the system complete.
2. The build turns each package step into a pacman package and the set into a
   repository. Packages and the repository database are signed; the system
   refuses unsigned or wrongly signed ones.
3. `nuke update` (and an Updates page in Nuke Software) updates the system from
   the repository: rebuilds the initramfs after a kernel update, refreshes
   caches and the boot menu, and asks for a restart when needed.
4. QEMU test: install a release, publish a newer package set to a test
   repository, update with `nuke update`, reboot, and pass the desktop and
   install checks again; a tampered package is refused.
5. All 0.2 checks still pass.

Steps:

1. pacman 7.1 in the build (signature-checked source).
2. File ownership: measure overlaps between the per-package file manifests
   and fix them (files written by several steps, configuration files that
   must be kept on update).
3. A packaging stage: manifests to `.pkg.tar.zst` packages (`.PKGINFO`,
   `.MTREE`), the image's local database, a repository with `repo-add`.
4. Signing: an isolated test key for development and tests, never committed.
   The release key, and where the public repository is hosted, are decisions
   for the project owner.
5. pacman hooks: initramfs and boot menu after kernel updates; MIME, desktop,
   GSettings, font and icon caches; systemd reloads.
6. `nuke update`, the Updates page, and the QEMU update test.

## 0.2 Alpha — exit criteria and progress

Exit criteria (all must be **tested**):

1. `make all` builds the desktop ISO from a clean checkout with no manual steps.
2. In QEMU (standard VGA and virtio-gpu, BIOS and UEFI) the live ISO boots
   to a graphical login (SDDM) and into an LXQt session on the labwc
   compositor, with a panel, file manager and terminal; X11 applications run
   through XWayland; Safe Graphics Mode works.
3. Audio (PipeWire + WirePlumber) and networking (NetworkManager) are
   running in the session; Bluetooth (BlueZ) and redistributable firmware are
   installed.
4. Nuke branding: theme, wallpaper, icons, cursor, GRUB theme, boot splash.
5. All 0.1 checks still pass (boot matrix, `make security`).

Progress, by desktop-stage batch (`build/scripts/blfs/`):

| Batch | Contents | Status |
|---|---|---|
| xcc | native-speed GCC for the chroot | **tested** (`make xcc-check` 17/17, byte-identical output) |
| 10 foundation | CA certificates, ICU, libxml2, curl, font libraries, GLib, HarfBuzz (13) | **compiled** |
| 20 X11 libraries | Xorg Libraries, XCB, xcb-utilities, cairo, Pango (48) | **compiled** |
| 30 Wayland and input | libdrm, Wayland, xkbcommon, libinput, libseat, libdisplay-info (11) | **compiled** |
| 40 graphics | CMake, LLVM/Clang, SPIR-V, Vulkan loader, Mesa, libepoxy (14) | **compiled** |
| 50 compositor | XWayland, wlroots, labwc, DejaVu fonts (7) | **tested**: labwc session + XWayland in QEMU (`make test-desktop` 4/4) |
| 60 Qt 6 | NASM, libjpeg-turbo, Qt 6.11 (desktop modules), Extra CMake Modules (4) | **compiled** |
| 70 LXQt | LXQt 2.4 on Wayland with KF6 parts, polkit, UPower, Breeze icons, MIME database (49) | **tested**: panel, desktop, QTerminal in QEMU |
| 80 login | SDDM 0.21 on Wayland, live autologin (1) | **tested**: autologin and login screen in QEMU |
| 88 Bluetooth | libical, BlueZ (2) | **compiled**: service installed and enabled; it starts only with a Bluetooth controller, which QEMU lacks |
| 90 audio | ALSA (+ UCM), Lua, SBC, libsndfile, libpulse, PipeWire, WirePlumber, pavucontrol-qt (9) | **tested**: PipeWire + WirePlumber running in the session |
| 91 network | libnl, GnuTLS, wpa_supplicant, iw, regulatory database, NetworkManager, nm-tray (11) | **tested**: NetworkManager running and connected (wired, in QEMU) |
| 93 firmware | linux-firmware 20261124, zstd-compressed, pruned (1) | **compiled**: installed; loading untested (QEMU needs none) |
| 95 branding | cursors, panel-plugin libraries, Plymouth, fastfetch, Nuke artwork and themes (9) | **tested**: GRUB theme, boot splash, desktop, login screen, fastfetch |
| 94 drivers | lspci/lsusb, Intel VA-API drivers (media driver, gmmlib, legacy driver), libwacom (7) | **compiled**: installed; video decoding needs real hardware |
| 96 lock screen | swaylock (clock patch), swayidle, nuke-lock (3) | **tested**: refuses without a password; locks via logind; wrong password rejected; right one unlocks |
| kernel | Arch `linux-lts` 6.18.65 configuration as the base (6,352 modules), amdgpu fixes, early microcode | **tested**: boots all modes; hardware itself untested |
| 97 installer | Calamares 3.4.3, kpmcore, KF6 parts, yaml-cpp, disk tools (dosfstools, efibootmgr, ntfs-3g, rsync, os-prober), brightnessctl (16) | **tested**: `make test-install` installs onto a blank virtual disk and boots it |
| 98 applications | Flatpak 1.18, OSTree, GnuPG, AppStream (+Qt), gdk-pixbuf, GStreamer, portals, Nuke Software, `nuke` (30) | **tested**: Flathub configured, the store and `nuke` run in the session |
| 99 storage | udisks2, libblockdev, cryptsetup, LVM2/device-mapper, gvfs (local backends) and their libraries (13) | **tested**: trash, trusted launcher, disks seen by udisks2 |

Status of the exit criteria, in QEMU (`make test-desktop`, 54 checks per run;
the 0.1 boot matrix; `make security`):

1. **Met** (2026-11-29): a fresh clone built in a new VM with `make VM=nukeos-verify all`,
   nothing done by hand. Not in one uninterrupted run: it stopped four times on build faults
   (two Rosetta problems, resuming after chapter 7, stale shared caches), each fixed in the
   repository before `make all` was run again. Its ISO passes boot 5/5, desktop 4 × 54/54,
   install UEFI 29/29 and BIOS 27/27, `make security` 23/23 (BUILD_STATUS.md).
2. **Met:** each run boots through SDDM (live autologin) into LXQt on labwc
   and checks the panel, pcmanfm-qt as the desktop, a QTerminal window, an
   X11 client through XWayland and the login screen, on standard VGA and
   virtio-gpu, BIOS and UEFI, and Safe Graphics Mode.
3. **Met in QEMU:** PipeWire, WirePlumber and NetworkManager run in the
   session; BlueZ is installed and enabled; firmware is installed. Wi-Fi, Bluetooth radios and
   firmware loading need real hardware (NUKE-020).
4. **Met:** wallpaper, icons, cursor, Qt widget style, fonts, LXQt and labwc
   themes, SDDM theme, lock screen, GRUB theme and boot splash; each is
   checked on screen.
5. **Met:** boot matrix 5/5, `make security` 23/23.

`packages/manifests/desktop-0.2-required.tsv` (from `tools/blfs-deps.py`) is the
BLFS *required* dependency closure the batches are planned from. The GNOME
xdg-desktop-portal backend and its GTK 4/libadwaita/Rust chain are not
planned for 0.2; only the LXQt and wlr portal backends are.

## Phase map (specification §29 → milestones)

| Phase | Milestone |
|---|---|
| 1 Project initialization | 0.1 ✔ structure, docs, isolated VM, checkpoints |
| 2 LFS foundation | 0.1 |
| 3 Core system | 0.1 |
| 4 First bootable ISO | 0.1 |
| 5 Graphics and desktop | 0.2 |
| 6 Graphical installer | 0.3 |
| 7 Package management | 0.4 |
| 8 Native applications | 0.4–0.5 |
| 9 Application ecosystem | 0.4–0.5 |
| 10 Security validation | continuous; formal review at 0.5 and 0.9 |
| 11 Branding and optimization | 0.2 onward |
| 12 Release preparation | 0.9–1.0 |
