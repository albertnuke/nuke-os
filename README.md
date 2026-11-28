# Nuke OS

An independent x86_64 Linux distribution built from source on
[Linux From Scratch](https://www.linuxfromscratch.org/) 13.1 (systemd) and
BLFS 13.1. Every program in the image is compiled by this project's own
toolchain from pinned, checksum-verified upstream sources. It is not a
rebrand of another distribution.

Design principles: beautiful, lightweight, stable, secure, private, accessible.

> **Status: 0.1 Alpha (in development).** A bootable, hardened base system
> on a hybrid live ISO with a console session. In QEMU it boots under BIOS and
> UEFI, from CD and USB, and Recovery Mode works. All boot tests and the static
> security checks pass. Real hardware is untested.
> There is no graphical desktop, installer or package manager yet. See
> [BUILD_STATUS.md](BUILD_STATUS.md) for what is actually built and tested,
> [ROADMAP.md](ROADMAP.md) for what comes next, and
> [KNOWN_ISSUES.md](KNOWN_ISSUES.md) for every known limitation.

## Quick start (build)

Requirements: an Apple Silicon Mac with Homebrew, ~60 GB free disk space,
16 GB+ RAM recommended. (Native x86_64 Linux hosts are planned; see
[docs/BUILDING.md](docs/BUILDING.md).)

```bash
brew install lima qemu
```

```bash
make all
```

`make all` creates the isolated build VM, checks it, downloads and verifies
the sources, builds the toolchain, base system, kernel and ISO, then boot-tests
the ISO in QEMU. Every stage can be run on its own and is resumable:

```bash
make status
```

| Target | What it does |
|---|---|
| `make vm` / `make check` | create/provision the Lima build VM, verify LFS host requirements |
| `make download` / `make verify` | fetch and checksum-verify all sources |
| `make toolchain` | LFS ch. 5–6: x86_64 cross toolchain and temporary tools |
| `make base` | LFS ch. 7–8 + Nuke extras (PAM, sudo, nftables, ISO tools) |
| `make xcc` / `make xcc-check` | native-speed compiler for the chroot; prove its output is identical |
| `make desktop` | 0.2 desktop stage: BLFS batches in `build/scripts/blfs/` (`BATCH="10 20"` for some) |
| `make kernel` | Linux 6.18 LTS, hardened config, signed modules |
| `make configure` | strip, clean up, system configuration, security baseline |
| `make iso` | `build/output/NukeOS-x86_64.iso` + SBOM, manifests, checksums |
| `make test` | QEMU boot tests: BIOS/UEFI × CD/USB, plus Recovery Mode |
| `make test-desktop` | QEMU graphical session tests with screenshots (VGA/virtio, Safe Graphics) |
| `make security` | static security checks of the built system |

## Try the ISO in a virtual machine

UEFI (recommended), with QEMU on macOS:

```bash
cp "$(brew --prefix qemu)/share/qemu/edk2-i386-vars.fd" /tmp/nukeos-vars.fd
```

```bash
qemu-system-x86_64 -machine q35 -cpu max -smp 2 -m 2048 -drive if=pflash,format=raw,readonly=on,file="$(brew --prefix qemu)/share/qemu/edk2-x86_64-code.fd" -drive if=pflash,format=raw,file=/tmp/nukeos-vars.fd -cdrom build/output/NukeOS-x86_64.iso -nic user,model=e1000
```

Legacy BIOS:

```bash
qemu-system-x86_64 -machine pc -cpu max -smp 2 -m 2048 -cdrom build/output/NukeOS-x86_64.iso -nic user,model=e1000
```

On an x86_64 Linux host, add `-enable-kvm -cpu host` for full speed. The ISO
also works in VirtualBox, VMware or GNOME Boxes (UEFI or BIOS, Secure Boot
off). Choose **Try Nuke OS**. The live user `nuke` is logged in
automatically, and `sudo` works without a password in the live session. See
[docs/LIVE.md](docs/LIVE.md).

To write a USB stick, use any raw image writer (the ISO is hybrid). **Check
the target device carefully: this erases it.** Physical hardware is not yet
tested (KNOWN_ISSUES NUKE-010).

## Layout

```
build/scripts/   stage scripts (host/ = build VM, lfs/ = LFS chapters, nuke/ = Nuke stages)
build/{cache,logs,checkpoints,output}/   generated (not in git)
configuration/rootfs/   files installed verbatim into the system (overlay)
security/        firewall rules, sysctl hardening, (later) AppArmor profiles
kernel/config/   kernel fragment, required-option list, resolved configs
packages/        source manifest, checksum pins, licenses, per-package file manifests
branding/        boot menu, console banner (logos/wallpapers from 0.2)
tests/           QEMU boot tests, security checks, diagnostics, results
tools/           Lima VM config, status/report generators, book extractors
docs/            building, live usage, privacy
desktop/, applications/, repository/   reserved for 0.2+ (empty, see ROADMAP.md)
```

## Documentation

[ARCHITECTURE.md](ARCHITECTURE.md) · [SECURITY.md](SECURITY.md) ·
[BUILD_STATUS.md](BUILD_STATUS.md) · [ROADMAP.md](ROADMAP.md) ·
[KNOWN_ISSUES.md](KNOWN_ISSUES.md) · [CHANGELOG.md](CHANGELOG.md) ·
[docs/BUILDING.md](docs/BUILDING.md) · [docs/LIVE.md](docs/LIVE.md) ·
[docs/PRIVACY.md](docs/PRIVACY.md) · [LICENSES/](LICENSES/README.md)

## License

Nuke OS build scripts, configuration and documentation: MIT (see
[LICENSES/README.md](LICENSES/README.md)). Each packaged program keeps its
own upstream license, listed in `build/output/SBOM.json`.
