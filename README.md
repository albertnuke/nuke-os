# Nuke OS

**An independent Linux distribution for x86_64 PCs, built entirely from
source.** Every program in the image is compiled by this project's own
toolchain from pinned, checksum-verified upstream sources, following
[Linux From Scratch](https://www.linuxfromscratch.org/) 13.1 (systemd) and
BLFS 13.1. It is not a rebrand of another distribution.

Dark, fast and quiet: a Wayland desktop (LXQt on labwc), no telemetry, a
hardened base, and an installer.

![Nuke OS desktop](docs/screenshots/desktop.png)

| Login | Lock screen |
|---|---|
| ![Login screen](docs/screenshots/login.png) | ![Lock screen](docs/screenshots/lock.png) |
| **Installer** | **Nuke Software** |
| ![Installer](docs/screenshots/installer.png) | ![Nuke Software](docs/screenshots/software.png) |

> **Status: alpha.** Nuke OS boots, installs and runs in virtual machines
> (QEMU: BIOS and UEFI, standard and virtio graphics), where it is tested
> automatically: live desktop, installation onto a blank disk, the installed
> system, security checks. **It has not yet been tested on real hardware.**
> Applications install and update from Flathub, but the base system itself
> has no update channel yet. Try it in a VM or on a spare machine; keep
> backups. See [KNOWN_ISSUES.md](KNOWN_ISSUES.md) before installing.

## What you get

- **Desktop:** LXQt 2.4 on the labwc Wayland compositor, XWayland for X11
  apps, SDDM login, Qt 6.11. A dark theme throughout: Kvantum widget style,
  Papirus icons, Inter and JetBrains Mono fonts, rounded window frames.
- **Installer:** Calamares 3.4 ("Nuke Installer") in the Nuke OS theme:
  erase a disk or partition by hand (tested), or install alongside another
  system (offered, not yet tested); ext4; UEFI and BIOS; GRUB with other
  systems (Windows) in its menu. No disk encryption yet.
- **Applications:** Flatpak with Flathub: **Nuke Software**, the store
  (search, install, update, remove), or the `nuke` command
  (`nuke install firefox`). Apps install for your account without a
  password.
- **Hardware:** Linux 6.18 LTS configured from a mainstream distribution
  kernel (about 6,350 driver modules), linux-firmware, Intel laptop audio
  firmware (SOF), early CPU microcode (Intel and AMD), Mesa 26.1 (AMD, Intel,
  NVIDIA nouveau, virtual GPUs; Vulkan), hardware video decoding (VA-API),
  NetworkManager with Wi-Fi, BlueZ, PipeWire sound.
- **Security:** default-deny firewall, hardened kernel and sysctls, AppArmor
  and Landlock enabled, root account locked (sudo for the first user),
  minimal setuid programs, a lock screen on idle and suspend. See
  [SECURITY.md](SECURITY.md).
- **Privacy:** no telemetry or tracking, no connectivity checks, the hostname
  is not sent over DHCP, randomised Wi-Fi MAC addresses, no location lookups
  in the installer. See [docs/PRIVACY.md](docs/PRIVACY.md).
- **Desktop services:** USB drives mount from the file manager or the panel
  (udisks2), Trash, Bluetooth (`bluetoothctl`), sound, Wi-Fi, a lock screen.
- **Stability:** compressed swap in RAM (zram) and systemd-oomd; every build
  is boot-, desktop- and install-tested in QEMU.

## Try or install it

1. Download `NukeOS-x86_64.iso` and `SHA256SUMS` from the release page and
   check the download: `sha256sum -c SHA256SUMS`.
2. Write the ISO to a USB stick (all data on the stick is erased), or start
   it in a virtual machine.
3. Boot from it. **Secure Boot must be off**: Nuke OS is not signed for
   Secure Boot yet.
4. Choose **Try Nuke OS** for the live desktop, or **Install Nuke OS**.

Step-by-step instructions, requirements and troubleshooting:
[docs/INSTALL.md](docs/INSTALL.md).

**Requirements:** a 64-bit Intel or AMD PC (UEFI or BIOS), 2 GB RAM (4 GB
recommended), 10 GB disk. Apple Silicon Macs (M1 and later) and other ARM
machines are not supported.

## Build it yourself

The build runs in an isolated virtual machine (Lima) on an Apple Silicon Mac
and never touches the host's disks. A complete build from a clean checkout is
one command:

```bash
brew install lima qemu
```

```bash
make all
```

See [docs/BUILDING.md](docs/BUILDING.md) for requirements, the stages, and
how each one is checkpointed and verified.

## Documentation

| | |
|---|---|
| [docs/INSTALL.md](docs/INSTALL.md) | installing on a PC or in a VM |
| [docs/LIVE.md](docs/LIVE.md) | the live system |
| [KNOWN_ISSUES.md](KNOWN_ISSUES.md) | every known limitation |
| [BUILD_STATUS.md](BUILD_STATUS.md) | what is built and tested, with evidence |
| [ROADMAP.md](ROADMAP.md) | milestones and what comes next |
| [ARCHITECTURE.md](ARCHITECTURE.md) | how the build and the system fit together |
| [SECURITY.md](SECURITY.md) | security baseline and reporting vulnerabilities |
| [docs/PRIVACY.md](docs/PRIVACY.md) | what the system does and does not send |
| [CHANGELOG.md](CHANGELOG.md) | changes per release |
| [CONTRIBUTING.md](CONTRIBUTING.md) | reporting bugs and contributing |

## License

The Nuke OS build system, configuration, artwork and documentation are MIT
licensed ([LICENSE](LICENSE)). Each program in the image keeps its upstream
license; see [LICENSES/README.md](LICENSES/README.md) and the SBOM published
with each release.
