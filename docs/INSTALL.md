# Installing Nuke OS

Nuke OS is **alpha software**. It is tested automatically in virtual machines
(QEMU, BIOS and UEFI) on every build, but **not yet on real hardware**. Before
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

Download `NukeOS-x86_64.iso` and `SHA256SUMS` from the release page, put them
in the same folder and check the download:

```bash
sha256sum -c SHA256SUMS
```

The line for `NukeOS-x86_64.iso` must say `OK`. On macOS use
`shasum -a 256 -c SHA256SUMS`; on Windows,
`Get-FileHash NukeOS-x86_64.iso` in PowerShell, and compare with the file.

## 2. Make a bootable USB stick

The image is a hybrid ISO: write it to the whole stick, not to a partition,
and not by copying the file onto it.

- **Any system:** [balenaEtcher](https://etcher.balena.io/) or
  [Ventoy](https://www.ventoy.net/).
- **Windows:** [Rufus](https://rufus.ie/), in "DD image" mode when it asks.
- **Linux:** find the stick's device name with `lsblk` (for example
  `/dev/sdb`; **double-check it, the wrong name erases another disk**), then:

  ```bash
  sudo dd if=NukeOS-x86_64.iso of=/dev/sdX bs=4M status=progress oflag=sync
  ```

- **Virtual machine:** attach the ISO as a CD-ROM. QEMU, VirtualBox,
  VMware and GNOME Boxes work; give the VM 4 GB of RAM and enable EFI if you
  want a UEFI install.

## 3. Boot the live system

1. Plug in the stick and start the computer's boot menu (usually F12, F11,
   F9, F8 or Esc right after power-on; on many laptops the firmware setup is
   F2 or Del). Turn **Secure Boot off** there if it is on.
2. Pick the USB stick (on UEFI machines, the "UEFI:" entry).
3. In the Nuke OS menu, choose **Try Nuke OS**. The live desktop runs from
   the stick; nothing on the computer's disks is changed.

Check that Wi-Fi, sound, the touchpad and the screen work before you install.
Wi-Fi: the network icon in the panel. If the picture is garbled or black,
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
- Wi-Fi: click the network icon in the panel. Sound: the speaker icon.
  Display brightness: the keyboard's brightness keys.
- `neofetch` (or `fastfetch`) in a terminal shows the system summary.

## What does not work yet

- No package manager, no updates and no web browser in the image yet
  (milestone 0.4). The system stays as installed.
- No disk encryption (LUKS) in the installer yet.
- No Secure Boot.
- NVIDIA GPUs use the open nouveau driver only (no proprietary driver).
- Printers, scanners and fingerprint readers are not supported yet.

The full list, with workarounds: [KNOWN_ISSUES.md](../KNOWN_ISSUES.md).

## Troubleshooting

| Problem | Try |
|---|---|
| The computer does not boot from the stick | Turn off Secure Boot; pick the stick in the one-time boot menu; rewrite the stick in DD mode |
| Garbled or black screen | Restart, choose **Safe Graphics Mode** |
| No Wi-Fi | Run `lspci -k` (or `lsusb`) in a terminal and report the Wi-Fi chip in an issue |
| No sound on an Intel laptop | Report the output of `aplay -l` and `lspci -k` in an issue |
| The installed system does not appear in the firmware boot menu | Some firmware only finds `\EFI\BOOT\BOOTX64.EFI`, which the installer also writes; choose that entry |
| Windows is missing from the boot menu | Windows can still be started from the firmware boot menu (F12 etc.) |

Report problems with your computer's make and model:
see [CONTRIBUTING.md](../CONTRIBUTING.md).
