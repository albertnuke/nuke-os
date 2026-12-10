# Nuke OS — Known issues and limitations

Every limitation we know about, with its impact and the plan. IDs are stable
and referenced from code comments.

## Build environment (affects building, not the finished OS)

**NUKE-001 — Rosetta for Linux lacks `faccessat2`; glibc built for kernel ≥ 5.4.**
Inside the x86_64 chroot (run by Rosetta 2), `faccessat2` returns `ENOSYS`.
glibc configured with `--enable-kernel=5.10` assumes the syscall exists and
drops its fallback, so `test -x` / `access(X_OK)` fail for every file and
every `configure` script aborts. Fix: glibc is configured with
`--enable-kernel=5.4`, which compiles the documented fallback to `faccessat`.
On real kernels the fallback is never used. Diagnosed with
`tests/diag/access-probe.c`.

**NUKE-002 — Other syscalls missing under Rosetta; most test suites not run.**
`tests/diag/syscall-probe.c` shows Rosetta also lacks clone3, close_range,
openat2, pidfd_open, pidfd_getfd, epoll_pwait2, mount_setattr, landlock,
futex_waitv, rseq, io_uring and statmount. glibc and most programs fall back
gracefully, but test suites that exercise these (glibc, systemd, util-linux,
Python, GCC) would report emulator gaps, not real defects, and take many hours
emulated. Rosetta also keeps extra file descriptors open in every translated
process (its runtime, its translation-cache files, the original binary), so
test suites that count a process's open descriptors fail under emulation.
Seen in Wayland 1.26 (2026-11-28): 24 of 26 test programs pass, and the 10
failing sub-tests in the other two are all its fd-leak checks; the same failures occur with the chroot compiler and without
hardening flags, and a translated `ls` lists the Rosetta descriptors in
`/proc/self/fd`. So the default policy `NUKE_TESTS=critical` runs only binutils and GMP
(must pass), plus the mandatory toolchain sanity checks. **Before 1.0 the full
LFS test suites must run on native x86_64 hardware** (`NUKE_TESTS=all`).

**NUKE-003 — Builds under emulation are slow.** Measured on an M5 Pro:
process start ≈ 8 ms (native 0.2 ms), `-O2` compile ≈ 7× native, `configure`
scripts ≈ 20–25× native. Mitigations: Rosetta's AOT cache (`rosettad`) is
shared into the chroot, and the kernel is cross-compiled at native speed with
the project's own chapter-5 cross GCC. From 0.2, desktop packages are compiled
by a native-speed copy of the same GCC (`make xcc`, proven byte-identical by
`make xcc-check`); `configure` and test programs still run under emulation.

**NUKE-011 — Python built without PGO.** `--enable-optimizations` would run
Python's profiling workload under emulation (~1 h). Python is about 10–20%
slower than a PGO build. Re-enable with `NUKE_PYTHON_PGO=1` on native hardware.

**NUKE-018 — Builds are not bit-for-bit reproducible.** Two builds from the
same inputs (the session-1 build and the clean-checkout build of 2026-11-27)
produced ISOs of 413,876,224 and 413,970,432 bytes with different checksums,
although both contain the same 97 packages and 51,415 files and the same
105-component SBOM. Causes: file timestamps (no `SOURCE_DATE_EPOCH`, SquashFS
and ISO 9660 dates), build ids, and the module-signing key, which is new for
every build by design. Plan before 1.0: `SOURCE_DATE_EPOCH`, fixed
`mksquashfs`/`xorriso` dates, and a comparison tool (diffoscope); module
signatures will still differ unless a persistent release key is used.

**NUKE-019 — Rare process crashes under Rosetta during builds.** On
2026-11-28 one GLib compile command ended with SIGSEGV (ninja: `code=139`) with
no compiler message. Rebuilding the same object five times with the native
compiler worked every time, and the result was byte-identical to the chroot
compiler's, so the crash was transient. The likely cause is an x86_64 process
(ninja or `/bin/sh`) running under Rosetta, whose daemon has crashed before.
Mitigation: `step()` retries a package once when its log shows a crash signal
(SIGSEGV, SIGBUS, SIGILL), keeps the first log as `*.crash-attempt1.log` and
warns; a reproducible crash still fails. The VM now logs every fatally
signalled process (`debug.exception-trace`), so the next occurrence names it.
On 2026-11-29 the clean-checkout build hit two more cases: a GLib tool's child
crashed (reported as "Child process killed by signal 11", now also retried),
and Rosetta aborted every program that loaded ICU's data library ("AOT header
specified too many segments", SIGTRAP) because its translation cache held an
empty entry for it. An identical copy of the library at another path loaded
fine, and deleting the empty entries fixed it, so the image itself was not at
fault. The chroot launcher now deletes empty cache entries before each stage.

## Operating system (0.1 Alpha)

**NUKE-004 — Console only (0.1).** Resolved in 0.2 development: the live system
boots into an LXQt Wayland desktop (see NUKE-020 for what is still missing).

**NUKE-020 — Desktop (0.2 development) gaps.** What the desktop still lacks or
does differently from a mature distribution:

- **Wi-Fi and Bluetooth untested on hardware.** NetworkManager, wpa_supplicant,
  BlueZ, the drivers and firmware are installed; NetworkManager runs, and the
  Bluetooth service is enabled (it starts when a controller is present). QEMU
  has neither radio. Bluetooth has no LXQt applet yet; use `bluetoothctl`.
- **Firmware is pruned.** About 460 MB of linux-firmware for hardware that
  never appears in an x86_64 PC is left out: Qualcomm ARM SoC/Adreno/DSP
  blobs, datacenter switches and NICs, NXP ARM networking. The list is in
  `93-firmware.sh`. Early CPU microcode for Intel and AMD is included
  (`/boot/microcode.img`, loaded by GRUB); untested on real CPUs.
- **Boot splash is brief in VMs.** Plymouth starts from the root filesystem,
  not the initramfs, and hands over to SDDM; under emulation it is visible for
  about 2 s. On hardware it covers most of the boot. The test renders it on
  demand.
- **No blur behind the dock, launcher and menus.** labwc 0.20 has no
  blur, so the "glass" is a dark translucent tint. The launcher is a Wayland
  popup without transparency, so its outer corners stay square, and its
  categories (chips) sit in a column beside the grid, not in a row above it
  (lxqt-panel's layout); its footer has no user name. labwc rounds only a
  window's top corners (the title bar), and cannot dim a window behind a
  dialog. Pinned apps that are running show twice in the dock (the pinned
  icon and the running one): LXQt's quick launch and task bar are separate.
  The Kvantum shapes (`kvnuke-ion.py`) are built on Kvantum's documented
  element names and have not been seen on screen yet.
- **Network icon at the first login.** nm-tray started by the session at
  boot was seen showing its grey fallback tile instead of the network
  icon. The session now restarts it, at most three times within about a
  minute, while it shows the tile (`/usr/lib/nukeos/nm-tray-start`, log in
  `~/.cache/nukeos/nm-tray-start.log`). This is not yet confirmed on a
  built image. If the tile stays, log out and back in: a new session did
  not show it in testing.
- **Screenshot keys in existing accounts.** Print, Shift+Print and Alt+Print
  are in the labwc settings that a new account gets. An account made with an
  earlier version keeps its own `~/.config/labwc/rc.xml`: copy the three
  `Print` entries from `/usr/share/lxqt/wayland/labwc/rc.xml`, or use "Reset
  desktop layout" in Settings, Appearance, which also resets the dock and Files.
- **GTK apps and the dark theme.** GTK and GSettings defaults ask for the
  dark Adwaita look (`/etc/xdg/gtk-*/settings.ini`, a GSettings override).
  Flatpak apps read the colour scheme through the desktop portal instead;
  whether LXQt's portal passes "dark" on is not verified, so some Flatpak
  GTK apps may still open light.
- **Live session is not locked.** The live user has no password, so the lock
  screen would have no way back in: `nuke-lock` refuses and says so. Set a
  password with `passwd` to use it. Installed systems (0.3) have passwords.
- **Hardware not covered yet:**
  - NVIDIA: the open nouveau driver only (no Vulkan: Mesa's NVK needs Rust, not
    built; the proprietary driver cannot be redistributed in the image);
  - printers and scanners (CUPS, SANE), fingerprint readers (fprintd), and the
    Intel IPU6 webcams of some recent laptops (libcamera): not built;
  - Mesa's video decoders are the royalty-free ones (VP9, AV1); H.264/H.265
    hardware decoding is provided on Intel GPUs by intel-media-driver only.
    None of the VA-API drivers is tested yet (QEMU has no video engine);
  - no firmware updates from the vendor service (fwupd/LVFS): left out, it
    contacts a server.
- **Window icons and SVG buttons:** labwc is built without libsfdo and librsvg
  (Rust), so window titlebars show a menu button instead of the application icon.
- **Software rendering in VMs:** in QEMU without 3D acceleration the compositor
  renders with pixman and Qt with llvmpipe. Mesa's hardware drivers are built
  but untested (NUKE-010).
- **No GObject introspection.** Nothing in the current stack needs it.

**NUKE-005 — Userspace hardening flags are partial.** GCC defaults to PIE and
the stack protector, and glibc uses `--enable-stack-protector=strong`. Global
`_FORTIFY_SOURCE=3`, `-fstack-clash-protection`, `-fcf-protection` and
`-z now` are **not** applied to LFS base packages yet. Planned with the
package-recipe rebuild (0.4).

**NUKE-006 — Module signature enforcement and kernel lockdown are off by
default.** Modules are signed, but unsigned ones still load. This stays off until
out-of-tree drivers (NVIDIA) have a signing workflow. Opt-in:
`module.sig_enforce=1 lockdown=integrity`.

**NUKE-007 — Secure Boot is not supported.** GRUB and the kernel are not
signed by a key in the Microsoft UEFI CA chain (no shim). Disable Secure Boot
to boot the ISO. Evaluated for 1.0.

**NUKE-008 — No CA certificate bundle and no HTTPS clients (0.1).** Resolved in
0.2: Mozilla's CA list (make-ca, pinned to NSS 3.126), curl and GnuTLS are
installed.

**NUKE-009 — Four sources are pinned trust-on-first-use.** libnftnl 1.3.2,
nftables 1.1.7, squashfs-tools 4.7.5 and mtools 4.0.50 publish no checksum in
BLFS 13.1. They were downloaded over HTTPS and their SHA-256 pinned in
`packages/manifests/sources.sha256`. Upstream GPG signature verification is
planned.

**NUKE-010 — Hardware support is untested on real machines.** All recorded
testing is QEMU (software emulation of i440fx/q35, e1000, AHCI/PIIX, xHCI).
Real hardware: one user report from a laptop (NUKE-026); the fixes are
verified only in QEMU. No other claim is made about any physical computer.
From 0.2 linux-firmware is installed (see NUKE-020 for what is left out);
early CPU microcode for Intel and AMD is included, untested on real CPUs.

**NUKE-012 — "Install Nuke OS" boots the live system with a notice.**
*Resolved:* the entry boots the live system and opens the Nuke Installer
(Calamares); "Install Nuke OS" is also on the live desktop.

**NUKE-022 — The installer offers no disk encryption.** Nuke OS's initramfs
cannot unlock LUKS volumes yet, so the "Encrypt system" option is turned off
(`branding/installer/modules/partition.conf`). Laptops that may be lost or
stolen are better installed once encryption is supported. Btrfs is not
offered either (ext4 only).

**NUKE-023 — The base system has no update channel yet.** Applications from
Flathub update with Nuke Software or `nuke update`, but the operating system
itself (kernel, drivers, desktop) is not updated: the native package manager
and its signed repository are milestone 0.4. To move to a newer Nuke OS
release, back up your home folder and install the new release. Security fixes
to the base reach you only that way until then.

**NUKE-013 — Installed-system boot path in the initramfs is untested.**
*Resolved:* `make test-install` installs onto a blank virtual disk (UEFI with
NVMe and GPT, BIOS with SATA and MBR) and boots the installed system through
the `root=UUID=…` path to a graphical login.

**NUKE-024 — "Install alongside" and manual partitioning are untested.** The
automated install test erases a blank disk. Installing next to Windows (which
shrinks its partition with ntfsresize) and manual layouts are offered by the
installer but not tested yet: back up first.

**NUKE-025 — Displays: no mirroring; work and school Wi-Fi in nmtui.** Nuke
Displays extends the desktop across monitors but cannot show the same picture
on two screens (wlroots compositors have no mirror mode). Nuke Wi-Fi joins
open, WPA/WPA2/WPA3-Personal and hidden networks; networks that need a user
name or certificate (802.1X, eduroam) are set up in nmtui (**Advanced…** in the
Wi-Fi window, or **Network connections** in the menu).

**NUKE-026 — Fixed after the first release (found on real hardware).** In
0.2 Alpha (development build, v0.2.0-alpha-dev): the network applet never
started (its autostart entry was installed under `/usr/etc`); a click on it
could not open its network list on Wayland (nm-tray issue 72); saving a Wi-Fi
network asked for an administrator password (and the live user has none); a
second monitor stayed black (pcmanfm-qt put every desktop on the first screen
with Qt 6.11.2 and later; upstream fix 1e47f660); LXQt's monitor settings
cannot configure labwc. All fixed in 0.2.1 and covered by the desktop tests
(Wi-Fi joined through the real click path on virtual radios, a two-monitor
run); the fixes are verified only in QEMU.

**NUKE-014 — No boot splash or graphical GRUB theme.** *Resolved in 0.2:* the
Plymouth theme `nuke` and the GRUB menu theme (branding/README.md); both are
checked by `make test-desktop`.

**NUKE-015 — 12 unexpected binutils test failures under emulation.** The
binutils 2.47 suite ran in the Rosetta chroot: 5,951 expected passes,
12 unexpected failures (`tests/results/binutils-unexpected-failures.txt`).
Ten of them execute freshly linked binaries with unusual layouts (`-z
nosectionheader`, PIE with custom `p_align`/max-page-size), where an emulator's
ELF loader is the likely cause. That is a hypothesis, not a verified
explanation. The suite must be re-run on native x86_64 (NUKE-002) before the
toolchain is considered verified.

**NUKE-016 — GRUB font converted with the build VM's grub-mkfont.**
`grub-mkrescue` needs `unicode.pf2`. Nuke OS 0.1 has no FreeType, so its GRUB
has no `grub-mkfont`. The font data is GNU Unifont 18.0.01 (GPG-verified against
the GNU keyring). Only the format conversion uses the Debian build VM's
`grub-mkfont` (`build/scripts/host/grub-font.sh`). From 0.2, GRUB is rebuilt
with FreeType and the font is produced natively.

**NUKE-017 — (fixed) USB/disk boots stopped in the initramfs.** On a USB
stick or disk, the hybrid ISO exposes partitions (EFI FAT, Apple HFS+). The
HFS+ partition carries the medium label, and blkid's normal mode skips whole
disks that have partitions. So the initramfs mounted the wrong device and
opened its emergency shell on the screen, which looked like a hang on serial.
Fixed: every block device is low-level probed (`blkid -p`) for ISO 9660 plus
the label, whole disks first. Fatal initramfs errors are now logged at
KERN_CRIT so they reach every console.
