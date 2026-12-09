# Nuke OS

**An independent Linux distribution for x86_64 PCs, built entirely from
source.** Every program in the image is compiled by this project's own
toolchain from pinned, checksum-verified upstream sources, following
[Linux From Scratch](https://www.linuxfromscratch.org/) 13.1 (systemd) and
Beyond Linux From Scratch 13.1. It is not a rebrand of another distribution.

Dark, fast and quiet: a Wayland desktop (LXQt on the labwc compositor) in
Nuke OS's own "Ion" look, no telemetry, a hardened base, and a graphical
installer.

![Nuke OS desktop: the Ion Night wallpaper and the Reactor Islands dock](docs/screenshots/preview-desktop.jpg)

<sub>Configuration preview, not a screenshot of the 0.3.0 ISO: the v0.2.1
live system with this repository's desktop configuration applied.</sub>

> [!WARNING]
> **Alpha software.** **0.3.0** (the "Ion" desktop overhaul) is out as the
> pre-release
> [**v0.3.0-alpha.1**](https://github.com/albertnuke/nuke-os/releases/tag/v0.3.0-alpha.1).
> Its ISO boots to the live desktop in QEMU under both BIOS and UEFI; real
> hardware is still mostly untested (one user report from a laptop, which led
> to the 0.2.1 fixes). Start the live system before installing, keep backups,
> don't put sensitive data on it, and read the [known issues](#known-issues).

## Contents

- [The new look](#the-new-look)
- [Release](#release)
- [Features](#features)
- [System requirements](#system-requirements)
- [Download and flash a USB stick](#download-and-flash-a-usb-stick)
- [Install](#install)
- [Known issues](#known-issues)
- [Roadmap](#roadmap)
- [Build it yourself](#build-it-yourself)
- [Documentation](#documentation)
- [Contributing and security](#contributing-and-security)
- [License and credits](#license-and-credits)

## The new look

"Ion" is dark graphite glass on a luminous electric-blue field, with one
accent colour, Ion Blue, for whatever is selected or focused. The
wallpapers, logo and icons are original; the widget and panel themes are
generated during the build from Kvantum's KvAdaptaDark and LXQt's dark
theme. All of
it lives in [`branding/`](branding/README.md).

| | |
|---|---|
| ![The launcher: a search field, category chips and a grid of apps](docs/screenshots/preview-launcher.jpg) | ![A terminal window and the dock with two running apps](docs/screenshots/preview-windows.jpg) |
| **Launcher**: "Search anything", categories as chips, apps as a grid. | **Windows**: rounded corners, a small centred title; running apps sit on the dock's orbit rail. |
| ![The login screen: a stacked clock above a glass card](docs/screenshots/preview-login.jpg) | |
| **Login screen**: a large stacked clock over a glass card. | |

<sub>Like the desktop above, these are configuration previews on v0.2.1,
not screenshots of the 0.3.0 ISO. In the launcher and windows previews the
network icon in the tray is still nm-tray's grey fallback tile; the fix (`nm-tray-start`,
see [CHANGELOG.md](CHANGELOG.md)) came later and shows in the desktop
preview at the top. The login screen is a live
preview of the login theme; the lock screen's matching clock needs a
patched swaylock, so it is not shown.</sub>

- **Reactor Islands dock**: floating shapes instead of a bar. A round
  launcher "core" with the Nuke logo, an island of pinned apps, a thin orbit
  rail on which running apps sit as glass chips (the focused one in Ion
  Blue), and a status island with the tray, volume and the time over the
  date.
- **Icon theme "Nuke"**: original icons for apps, folders, devices, file
  types, settings and the tray, on top of Papirus-Dark for everything else.
- **Launcher and run dialog**: Nuke OS's own menu categories, favourites,
  and a large centred search field for Super+Space.
- **Login and lock screens** with the same stacked clock (hours over
  minutes); the lock screen shows a thin ring only while you type.
- **Windows and widgets**: 14 px rounded windows with thin line buttons,
  rounded Qt widgets (Kvantum), pill-shaped selections, a rounded focus
  ring, and the same palette in the boot menu, boot splash, installer,
  notifications and terminal.
- **Welcome window** at the first login of an installed system, and
  keyboard shortcuts: Super for the menu, Super+T terminal, Super+E files,
  Super+L lock, Super+arrows to snap windows (full list in
  [docs/GETTING-STARTED.md](docs/GETTING-STARTED.md)).

<details>
<summary>Screens from the v0.2.1 build (the previous look)</summary>

These were captured on the built 0.2.1 ISO, before the Ion overhaul.

| Installer | Nuke Software |
|---|---|
| ![Installer](docs/screenshots/installer.png) | ![Nuke Software](docs/screenshots/software.png) |
| **Wi-Fi** | **Displays** |
| ![Wi-Fi](docs/screenshots/wifi.png) | ![Displays](docs/screenshots/displays.png) |

</details>

## Release

The current release is the pre-release **Nuke OS 0.3.0 Alpha 1**, tag
[`v0.3.0-alpha.1`](https://github.com/albertnuke/nuke-os/releases/tag/v0.3.0-alpha.1).

| | |
|---|---|
| Image | `NukeOS-x86_64.iso`, 1,640,871,936 bytes (about 1.64 GB) |
| Checksum file | `NukeOS-x86_64.iso.sha256` |
| SHA-256 | `7cfd72ccfa3a04747ec0c5dba05f9ea29d2306bf417aca19fc7c38f55585ad89` |
| Volume label | `NUKEOS_01` |
| Kernel | Linux 6.18.66 LTS |
| Tested | boots to the live desktop (autologin as `nuke`) in QEMU under both BIOS and UEFI; real hardware mostly untested |

It ships LXQt 2.4 on labwc 0.20 (Wayland), the Calamares 3.4.3 installer
("Nuke Installer"), the Ion look with the KvNuke Kvantum theme, Flatpak 1.18
with Flathub, and the `nuke` command and the Nuke Software store for apps.

The `main` branch has moved on since the release: it already contains work
for 0.4 (pacman 7.1.0 in the build and a packaging stage) that is **not in
the 0.3.0 ISO** and has not been built into any released image.

## Features

- **Desktop:** LXQt 2.4 on labwc 0.20 (Wayland), XWayland for X11 apps,
  SDDM login, Qt 6.11; Inter and JetBrains Mono fonts.
- **Installer:** Calamares 3.4.3 ("Nuke Installer") in the Nuke OS theme:
  erase a disk (tested) or partition by hand; install alongside another
  system is offered but not yet tested; ext4; UEFI and BIOS; GRUB lists other
  systems (Windows). No disk encryption yet.
- **Applications:** Flatpak 1.18 with Flathub, through **Nuke Software**
  (search, install, update, remove) or the `nuke` command
  (`nuke install firefox`). Apps install for your account without a
  password. Both handle Flatpak apps from Flathub only; they do not update
  the base system.
- **Hardware:** Linux 6.18 LTS configured from a mainstream distribution
  kernel (about 6,350 driver modules), linux-firmware, Intel laptop audio
  firmware (SOF), early CPU microcode (Intel and AMD; untested on real CPUs),
  Mesa 26.1 (OpenGL for AMD, Intel, NVIDIA nouveau and virtual GPUs; Vulkan
  for AMD, Intel and virtual GPUs, not NVIDIA), hardware video decoding
  (VA-API),
  NetworkManager with Wi-Fi, BlueZ, PipeWire sound.
- **Desktop services:** **Wi-Fi** (click the network icon), **Displays**
  for several monitors (arrange, resolution, scale, rotation; the layout
  comes back when the monitors are plugged in again), USB drives from the
  file manager, Trash, Bluetooth (`bluetoothctl`), sound, a lock screen.
- **Security:** default-deny firewall, hardened kernel and sysctls, AppArmor
  and Landlock enabled, root account locked (sudo for the first user),
  minimal setuid programs, a lock screen on idle and suspend. See
  [SECURITY.md](SECURITY.md).
- **Privacy:** no telemetry or tracking, no connectivity checks, the hostname
  is not sent over DHCP, randomised Wi-Fi MAC addresses, no location lookups
  in the installer. See [docs/PRIVACY.md](docs/PRIVACY.md).
- **Stability:** compressed swap in RAM (zram) and systemd-oomd.

Not there yet: Secure Boot, disk encryption, updates for the base system
(apps update through Flathub). pacman 7.1.0 is in the repository for 0.4, not
in the 0.3.0 release, and there is no package repository yet. See [KNOWN_ISSUES.md](KNOWN_ISSUES.md) and
[ROADMAP.md](ROADMAP.md).

## System requirements

| To run or install Nuke OS | |
|---|---|
| Computer | 64-bit **Intel or AMD** PC, UEFI or legacy BIOS. Apple Silicon Macs and other ARM computers cannot run it. |
| Memory | 2 GB of RAM, 4 GB recommended (the installer requires 2 GB) |
| Disk | 10 GB for the installed system (the installer requires it) |
| USB stick | 2 GB or more; it is erased |
| Firmware | **Secure Boot turned off** (Nuke OS is not signed for it yet) |
| Virtual machine | Tested in QEMU only (VirtualBox, VMware and GNOME Boxes are untested): attach the ISO as a CD, give it 4 GB of RAM, enable EFI for a UEFI install |

The build fails if the ISO is larger than 2 GiB (2,147,483,648 bytes);
GitHub accepts release files under 2 GiB. The 0.3.0 ISO is 1,640,871,936
bytes (about 1.64 GB).

## Download and flash a USB stick

### 1. Download and check the image

From the
[v0.3.0-alpha.1 release](https://github.com/albertnuke/nuke-os/releases/tag/v0.3.0-alpha.1),
download `NukeOS-x86_64.iso` and `NukeOS-x86_64.iso.sha256` into the same
folder and check the download. The result must say `OK`, or on Windows the two
values must match.

| System | Command, run in that folder |
|---|---|
| Linux | `sha256sum -c NukeOS-x86_64.iso.sha256` |
| macOS | `shasum -a 256 -c NukeOS-x86_64.iso.sha256` |
| Windows (PowerShell) | `Get-FileHash .\NukeOS-x86_64.iso`, then compare the `Hash` with the value in `NukeOS-x86_64.iso.sha256` (or in [Release](#release)); case does not matter |

The SHA-256 of the 0.3.0 ISO is
`7cfd72ccfa3a04747ec0c5dba05f9ea29d2306bf417aca19fc7c38f55585ad89`.

### 2. Write it to a USB stick

The ISO is a hybrid image: GRUB's `grub-mkrescue` gives it El Torito boot
records for BIOS and for UEFI (x86_64 and 32-bit) plus a partition table, so
the same file boots from a CD or, written to the whole stick, from USB. The
0.3.0 ISO boots to the live desktop in QEMU under both BIOS and UEFI. The
image must be written onto the whole stick; copying the `.iso` file onto
the stick does not work. **Everything on the stick is erased.**

- **Windows:** [Rufus](https://rufus.ie/). Select the stick and the ISO,
  click *Start*, and choose **Write in DD Image mode** when Rufus asks.
- **Windows, macOS or Linux:** [balenaEtcher](https://etcher.balena.io/).
  Choose *Flash from file*, then the stick, then *Flash*.
- **macOS, in Terminal:** find the stick with `diskutil list` (for example
  `/dev/disk4`; check the size, because **the wrong disk number erases that
  disk**), then:

  ```bash
  diskutil unmountDisk /dev/disk4
  ```

  ```bash
  sudo dd if=NukeOS-x86_64.iso of=/dev/rdisk4 bs=4m
  ```

- **Linux:** find the stick with `lsblk` (for example `/dev/sdb`; check it
  twice), then:

  ```bash
  sudo dd if=NukeOS-x86_64.iso of=/dev/sdX bs=4M status=progress oflag=sync
  ```

## Install

1. **Prepare the computer.** Turn off **Secure Boot** in the firmware setup.
   Keeping Windows? Write down your BitLocker recovery key first and turn
   off Windows' *Fast Startup*.
2. **Start the live system.** Plug in the stick, switch the computer on and
   press its boot-menu key right away, then pick the stick (on UEFI
   computers, the entry starting with **UEFI:**).

   | Make | Boot menu | Firmware setup |
   |---|---|---|
   | Acer | F12 (enable "F12 Boot Menu" in setup first) | F2 |
   | ASUS | Esc (laptops), F8 (desktops) | F2 or Del |
   | Dell | F12 | F2 |
   | HP | Esc, then F9 | Esc, then F10 |
   | Lenovo | F12 or Fn+F12; the small Novo button on IdeaPads | F1 (ThinkPad), F2 (IdeaPad) |
   | MSI | F11 | Del |
   | Microsoft Surface | hold Volume Down while pressing Power | hold Volume Up while pressing Power |
   | Framework | F12 | F2 |
   | Other desktops | F12, F11 or F8 | Del or F2 |

3. **Try it.** Choose **Try Nuke OS**. The desktop runs from the stick and
   changes nothing on the computer's disks. Check Wi-Fi, sound, the
   touchpad, the brightness keys and the screen. If the picture is garbled
   or black, restart and choose **Safe Graphics Mode**.
4. **Install.** Double-click **Install Nuke OS** on the desktop. *Erase
   disk* is the tested choice and **deletes everything on that disk**;
   *Install alongside* is offered but not yet tested. The account you create
   is the administrator (`sudo`); the root account stays locked.
5. Restart and remove the stick when the screen goes dark.

Step-by-step details and troubleshooting: [docs/INSTALL.md](docs/INSTALL.md).
Something not working on your computer? Open a
[hardware report](https://github.com/albertnuke/nuke-os/issues/new?template=hardware.md)
with its make and model: reports from real hardware are the most useful
contribution right now.

## Known issues

The main ones for 0.3.0; the full list is in
[KNOWN_ISSUES.md](KNOWN_ISSUES.md).

- **0.3.0 is an alpha pre-release.** Expect bugs; real hardware is mostly
  untested.
- **Kernel and library security fixes are behind.** 0.3.0 ships Linux
  6.18.66. Upstream Linux 6.18.67 fixes a large number of kernel security
  issues (CVEs) that affect 6.18.66, and some library versions are one
  release behind their security fixes. 0.3.1 (in progress) updates the kernel
  to 6.18.67 and refreshes those libraries. There is no base-system update
  mechanism yet, so getting 0.3.1 means downloading a new ISO.
- **The live session is open to anyone at the computer.** It logs in
  automatically as the user `nuke`, which has no password and passwordless
  `sudo`, so anyone with access to the computer while the live session is
  running has full control of it. This applies only to the live session:
  an installed system uses the password you set in the installer, and its
  root account is locked.
- **Don't put sensitive data on a live or installed alpha system.**

## Roadmap

Everything below is planned, not released. Details in
[ROADMAP.md](ROADMAP.md).

| Version | Planned |
|---|---|
| 0.3.1 | security and kernel update (in progress) |
| 0.3.2 | the Nuke design kit and Nuke Weather |
| 0.4 | the pacman package repository and system updates through `nuke install` / `nuke update` |
| 0.5 | Nuke Browser and the core apps |

## Build it yourself

The build runs inside an isolated Lima virtual machine on an **Apple
Silicon Mac** and never touches the host's disks: the target system lives on
the VM's own virtual disk. Native x86_64 Linux hosts are planned, not yet
supported.

| Build host | |
|---|---|
| Machine | Apple Silicon Mac (arm64) with [Homebrew](https://brew.sh/) |
| Tools | `lima` and `qemu` (`brew install lima qemu`), Python 3 |
| Build VM | Debian 13, 14 vCPUs, 16 GiB RAM, 160 GiB sparse disk ([`tools/lima/nukeos-builder.yaml`](tools/lima/nukeos-builder.yaml); lower `cpus`/`memory` for smaller Macs) |
| Time | several hours for a clean build (the chroot runs x86_64 code under Rosetta) |

```bash
brew install lima qemu
```

```bash
make all
```

`make all` runs every stage in order: `vm`, `check` (LFS host
requirements), `download` (every source checked against its pinned SHA-256,
plus the upstream MD5, SHA-256 or GPG signature where one exists), the
`toolchain` and `base` LFS stages, the `desktop` BLFS batches, the `kernel`,
`configure`, `iso` and `test`. Each step is checkpointed, so a stopped build
resumes where it left off; `make status` shows progress. The result is in
`build/output/`: `NukeOS-x86_64.iso`, `NukeOS-x86_64.iso.sha256`,
`SHA256SUMS`, an SBOM (`SBOM.json`) and build and test reports.

More tests: `make test-desktop` (graphical session in QEMU), `make
test-install` (installs onto a blank virtual disk and boots it), `make
security` (static checks of the security baseline). The quick static checks
that CI runs need no build: `bash tests/build/<name>.sh`.

See [docs/BUILDING.md](docs/BUILDING.md) for the stages, checkpoints and
debugging, [ARCHITECTURE.md](ARCHITECTURE.md) for how the pieces fit, and
[docs/RELEASE.md](docs/RELEASE.md) for publishing a release.

## Documentation

| | |
|---|---|
| [docs/INSTALL.md](docs/INSTALL.md) | installing on a PC or in a VM |
| [docs/LIVE.md](docs/LIVE.md) | the live system and its boot options |
| [docs/GETTING-STARTED.md](docs/GETTING-STARTED.md) | first steps and keyboard shortcuts |
| [KNOWN_ISSUES.md](KNOWN_ISSUES.md) | every known limitation |
| [BUILD_STATUS.md](BUILD_STATUS.md) | what is built and tested, with evidence |
| [ROADMAP.md](ROADMAP.md) | milestones and what comes next |
| [ARCHITECTURE.md](ARCHITECTURE.md) | how the build and the system fit together |
| [docs/BUILDING.md](docs/BUILDING.md) | building from source |
| [branding/README.md](branding/README.md) | the Ion look: palette, artwork, themes |
| [SECURITY.md](SECURITY.md) | security baseline and reporting vulnerabilities |
| [docs/PRIVACY.md](docs/PRIVACY.md) | what the system does and does not send |
| [CHANGELOG.md](CHANGELOG.md) | changes per release |
| [CONTRIBUTING.md](CONTRIBUTING.md) | reporting bugs and contributing |

## Contributing and security

Bug reports, hardware reports and feature requests are welcome as GitHub
issues; [CONTRIBUTING.md](CONTRIBUTING.md) says what to include and how
changes are made. Please report security vulnerabilities privately, as
described in [SECURITY.md](SECURITY.md#reporting-a-vulnerability), not in a
public issue.

## License and credits

The Nuke OS build system, configuration, artwork (wallpapers, logo, icon
theme), tests and documentation are released under the **MIT License**
([LICENSE](LICENSE)). The Kvantum theme KvNuke is a recoloured KvAdaptaDark
and stays GPL-3.0-or-later like its source
([branding/README.md](branding/README.md)). Each program in the image keeps its own upstream
license: see [LICENSES/README.md](LICENSES/README.md),
[`packages/sources/licenses.tsv`](packages/sources/licenses.tsv) and the
SBOM published with each release.

Nuke OS is built on the work of many projects, among them:

| Project | Used for | License (as declared upstream, recorded in `licenses.tsv`) |
|---|---|---|
| [Linux From Scratch / BLFS](https://www.linuxfromscratch.org/) 13.1 | the build instructions | instructions MIT; the books' text (CC BY-NC-SA 2.0) is not redistributed here |
| Linux 6.18 LTS | kernel | GPL-2.0-only WITH Linux-syscall-note |
| systemd | init and services | LGPL-2.1-or-later AND GPL-2.0-or-later |
| GRUB 2.14 | boot loader, hybrid ISO | GPL-3.0-or-later |
| Plymouth | boot splash | GPL-2.0-or-later |
| labwc, wlroots | Wayland compositor | GPL-2.0-only; MIT |
| Qt 6.11 | toolkit | LGPL-3.0-only OR GPL-2.0-only OR GPL-3.0-only |
| LXQt 2.4 (liblxqt, lxqt-panel, lxqt-session, ...) | desktop | LGPL-2.1-or-later |
| pcmanfm-qt, QTerminal | files, terminal | GPL-2.0-or-later |
| Kvantum | Qt widget style engine | GPL-3.0-or-later |
| Papirus icon theme | icons the Nuke theme does not draw | GPL-3.0-only |
| Adwaita | cursors | LGPL-3.0-only OR CC-BY-SA-3.0 |
| Inter, JetBrains Mono | fonts | OFL-1.1 |
| SDDM | login manager | GPL-2.0-or-later |
| swaylock, swayidle | lock screen, idle handling | MIT |
| NetworkManager, nm-tray | networking, tray icon | GPL-2.0-or-later AND LGPL-2.1-or-later; GPL-2.0-or-later |
| PipeWire | sound | MIT |
| Mesa | graphics drivers | MIT |
| Calamares | installer | GPL-3.0-or-later |
| Flatpak | applications from Flathub | LGPL-2.1-or-later |

The licenses above are upstream declarations, not a legal audit.
