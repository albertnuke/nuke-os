# Nuke OS — Build status

Live, machine-generated state: `make status` (from `build/checkpoints/`).
This file is the human summary, updated at the end of each development session.

Status words: **planned** · **in progress** · **implemented** (code/config written)
· **compiled** (built successfully) · **tested** (verified by a recorded test) ·
**failed** · **blocked** · **deferred**. Something is never marked complete just
because its source files exist.

_Last updated: 2026-11-26 (session 1)._

## Milestone 0.1 Alpha

| Component | Status | Evidence / notes |
|---|---|---|
| Isolated build VM (Lima, Debian 13, Rosetta binfmt + AOT cache) | tested | `make check` passes |
| Source download + verification (104 sources) | tested | all MD5/SHA-256 verified, SHA-256 pinned |
| LFS ch. 5 cross toolchain | compiled | sanity check: x86_64 interpreter + crt files OK |
| LFS ch. 6 temporary tools | compiled | 17/17 steps |
| LFS ch. 7 chroot tools | compiled | 11/11 steps; NUKE-001 found and fixed (glibc rebuilt); backup kept in VM |
| LFS ch. 8 base system (+ PAM/shadow/systemd-PAM) | in progress | |
| Nuke extras (sudo, nftables, ISO tools, nano) | implemented | |
| Kernel 6.18.65 LTS (hardened, signed modules) | compiled, boot-tested (early) | cross-compiled natively with own ch.5 GCC in 260 s; `required.list` satisfied; module signature verified; boots in QEMU (pc + q35) |
| System configuration + security baseline | implemented | |
| Initramfs + live boot logic | tested (early smoke) | `tests/boot/early-smoke*`: medium found by label, SquashFS + tmpfs overlay, switch_root — PASS on QEMU pc and q35 (direct kernel boot, temporary-system snapshot) |
| GRUB hybrid ISO (BIOS/UEFI, CD/USB) | implemented | |
| QEMU boot tests | implemented | not yet run |
| Static security checks (`make security`) | implemented | not yet run |
| SBOM / manifests / reports | implemented | |

## Later milestones

Desktop, installer, package manager, Flatpak, native applications, AppArmor
profiles, Secure Boot: **planned** (see [ROADMAP.md](ROADMAP.md)).

## Session log

### Session 1 — 2026-11-26
- Inspected host: Apple M5 Pro (arm64, 18 cores), 24 GB RAM, 347 GB free,
  macOS 26.3.1; empty project folder; no Linux tooling.
- Chose Lima + Rosetta (ARCHITECTURE.md §2), installed lima + qemu via Homebrew.
- Built the toolchain in about 10 minutes. Diagnosed and fixed NUKE-001, and
  measured emulator overheads (NUKE-003).
