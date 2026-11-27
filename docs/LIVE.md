# Using the Nuke OS live system

## Boot menu

| Entry | What it does |
|---|---|
| **Try Nuke OS** | Boots the live system. Nothing on the computer's disks is changed. |
| **Install Nuke OS** | 0.1 Alpha has no installer yet (planned for 0.3). Boots the live system and shows a notice. Disks are not touched. |
| **Safe Graphics Mode** | Like *Try*, with `nomodeset`: GPU drivers do not take over the display. Use it if the screen goes blank. |
| **Recovery Mode** | Boots to a root rescue shell (`rescue.target`) with repair tools: fdisk, sfdisk, lsblk, mount, e2fsck, mkfs.*, nano, vim. |
| Advanced options | Verbose boot · copy the system to RAM (`nuke.toram`) · verify the medium (`nuke.check`) · UEFI firmware settings / boot from first disk |

## The live session

- You are logged in automatically as **nuke** on the first console (and on a
  serial console if the machine has one).
- `sudo` works without a password **in the live session only**. Root login
  is disabled.
- Everything you change lives in RAM and is gone after a reboot.
- Wired Ethernet connects automatically via DHCP. Wi-Fi is not available in
  0.1 (no firmware or Wi-Fi tools yet; see KNOWN_ISSUES NUKE-010).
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
