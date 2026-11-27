# Changelog

## 0.1 Alpha — unreleased (in development)

### Added
- Isolated build environment: Lima VM (Debian 13 aarch64) with Rosetta x86_64
  emulation and AOT cache; project shared read-only into the chroot.
- Resumable build system: `make` targets, per-step logs, build-id-bound
  checkpoints, output validation, `make status`.
- Source manifest for LFS 13.1-systemd + BLFS/upstream extras with MD5/SHA-256
  verification and SHA-256 pinning; declared license table.
- LFS 13.1 toolchain (ch. 5–6) and base system (ch. 7–8) build scripts, with
  Linux-PAM, PAM-enabled shadow and systemd, sudo, nftables, ISO tooling.
- Linux 6.18.65 LTS kernel config: hardening options, LSM stack, signed and
  compressed modules, live-boot drivers built in, broad desktop/laptop drivers.
- Live ISO pipeline: `nuke-mkinitramfs`, live init (SquashFS + tmpfs overlay,
  to-RAM, media check), GRUB hybrid BIOS/UEFI menu with Try/Install/Safe
  Graphics/Recovery entries.
- Security baseline: default-deny nftables firewall, sysctl hardening, root
  locked, sudo/su via wheel, faillock, private homes, no core dumps, no SSH.
- Privacy defaults: no fallback DNS, hostname not sent via DHCP, IPv6 privacy
  addresses, empty machine-id.
- QEMU boot test harness (BIOS/UEFI × CD/USB, Recovery Mode), static security
  checks, SBOM/manifest/report generators.

### Changed
- ping, ping6 and traceroute use the `cap_net_raw` file capability instead of
  setuid root. Python's test suite is not shipped.
- Normal users get `/usr/sbin` in `PATH`.
- GRUB menu gains "Advanced options > Recovery Mode (serial console)".
- Boot tests mark a run INVALID if the host computer slept during it.
- Build log timestamps are UTC (`[nuke 23:45:17Z]`); chroot and VM lines
  used to mix UTC and local time.
- Downloads retry transient HTTP errors and fall back to the official LFS
  package mirror (checksums are still enforced).

### Fixed
- `BUILD_REPORT.md` listed "0 of 0" steps after a clean `make all`: it read a
  cache file that only `make status` writes. It now reads the checkpoints.
- A clean checkout needed hidden manual steps (VM path, preserving the cross
  compiler for the kernel). `make all` now runs with none; verified by a full
  clean-checkout build.
- NUKE-017: booting from a USB stick or disk stopped in the initramfs (wrong
  device chosen); all four boot modes now pass.
- Build steps running at the same time (kernel cross build on the VM next to a
  chroot build) shared `/work/src`, and one step's cleanup deleted the other's
  tree. Each step now uses its own `/work/src.<pkg>`.
- `mkiso`: the SquashFS cache check tripped `pipefail` on a first build.
- `grub-mkrescue` needs `unicode.pf2`: GPG-verified GNU Unifont (NUKE-016).
- Concurrent chroot sessions unmounted each other's mounts (lock + retries).
- NUKE-001: glibc built with `--enable-kernel=5.4` so `access()` works under
  Rosetta (which lacks `faccessat2`).
