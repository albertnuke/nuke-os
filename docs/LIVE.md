# Using the Nuke OS live system

## Boot menu

| Entry | What it does |
|---|---|
| **Try Nuke OS** | Boots the live system into the LXQt desktop. Nothing on the computer's disks is changed. |
| **Install Nuke OS** | Boots the live system and opens the Nuke Installer (Calamares) when the desktop starts. Nothing is written to a disk until you confirm the installation in the installer. |
| **Safe Graphics Mode** | Like *Try*, with `nomodeset`: GPU drivers do not take over the display and the desktop is drawn in software. Use it if the screen goes blank. |
| **Recovery Mode** | Boots to a root rescue shell (`rescue.target`) with repair tools: fdisk, sfdisk, lsblk, mount, e2fsck, mkfs.*, nano, vim. |
| Advanced options | Text console only (no desktop) · verbose boot · copy the system to RAM (`nuke.toram`) · verify the medium (`nuke.check`) · UEFI firmware settings / boot from first disk |

## The live session

- You are logged in automatically as **nuke**: into the LXQt desktop (Wayland,
  labwc compositor) through the SDDM login manager, and on a serial console if
  the machine has one. The **Welcome** window (install, Wi-Fi, displays,
  apps, settings, shortcuts) does not open by itself in the live session; open
  it from the menu: Welcome. The terminal is QTerminal (Super+T, or the panel). Keyboard
  shortcuts: `GETTING-STARTED.md` in this folder.
- `sudo` works without a password **in the live session only**. Root login
  is disabled.
- Everything you change lives in RAM and is gone after a reboot.
- Wired Ethernet connects automatically. Wi-Fi: click the network icon in the
  panel (nm-tray) or use `nmcli device wifi connect <name> --ask`. Sound works
  through PipeWire (volume icon in the panel, mixer: pavucontrol-qt).
  Bluetooth: `bluetoothctl`. Wi-Fi and Bluetooth have not been tested on real
  hardware yet (KNOWN_ISSUES NUKE-010, NUKE-020).
- `fastfetch` (or `neofetch`) prints a system summary with the Nuke OS logo.
- The firewall is on: unsolicited incoming connections are dropped
  (`sudo nft list ruleset`).

Useful commands: `ip -br addr`, `resolvectl status`, `lsblk`, `systemctl status`,
`journalctl -b`, `sudo nft list ruleset`, `cat /etc/os-release`.

## Kernel command-line options

| Option | Effect |
|---|---|
| `nuke.toram` | copy the system image into RAM; the medium can be removed after boot |
| `nuke.check` | verify the SHA-256 of the system image before booting |
| `nuke.shell` | stop in the initramfs with a shell (debugging) |
| `nuke.label=LABEL` | look for a medium with a different ISO volume label |
| `nomodeset` | keep the firmware framebuffer, do not load GPU drivers |
| `module.sig_enforce=1 lockdown=integrity` | opt-in: refuse unsigned modules, enable kernel lockdown |
