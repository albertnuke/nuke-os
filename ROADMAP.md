# Nuke OS — Roadmap

Milestones from the master specification, with what each one must deliver and
its current status. A milestone is reached only when its exit criteria are
**tested**, not when its files exist.

| Milestone | Scope | Status |
|---|---|---|
| **0.1 Alpha** — bootable base OS | LFS 13.1 base, PAM/sudo/nftables, hardened 6.18 LTS kernel, hybrid live ISO (BIOS/UEFI, CD/USB), 4-entry boot menu, console live session, build system, docs | **in progress** (this revision) |
| 0.2 Alpha — graphical desktop | Mesa/Vulkan, Wayland + labwc + XWayland, LXQt/Qt 6 shell, PipeWire/WirePlumber, NetworkManager + Wi-Fi, BlueZ, linux-firmware, make-ca, curl, Nuke theme/wallpaper/icons/cursor, SDDM or greetd login, lock screen, Plymouth splash, GRUB theme | planned |
| 0.3 Alpha — graphical installer | Calamares (Qt 6) branded as Nuke Installer: GPT/EFI, auto/manual partitioning, ext4 + optional Btrfs, LUKS2, users, hostname, bootloader; tested only on disposable virtual disks | planned |
| 0.4 Alpha — packages & apps | pacman/libalpm, makepkg recipes for every package, signed repositories (stable/testing/development), base rebuilt with full hardening flags, `nuke` CLI, Flatpak + Flathub + portals, Sober/Steam/Discord/Spotify/Firefox via Flatpak | planned |
| 0.5 Beta — integrated system | Nuke Settings, Files, Terminal, Monitor, Software, Update, Security; AppArmor profiles; Btrfs snapshot rollback | planned |
| 0.9 RC | integration and stability testing, full native-hardware test suites (NUKE-002), real-hardware matrix | planned |
| 1.0 | stable release once the release criteria are met; Secure Boot evaluated | planned |

## 0.1 Alpha exit criteria

1. `make all` builds the ISO from a clean checkout with no manual steps. **Not yet verified:** every stage has run successfully through its `make` target, and the fixes found on the way are in the scripts, but no single uninterrupted clean-checkout `make all` run has been done.
2. ISO boots to the live console under BIOS and UEFI, as CD and USB, in QEMU. **Partly met:** BIOS-CD recorded PASS; UEFI-CD passed once (record lost, re-run needed); USB runs blocked by host sleep.
3. Recovery Mode reaches a root shell. **Partly met:** rescue prompt reached; root-shell probe needs a valid run.
4. Firewall active with default-deny inbound, hardening sysctls applied, root locked: verified by the boot test. **Met** (BIOS-CD run).
5. `make security` static checks pass. **Met** (23/23).
6. SBOM, package manifest, checksums, build/test reports generated. **Met.**

## 0.2 Alpha planning data

`packages/manifests/desktop-0.2-required.tsv` holds the BLFS 13.1 *required*
dependency closure for the 0.2 stack, about 100 packages in build order, from
`tools/blfs-deps.py`. Two refinements are still needed. First, xdg-desktop-portal's
required list pulls in the GTK/GNOME backends; only the LXQt and wlr backends
are wanted. Second, labwc and libinput/Xwayland are not resolved from the book's
ids and must be added from upstream / the correct ids.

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
