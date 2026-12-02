# Nuke OS — Architecture

This document records how Nuke OS is built and why. It is updated whenever a
significant engineering decision is made. Status words follow the convention in
[BUILD_STATUS.md](BUILD_STATUS.md) (planned / implemented / compiled / tested …).

## 1. Goals and scope of this revision

Nuke OS is an independent x86_64 Linux distribution built from source on a
Linux From Scratch (LFS) foundation. It is **not** a rebrand of an existing
distribution: every binary in the image is compiled by this project's own
toolchain from upstream source tarballs listed in
[`packages/sources/sources.list`](packages/sources/sources.list).

Revision 0.1 (milestone *0.1 Alpha, bootable base OS*) covers: the toolchain,
the LFS base system, Linux-PAM/sudo/nftables, a hardened LTS kernel, and a
hybrid live ISO (BIOS + UEFI, CD + USB) with a console live session. Graphical
desktop, installer, package manager and applications are later milestones
([ROADMAP.md](ROADMAP.md)).

## 2. Build environment and host safety

```
macOS host (Apple Silicon, arm64)
 └─ Lima VM "nukeos-builder"  (Apple Virtualization.framework, Debian 13 aarch64)
     ├─ /nukeos            ← this project folder, shared via virtiofs
     ├─ /mnt/lfs           ← target root filesystem, on the VM's own virtual disk
     │    chapters 5–6: cross-compiled natively on aarch64 (target x86_64-lfs-linux-gnu)
     │    chapters 7+:  chroot whose x86_64 programs run under Rosetta 2 for Linux
     └─ rosettad           ← Rosetta ahead-of-time translation cache (speed only)
 └─ QEMU (host)            ← boot tests of the finished ISO on virtual hardware
```

**Decision: Lima + Rosetta rather than a full x86_64 VM.** The host is arm64.
A complete x86_64 VM under QEMU TCG is roughly 5–10× slower than native; the
LFS chroot under Rosetta runs at a large fraction of native speed. LFS
chapters 5–6 are already a cross build (`--target=x86_64-lfs-linux-gnu`), so
they run natively on aarch64. Only chapter 7 onward needs to execute x86_64
code, and Rosetta's binfmt handler (registered with the `F` flag, so it works
inside a chroot) provides that. Rosetta reports `uname -m = x86_64` to the
programs it runs, so `config.guess`, Perl, OpenSSL and Python all configure
for x86_64 natively. Alternatives considered: qemu-user binfmt (more complete
syscall coverage but slower), Docker Desktop (same Rosetta engine, extra
daemon), full cross compilation of chapter 8 (LFS is not designed for it).

**Consequence:** Rosetta lacks some newer syscalls (see
[KNOWN_ISSUES.md](KNOWN_ISSUES.md) NUKE-001/002). That affects the build
sandbox only. The ISO runs on real kernels or QEMU, where every syscall exists.

**Decision: a native-speed compiler for the desktop stages (`make xcc`).**
Under Rosetta, compiling is about 7× slower than native (NUKE-003), and the
desktop stack (Qt 6, Mesa, LLVM) is mostly C++ compile time. `build/scripts/host/xcc.sh`
builds GCC 16.2 + binutils 2.47 (the same tarballs and target-visible configure
options as the chroot's own compiler) as an aarch64 → `x86_64-pc-linux-gnu`
cross compiler at `/tools/xcc` on the VM. It is bind-mounted read-only into the
chroot for the desktop stages and put first in `PATH`; `configure`, `make`,
meson, cmake and every test program still run as x86_64 under Rosetta, but the
compiler processes run natively.

- Only the compiler programs come from this build. Everything linked into a
  program — `crt*.o`, `libgcc`, GCC's own headers, the libstdc++ headers and
  libraries — is the chroot's own (symlinks into `/usr/lib/gcc/...` and
  `/usr/include/c++`).
- A driver self-spec (`--with-specs`) maps the compiler's header paths to the
  chroot compiler's, so debug info and `__FILE__` in system headers match too.
- The programs carry their own aarch64 loader and libraries (`/tools/xcc/host`),
  so nothing is added to the x86_64 rootfs. `/tools` is excluded from the ISO
  and from package manifests, and is never mounted during chapters 7–8.
- **Evidence:** `make xcc-check` (`tests/xcc/compare.sh`) runs 17 checks
  inside the chroot. Versions, specs, predefined macros and target/optimizer
  options must be identical; 32 object files (C and C++, with and without `-g`),
  a shared library, C++/LTO/static executables and a full autotools+libtool
  package (expat, default and hardened flags) must be byte-identical. The only
  differences allowed are the two inherent to any cross compiler, both named in
  the script: the `cross_compile` spec value and `-march=native`, which a cross
  compiler cannot support. Under Rosetta, `native` would describe the emulated
  CPU anyway; with xcc it fails loudly. Measured: C 8×, C++ 2.7× faster.
- `NUKE_XCC=0 make desktop` builds with the chroot compiler instead.

**Host safety rules (enforced by the scripts):**

- The target root is a plain directory on the VM's virtual disk (`/dev/vda`).
  No script touches a host or physical block device; `prepare.sh` refuses any
  `LFS` other than `/mnt/lfs`, and `make check` verifies the VM root device.
- Inside the chroot the project folder is bind-mounted **read-only**, with
  only `build/logs`, `build/checkpoints`, `build/output` and
  `packages/manifests` writable. A stray `rm -rf` in a build cannot reach the
  rest of the host files.
- All mounts are undone when a chroot stage exits (`trap` in `chroot.sh`).
- Boot tests attach the ISO read-only to QEMU; no virtual disk is written.

## 3. Build system

`make` on the host drives stage scripts in the VM (`limactl shell`). Stages:

| make target | script(s) | runs as / where |
|---|---|---|
| `vm`, `check` | `host/vm-provision.sh`, `host/check.sh` | VM |
| `download`, `verify` | `host/download.sh` | VM |
| `toolchain` | `lfs/ch5-cross-toolchain.sh`, `lfs/ch6-temp-tools.sh` | VM, user `lfs` |
| `base` | `lfs/ch7-chroot-tools.sh`, `lfs/ch8-base-system.sh`, `nuke/base-extras.sh` | chroot |
| `configure` | `nuke/finalize.sh` | chroot |
| `kernel` | `nuke/kernel.sh` | chroot |
| `iso` | `nuke/mkiso.sh`, `tools/release-files.py` | chroot, host |
| `test` | `tests/boot/qemu-boot-test.py` | host QEMU |

**Steps and checkpoints.** Every package is a `step NAME FUNCTION [OUTPUTS]`
(`build/scripts/lib/common.sh`). A step runs in a subshell with `errexit`
and `pipefail`, logs to `build/logs/<stage>/<pkg>.log`, must produce its
declared output files, and only then writes `build/checkpoints/<step>.done`.
The checkpoint records the **build id** of the rootfs (`/mnt/lfs/.nukeos-build-id`,
a UUID created with the rootfs). If the rootfs is recreated, every checkpoint
becomes invalid automatically, so a stage can never be skipped against a tree
that does not contain its output. A failed step stops the build and prints the
log tail. `make status` reports progress from the checkpoints.

**Sources.** `sources.list` records each file's upstream integrity data: the
MD5 published in the LFS/BLFS 13.1 books, a SHA-256 published upstream, `gpg:`
(the upstream detached signature, checked with the signing key pinned by
fingerprint in `packages/keys/`), or `tofu` where there is none. Every file's
SHA-256 is also pinned in the committed `packages/manifests/sources.sha256`,
and every verification compares against that pin, the only check for `tofu`
entries; `download.sh` fails when a pin is missing and never creates one.

**Package file manifests.** For every chroot step, all files whose inode
changed during the step (ctime scan) are written to
`packages/manifests/files/<pkg>.files`. This file-ownership data will seed the
native package database (§6), so the base system does not have to be rebuilt
to become package-managed.

## 4. Foundation: LFS 13.1 (systemd) + BLFS 13.1

Versions are exactly those of LFS 13.1-systemd (GCC 16.2, glibc 2.44,
binutils 2.47, systemd 261.2, Python 3.14.7, OpenSSL 4.0.1, …). Deliberate
deviations:

| Deviation | Reason |
|---|---|
| Linux **6.18.66 LTS** instead of the book's 7.1.8 | the spec requires an LTS kernel |
| OpenSSL **4.0.4** instead of the book's 4.0.1 | security fixes (NUKE-007/NUKE-010); same 4.0 series |
| curl **8.23.0** instead of BLFS 13.1's 8.21.0 | security fixes (NUKE-007/NUKE-010) |
| glibc `--enable-kernel=5.4` (book: 5.10) | keeps glibc's faccessat2 fallback, required under Rosetta (NUKE-001); no effect on real kernels |
| GMP `--enable-fat`, libffi `--with-gcc-arch=x86-64` | the image must run on any x86-64 CPU, not just the build CPU |
| Linux-PAM built after Meson; shadow rebuilt with PAM; systemd built with `-D pam=enabled` | PAM from the start (BLFS 13.1 instructions), no later rebuild |
| systemd `-D dns-servers=''`, `-D ntp-servers=pool.ntp.org` | privacy: no compiled-in fallback to large public DNS providers |
| `pam_faillock` in `system-auth`; `pam_wheel` for `su` | brute-force lockout, least privilege |
| All glibc `SUPPORTED` locales | installer language selection |
| Docs-only tarballs dropped; interactive steps skipped | non-interactive build |
| Tests: `NUKE_TESTS=critical` (binutils, GMP, plus the mandatory toolchain sanity checks) | glibc/GCC suites under emulation take many hours and mostly report emulator gaps (NUKE-002); they must run on native x86_64 before 1.0 |

Packages added on top of LFS for 0.1 (`nuke/base-extras.sh`): Linux-PAM,
sudo, libmnl, libnftnl, nftables, cpio, squashfs-tools, libburn, libisofs,
libisoburn (xorriso), mtools, dosfstools, which, nano.

**Multilib decision.** No native 32-bit libraries in the base. Steam and other
32-bit software are delivered as Flatpaks whose runtimes carry their own i386
libraries, and Wine's WoW64 mode runs 32-bit Windows code without host 32-bit
libraries. This keeps the base small and avoids maintaining a second ABI.

## 5. Live ISO

```
GRUB 2.14 (i386-pc BIOS, x86_64-efi, i386-efi)   built by grub-mkrescue/xorriso
 └─ /boot/vmlinuz  /boot/initrd.img  ← nuke-mkinitramfs (bash + util-linux + kmod)
     └─ init: find medium by ISO label → mount /nukeos/rootfs.sfs (SquashFS, zstd)
              → overlay (lower: SquashFS read-only, upper: tmpfs) → switch_root
         └─ systemd 261 → nuke-live-setup (live user, sudo) → autologin console
```

- Hybrid image: El Torito BIOS + UEFI (x86_64 and IA32 EFI) on CD, plus a
  protective MBR/GPT, so the same file boots when written to a USB stick.
- The live root is read-only SquashFS with a tmpfs upper layer: nothing on the
  machine's disks is touched. `nuke.toram` copies the image to RAM;
  `nuke.check` verifies its SHA-256 first.
- The initramfs also handles installed systems (`root=UUID=…`), for the
  future installer. That path is implemented but **not yet tested**.
- Live-only configuration (user `nuke`, passwordless sudo, autologin) is
  created at boot by `nuke-live-setup.service` and a systemd generator, only
  when the kernel command line contains `nuke.live`. It lives in RAM and is
  never part of the system image an installer would copy.
- Boot menu: Try Nuke OS · Install Nuke OS · Safe Graphics Mode · Recovery Mode,
  plus advanced options (verbose, to-RAM, media check, firmware setup).

## 6. Package management (milestone 0.4 — planned)

Engineering evaluation (summary):

| | pacman/libalpm | dpkg/APT | RPM/DNF |
|---|---|---|---|
| Native fit for a source-built LFS system | build recipes (`PKGBUILD`) map 1:1 onto LFS instructions | needs Debian policy, debhelper | needs spec files, rpm macros |
| Dependencies to add to LFS | small (libarchive, curl, gpgme) | large (perl tooling, debhelper) | large (rpm, libsolv, python stack) |
| Repository format / signing | simple db tarball, GPG-signed packages and dbs | mature, heavier | mature, heavier |
| Hooks / transaction log / file ownership | yes | yes | yes |

**Decision: pacman/libalpm**, as the spec prefers. Packages will be built with
`makepkg` from recipes in `packages/recipes/`, signed with project keys, and
published to `repository/{stable,testing,development}`. The `nuke` CLI wraps
libalpm and Flatpak. The 0.1 per-package file manifests (§3) will be converted
into a pacman local database, so the existing base becomes package-managed
without a rebuild. Arch Linux repositories will **not** be used.

## 7. Desktop, installer and applications (0.2 in progress, 0.3–0.5 planned)

**Desktop stage (`make desktop`, implemented in 0.2).** BLFS 13.1 packages are
built in the chroot in numbered batches (`build/scripts/blfs/NN-*.sh`), each
package one checkpointed step written from its BLFS page; deviations are
commented in place. Rules for every desktop package:

- Compiled by the native-speed compiler (§2).
- Built with distribution hardening flags (`lib/blfs-flags.sh`).
- Stripped and stripped of `.la` files by `post_install`.
- Optional features that matter are made required (`-D x=enabled`), so a
  missing dependency fails the build instead of silently shrinking it. This was
  learned from libdrm and cairo.

**Session start.** `graphical.target` with SDDM 0.21 as the display manager.

- **Greeter on Wayland.** Nuke OS ships no Xorg server, so SDDM runs its
  greeter on Wayland inside labwc (`/etc/sddm.conf.d/10-nukeos.conf`).
- **Locked-down greeter compositor.** That labwc instance uses a dedicated
  configuration (`/usr/share/nukeos/sddm-labwc/rc.xml`) that defines only
  harmless bindings. labwc's defaults include a desktop menu and a shortcut
  that start a terminal, which must not exist on a login screen.
- **Live session.** The live system writes an SDDM autologin for the live user
  into `/etc/sddm.conf.d` at boot. The session is LXQt's Wayland session
  (`startlxqtwayland`) on labwc; labwc is the distribution's default compositor
  in `/usr/share/lxqt/session.conf`.
- **Text-console entry.** "Try Nuke OS (text console only)" boots
  `multi-user.target`.
- **Fallback.** When SDDM is not installed, the tty1 launcher
  (`/usr/lib/nukeos/nuke-session`, `nuke.session=labwc`) starts the session.

**Branding** (branding/README.md). All artwork is original SVG. The build
renders it with a small helper linked against the system's own QtSvg, so the
images do not depend on a tool of the build host. The branding step (batch 95)
installs the themes and generates the distribution defaults in `/etc/xdg` from
the upstream defaults in `/usr/share`.

**Boot splash.** Plymouth is started by its systemd units from the root
filesystem, not from the live initramfs. The kernel and initramfs phase shows
the firmware/GRUB screen, then the splash runs until SDDM takes over. Every
boot entry lists the serial console (headless machines, automated tests), and
Plymouth forces text mode on all screens when it sees one; the graphical
entries therefore pass `plymouth.ignore-serial-consoles`.

**Qt 6** is installed in `/usr` with a distribution layout (`/usr/lib/qt6`),
not BLFS's `/opt/qt6`. Only the modules the desktop uses are built: base,
declarative, wayland, svg, imageformats, tools, translations, 5compat,
shadertools.

- **Graphics/session (0.2):** Mesa (Vulkan + OpenGL), libdrm, Wayland,
  **labwc** compositor with XWayland, **LXQt 2.x on Qt 6** as the shell base,
  PipeWire + WirePlumber, NetworkManager, BlueZ, libinput, linux-firmware
  (redistributable parts only). Nuke Desktop is a theme, panel layout,
  settings defaults and native apps on these components. No compositor or
  toolkit is written from scratch.
- **Installer (0.3):** Calamares with Nuke branding and modules for GPT/EFI,
  ext4 (default), optional Btrfs and LUKS2, tested only against disposable
  virtual disks.
- **Native apps (0.4–0.5):** Qt 6 applications sharing one design system.
  Existing mature components (e.g. a file manager or terminal widget) are
  reused and themed, not rewritten.

## 8. Security architecture

See [SECURITY.md](SECURITY.md) for every protection, its purpose and how it is
validated. In short: hardened kernel config (KASLR, stack protector, strict
RWX, hardened usercopy, init-on-alloc, Landlock/Yama/lockdown/AppArmor LSMs
compiled in, signed modules), sysctl hardening, an nftables default-deny
inbound firewall, PAM with faillock, root locked, and no listening services
or SSH by default.

## 9. Repository layout

See [README.md](README.md#layout). Generated state lives in `build/` (git-ignored
except for scripts); everything needed to reproduce the build is committed.
