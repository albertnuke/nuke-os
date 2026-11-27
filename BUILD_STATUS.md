# Nuke OS — Build status

Live, machine-generated state: `make status` (from `build/checkpoints/`).
This file is the human summary, updated at the end of each development session.

Status words: **planned** · **in progress** · **implemented** (code/config written)
· **compiled** (built successfully) · **tested** (verified by a recorded test) ·
**failed** · **blocked** · **deferred**. Something is never marked complete just
because its source files exist.

_Last updated: 2026-11-27 (end of session 1)._

## Milestone 0.1 Alpha

**Artifact:** `build/output/NukeOS-x86_64.iso`, 395 MiB, SHA-256
`ae6304465d8ee17927c909f63975a52d02585f6633b9f1fbb7358ac74167a31b`
(hybrid: El Torito BIOS + UEFI x86_64/IA32, protective MBR, GPT).

| Component | Status | Evidence |
|---|---|---|
| Isolated build VM (Lima, Debian 13, Rosetta binfmt + AOT cache) | tested | `make check` passes |
| Sources (105) — download, verification, SHA-256 pins | tested | `make verify`: all verified; Unifont GPG-verified |
| LFS ch. 5–6 cross toolchain + temporary tools | compiled | 22/22 steps, toolchain sanity checks pass |
| LFS ch. 7 chroot tools | compiled | 11/11; NUKE-001 diagnosed and fixed |
| LFS ch. 8 base system + Linux-PAM / PAM shadow / PAM systemd | compiled | 82/82 steps; GCC sanity checks pass; GMP 199/199; binutils 5,951 pass / 12 unexpected (NUKE-015) |
| Nuke extras (sudo, nftables, ISO tools, nano, which, dosfstools) | compiled | 13/13 |
| Kernel 6.18.65 LTS (hardened, signed + compressed modules) | **tested** | `required.list` satisfied; boots in QEMU; `modinfo` shows PKCS#7 signature |
| System configuration + security baseline | **tested** | `make security`: 23/23 static checks pass; runtime checks pass in the boot test |
| Initramfs + live boot (SquashFS + tmpfs overlay) | **tested** | root is `overlay` on SquashFS in every booted run |
| Boot: legacy BIOS, CD | **tested — PASS** | 15/15 checks, shell in 20.6 s, 244 MiB RAM in use, 0 failed units, clean poweroff (`tests/results/boot-bios-cd.json`) |
| Boot: UEFI, CD | tested once, needs re-run | an earlier run in this session passed 15/15 (shell reached, all probes passed), but its record was overwritten; the re-run was invalidated by host sleep |
| Boot: BIOS / UEFI from USB stick | **blocked** (needs an awake host) | GRUB menu shown in both; the runs are INVALID because the host slept during them (see below) |
| Recovery Mode | **blocked** (needs an awake host) | rescue shell prompt reached at 13.7 s; the root-shell probe was invalidated by host sleep |
| SBOM / package manifest / checksums / reports | compiled | `build/output/`: SBOM 105 components (all with license + SHA-256), 97 package manifests (51,415 files) |

### Why some boot tests are blocked

The development Mac was in closed-lid sleep for most of the test phase. macOS
woke it for ~45 s every 10–15 min ("DarkWake"). QEMU froze in between, so
any test needing more than ~45 s of runtime timed out. The test harness now
compares wall-clock and monotonic time and marks such runs
**INVALID (host slept)**, never as a failure or a pass. To finish: keep the
Mac awake with the lid open and run `make test`.

## Measured numbers (QEMU TCG emulation on Apple M5 Pro: not real hardware)

| Metric | Value | Target |
|---|---|---|
| ISO size | 395 MiB | < 3 GB |
| SquashFS | 383 MB compressed from 1.6 GB | — |
| RAM in use after boot (console live session) | 244–271 MiB | idle < 800 MB |
| Time to live shell, BIOS (software-emulated CPU) | 20.6 s | < 20 s on NVMe hardware (not yet measurable) |
| Failed systemd units at boot | 0 | 0 |

## Later milestones

Desktop, installer, package manager, Flatpak, native applications, AppArmor
profiles, Secure Boot: **planned** (see [ROADMAP.md](ROADMAP.md)). The 0.2
dependency closure is in `packages/manifests/desktop-0.2-required.tsv`.

## Session log

### Session 1 — 2026-11-26/27
- Host: Apple M5 Pro (arm64, 18 cores), 24 GB RAM, macOS 26.3.1; empty
  project folder. Installed lima + qemu (Homebrew); created the build VM.
- Built the toolchain in 10 min; ch. 7–8 + extras in ~5 h under Rosetta;
  kernel cross-compiled natively in 4.5 min; ISO assembly ~1 min.
- Problems found and fixed: Rosetta lacks `faccessat2` (NUKE-001, glibc
  `--enable-kernel=5.4`); Rosetta AOT cache not reachable from the chroot
  (socket shared); concurrent steps deleted each other's trees (per-step src
  dirs); flaky virtiofs unmounts (retry + lock); grub-mkrescue needs a font
  (GPG-verified Unifont, NUKE-016); user PATH lacked `/usr/sbin`; setuid ping
  and traceroute replaced by `cap_net_raw`; Python test suite with throw-away
  private keys removed; systemd fallback DNS removed (privacy).
- Next session: run `make test` on an awake host (UEFI-CD re-run, BIOS/UEFI
  USB, Recovery). Then start 0.2: make-ca/curl, firmware, Mesa/Wayland/labwc,
  LXQt.
