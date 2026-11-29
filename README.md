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
| **Wi-Fi** | **Displays** |
| ![Wi-Fi](docs/screenshots/wifi.png) | ![Displays](docs/screenshots/displays.png) |

> **Status: alpha.** Nuke OS boots, installs and runs in virtual machines
> (QEMU: BIOS and UEFI, standard and virtio graphics), where it is tested
> automatically: live desktop, installation onto a blank disk, the installed
> system, security checks. **It has not yet been confirmed on real
> hardware**: start the live system first to check your computer, and keep
> backups ([how to install](#install-it-on-your-pc)). Applications install and
> update from Flathub, but the base system itself has no update channel yet.
> See [KNOWN_ISSUES.md](KNOWN_ISSUES.md) before installing.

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
- **Desktop services:** **Wi-Fi** (click the network icon in the panel),
  **Displays** for several monitors (arrange, resolution, scale, rotation;
  the layout comes back when the monitors are plugged in again), USB drives
  from the file manager or the panel (udisks2), Trash, Bluetooth
  (`bluetoothctl`), sound, a lock screen.
- **Stability:** compressed swap in RAM (zram) and systemd-oomd; every build
  is boot-, desktop- and install-tested in QEMU.

## Install it on your PC

Nuke OS runs on ordinary 64-bit **Intel and AMD** laptops and desktops, with
UEFI or legacy BIOS firmware. Every build passes its install tests in virtual
machines, but it has **not yet been confirmed on real hardware**: run the live
system first to check your hardware, and back up anything you want to keep
before you install.

**You need:**
- a 64-bit Intel or AMD PC with 2 GB of RAM (4 GB recommended) and 10 GB of
  free disk space;
- a USB stick of 2 GB or more, which will be erased;
- Secure Boot turned off (step 3).

Apple Silicon Macs (M1 and later) and other ARM computers cannot run Nuke OS.

### 1. Download and check the image

From the [Releases page](https://github.com/albertnuke/nuke-os/releases),
download `NukeOS-x86_64.iso` and `SHA256SUMS` into the same folder and check
the download. The line for the ISO must say `OK`, or on Windows the two values
must match.

| System | Command, run in that folder |
|---|---|
| Linux | `sha256sum -c --ignore-missing SHA256SUMS` |
| macOS | `shasum -a 256 -c --ignore-missing SHA256SUMS` |
| Windows (PowerShell) | `Get-FileHash .\NukeOS-x86_64.iso`, then compare with the value in `SHA256SUMS` |

### 2. Write it to a USB stick

The image must be written onto the whole stick. Copying the `.iso` file onto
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

### 3. Prepare the computer

- **Keeping Windows on the same computer?**
  - Write down your BitLocker recovery key first: in your Microsoft
    account, *Devices* > *BitLocker recovery keys*. Changing firmware
    settings can make Windows ask for it.
  - Turn off *Fast Startup*: Control Panel > Power Options > *Choose what the
    power buttons do*.
- **Turn off Secure Boot.** Nuke OS is not signed for Secure Boot yet, and
  with it on the computer refuses to start Nuke OS.
  1. Open the firmware setup by pressing the key in the table below right
     after power-on.
  2. Find *Secure Boot*, usually under *Security*, *Boot* or
     *Authentication*, and set it to *Disabled*.
  3. Save and exit (often F10).

### 4. Start the live system

Plug in the stick, switch the computer on and immediately press its
boot-menu key, then choose the USB stick. On UEFI computers, pick the entry
starting with **UEFI:**.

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

From Windows you can also hold **Shift** while clicking *Restart*, then
choose *Use a device* and pick the USB stick.

In the Nuke OS menu, choose **Try Nuke OS**. The desktop runs from the stick
and changes nothing on the computer's disks. Before installing, check that
Wi-Fi (click the network icon in the panel), sound, the touchpad, the
brightness keys and the screen work. With a second monitor, arrange it in
**Displays** (in the menu under Preferences). If the picture is garbled or black, restart and choose
**Safe Graphics Mode**.

### 5. Install

Plug a laptop into power, then double-click **Install Nuke OS** on the
desktop.

1. **Location** and **Keyboard:** time zone, language and keyboard layout.
2. **Partitions:**
   - *Erase disk* puts Nuke OS on the whole disk and **deletes everything on
     it**. It is the tested choice.
   - *Install alongside* shrinks an existing system such as Windows to make
     room. This is offered but not yet tested, so back up first.
   - *Manual partitioning* is for experienced users.
3. **Users:** your name, user name, computer name and password. This account
   is the administrator (`sudo`), and the root account stays locked.
4. **Summary:** check what will happen to which disk, then click
   **Install**. It takes a few minutes.
5. Restart, and remove the USB stick when the screen goes dark.

The computer now starts Nuke OS. If Windows was found, the boot menu lists it
too. Install apps with **Nuke Software** or in a terminal
(`nuke install firefox`).

**Something not working on your computer?** Open a
[hardware report](https://github.com/albertnuke/nuke-os/issues/new?template=hardware.md)
with its make and model. Reports from real hardware are the most useful
contribution right now. Step-by-step details and troubleshooting are in
[docs/INSTALL.md](docs/INSTALL.md).

To try Nuke OS in a virtual machine instead (QEMU, VirtualBox, VMware, GNOME
Boxes), attach the ISO as a CD and give the VM 4 GB of RAM; enable EFI for a
UEFI install.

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
