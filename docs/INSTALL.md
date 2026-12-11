# Installing Nuke OS

Nuke OS is **alpha software**. 0.2.1 passed the recorded boot, desktop and
install tests in QEMU, BIOS and UEFI (`tests/results/`). 0.3.0 is out as the
[v0.3.0-alpha.1 pre-release](https://github.com/albertnuke/nuke-os/releases/tag/v0.3.0-alpha.1)
(`NukeOS-x86_64.iso`, 1,640,871,936 bytes, volume label `NUKEOS_01`). It was
boot-tested in QEMU (q35), live boot only: under BIOS (SeaBIOS) it reached
the GRUB menu in about 2 s and the live autologin as `nuke` in about 40 s;
under UEFI (OVMF/edk2) GRUB in about 4 s and the autologin in about 40 s; both
reached the LXQt/labwc live desktop. Installing 0.3.0 to disk has **not been
tested**, and `tests/results/` holds only the 0.2.1 results. 0.3.1 (a security
refresh of 0.3.0) is released as the
[v0.3.1-alpha.1 pre-release](https://github.com/albertnuke/nuke-os/releases/tag/v0.3.1-alpha.1)
(ISO 1,655,693,312 bytes); it was tested in QEMU: BIOS and UEFI live boots,
install tests BIOS 27/27 and UEFI 29/29. Real hardware:
one user report from a laptop; the fixes are verified only in QEMU. Before
installing on a computer you use: back up everything on it, and read
[KNOWN_ISSUES.md](../KNOWN_ISSUES.md).

## Requirements

- A 64-bit **Intel or AMD** PC, UEFI or legacy BIOS. Apple Silicon Macs
  (M1 and later), Chromebooks with ARM processors and other ARM machines
  cannot run Nuke OS.
- 2 GB of RAM (4 GB or more recommended).
- 10 GB of disk space for the installed system.
- A USB stick of 2 GB or more (everything on it is erased), or a virtual
  machine.
- **Secure Boot turned off** in the firmware settings. Nuke OS is not signed
  for Secure Boot yet; with Secure Boot on, the computer refuses to start it.

## 1. Download and check the image

Download `NukeOS-x86_64.iso` and `NukeOS-x86_64.iso.sha256` from the
[v0.3.0-alpha.1 release](https://github.com/albertnuke/nuke-os/releases/tag/v0.3.0-alpha.1),
put them in the same folder and check the download there:

```bash
sha256sum -c NukeOS-x86_64.iso.sha256
```

The result must say `OK`. On macOS use
`shasum -a 256 -c NukeOS-x86_64.iso.sha256`; on Windows, run
`Get-FileHash .\NukeOS-x86_64.iso` in PowerShell and compare the `Hash` with
the value in `NukeOS-x86_64.iso.sha256` (case does not matter).

The SHA-256 of the 0.3.0 ISO is
`7cfd72ccfa3a04747ec0c5dba05f9ea29d2306bf417aca19fc7c38f55585ad89`.

## 2. Make a bootable USB stick

The image is a hybrid ISO: write it to the whole stick, not to a partition,
and not by copying the file onto it.

- **Any system:** [balenaEtcher](https://etcher.balena.io/). (Ventoy and
  similar multi-ISO tools are untested with Nuke OS's live boot.)
- **Windows:** [Rufus](https://rufus.ie/), in "DD image" mode when it asks.
- **macOS:** find the stick with `diskutil list` (for example `/dev/disk4`;
  **double-check the size, the wrong number erases another disk**), then:

  ```bash
  diskutil unmountDisk /dev/disk4
  ```

  ```bash
  sudo dd if=NukeOS-x86_64.iso of=/dev/rdisk4 bs=4m
  ```

- **Linux:** find the stick's device name with `lsblk` (for example
  `/dev/sdb`; **double-check it, the wrong name erases another disk**), then:

  ```bash
  sudo dd if=NukeOS-x86_64.iso of=/dev/sdX bs=4M status=progress oflag=sync
  ```

- **Virtual machine:** attach the ISO as a CD-ROM. Only QEMU is tested;
  VirtualBox, VMware and GNOME Boxes are untested. Give the VM 4 GB of RAM
  and enable EFI if you want a UEFI install.

## 3. Boot the live system

1. If Windows stays on the computer, write down its BitLocker recovery key
   first (changing firmware settings can make Windows ask for it) and turn
   off Windows *Fast Startup* (Control Panel > Power Options > *Choose what
   the power buttons do*).
2. Turn **Secure Boot off** in the firmware setup (usually F2, Del, F1 or
   F10 right after power-on; then *Security*, *Boot* or *Authentication*).
3. Plug in the stick and open the computer's boot menu right after power-on:
   usually F12 (Acer, Dell, Lenovo, Framework, many desktops), Esc (ASUS
   laptops, HP then F9), F11 (MSI) or F8; on Microsoft Surface hold Volume
   Down while pressing Power. From Windows: hold Shift while clicking
   *Restart*, then *Use a device*.
4. Pick the USB stick (on UEFI machines, the "UEFI:" entry).
5. In the Nuke OS menu, choose **Try Nuke OS**. The live desktop runs from
   the stick; nothing on the computer's disks is changed.

Check that Wi-Fi, sound, the touchpad and the screen work before you install.
Wi-Fi: click the network icon in the panel, pick your network and type its
password. A second monitor: **Displays** in the menu (Preferences). If the picture is garbled or black,
restart and pick **Safe Graphics Mode**.

## 4. Install

Double-click **Install Nuke OS** on the live desktop (or choose
**Install Nuke OS** in the boot menu, which opens the installer by itself).

1. **Welcome:** the installer checks disk space, memory and power.
2. **Location:** time zone and language.
3. **Keyboard:** layout (type in the box to test it).
4. **Partitions:**
   - *Erase disk* — Nuke OS takes the whole disk. **Everything on it is
     deleted.**
   - *Install alongside* — shrinks an existing system (for example Windows)
     to make room. Back up first, and in Windows turn off BitLocker and Fast
     Startup before you start.
   - *Manual partitioning* — for experienced users. On UEFI machines Nuke OS
     needs an EFI system partition (FAT32, mounted at `/boot/efi`); reuse the
     existing one when installing next to Windows.
5. **Users:** your name, user name, computer name and password. This account
   can run administrator commands with `sudo` and its own password; the root
   account stays locked.
6. **Summary:** check the plan, then **Install**. Copying takes a few minutes.
7. **Finished:** restart and remove the USB stick when the screen goes dark.

## 5. First start

- The boot menu lists Nuke OS (and Windows, if it was found). It waits 3
  seconds.
- Log in with the password you chose. The screen locks after 10 minutes
  without input and before suspend; **Super+L** locks it at once.
- Wi-Fi: click the network icon in the panel (the **Wi-Fi** window). Work or
  school networks that ask for a user name, hidden networks and static
  addresses: **Advanced…** in that window, or **Network connections** in the
  menu.
- Several monitors: **Displays** in the menu. Drag the screens into place,
  then **Apply**; the layout is saved and comes back when the same monitors
  are connected.
- Sound: the speaker icon.
  Display brightness: the keyboard's brightness keys.
- `neofetch` (or `fastfetch`) in a terminal shows the system summary.

## What does not work yet

- The base system has no updates yet (milestone 0.4): it stays as
  installed. Applications, including web browsers, install and update from
  Flathub with Nuke Software or `nuke` (`nuke install firefox`).
- No disk encryption (LUKS) in the installer yet.
- No Secure Boot.
- NVIDIA GPUs use the open nouveau driver only (OpenGL, no Vulkan; no
  proprietary driver).
- Printers, scanners and fingerprint readers are not supported yet.

The full list, with workarounds: [KNOWN_ISSUES.md](../KNOWN_ISSUES.md).

## Troubleshooting

| Problem | Try |
|---|---|
| The computer does not boot from the stick | Turn off Secure Boot; pick the stick in the one-time boot menu; rewrite the stick in DD mode |
| Garbled or black screen | Restart, choose **Safe Graphics Mode** |
| No Wi-Fi networks listed | If the Wi-Fi window says no adapter was found, the chip's driver or firmware is missing: run `lspci -nnk` (or `lsusb`) in a terminal and report the Wi-Fi chip in an issue. If Wi-Fi is "switched off by a key or switch", press the laptop's Wi-Fi key (often Fn plus an antenna symbol) |
| A second monitor stays black or is in the wrong place | Open **Displays**, check that it is on, and drag it next to the other screen; **Apply**, then **Keep these settings** |
| No sound on an Intel laptop | Report the output of `aplay -l` and `lspci -k` in an issue |
| The installed system does not appear in the firmware boot menu | Some firmware only finds `\EFI\BOOT\BOOTX64.EFI`, which the installer also writes; choose that entry |
| Windows is missing from the boot menu | Windows can still be started from the firmware boot menu (F12 etc.) |
| The installer finds no disk | Look in the firmware for a SATA/storage mode of "RAID" or "Intel RST" without VMD; Nuke OS supports AHCI and Intel VMD. Changing the mode can stop an installed Windows from starting, so only do it on a disk you will erase |
| The fans never seem to spin | Normal at idle on many laptops: the laptop's own controller stops the fans below about 40–50 °C. Check with `sensors` (temperatures, and fan speed where the laptop reports it). If the temperature keeps rising under load while the fans stay off, report it with your laptop's make and model |
| Windows asks for a BitLocker recovery key | Enter the key from your Microsoft account (*Devices* > *BitLocker recovery keys*); it happens once after firmware settings change |

Report problems with your computer's make and model:
see [CONTRIBUTING.md](../CONTRIBUTING.md).
