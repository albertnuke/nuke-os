# Nuke OS — Build status

Live, machine-generated state: `make status` (from `build/checkpoints/`).
This file is the human summary, updated at the end of each development session.

Status words: **planned** · **in progress** · **implemented** (code/config written)
· **compiled** (built successfully) · **tested** (verified by a recorded test) ·
**failed** · **blocked** · **deferred**. Something is never marked complete just
because its source files exist.

_Last updated: 2026-11-29 (session 2: native compiler, desktop stage, LXQt desktop with SDDM, audio, networking, Bluetooth, firmware, Nuke branding, broad hardware support, lock screen, darker modern theme, memory safety)._

## Milestone 0.2 Alpha — in progress

**Current artifact:** `build/output/NukeOS-x86_64.iso`, "0.2 Alpha (development)",
1,515 MiB (1,588,320,256 bytes), SHA-256
`997623345e7a77a62e03bb50fff1dfccf80c9e4e17b69c191e382ba4f21994ae`.
It boots through the Nuke GRUB menu and Plymouth splash to SDDM (live
autologin) and into an LXQt 2.4 desktop on labwc/Wayland with the Nuke theme
(Kvantum KvNuke, Papirus-Dark, Inter), PipeWire sound, NetworkManager, a lock
screen, zram swap and systemd-oomd, on a kernel with 6,352 driver modules.
Exit criteria 2–5 are met in QEMU; a clean-checkout `make all` for 0.2 and any
real-hardware testing are still open (see [ROADMAP.md](ROADMAP.md) and
KNOWN_ISSUES NUKE-020).

| Component | Status | Evidence |
|---|---|---|
| Native-speed compiler `make xcc` (GCC 16.2 + binutils 2.47, aarch64 → x86_64) | **tested** | `make xcc-check` 17/17: identical specs/macros/options; 32 objects, shared lib, C++/LTO/static programs and expat byte-identical (`tests/results/xcc-compare.txt`) |
| Desktop batch 10, foundation (13: CA certs, ICU, libxml2, curl, FreeType, Fontconfig, GLib, HarfBuzz …) | compiled | libtasn1 40/40, libpng 36/36, FriBidi 8/8 tests |
| Desktop batch 20, X11 libraries (48: Xorg Libraries, XCB, xcb-utilities, cairo, Pango) | compiled | cairo with X11 backends required |
| Desktop batch 30, Wayland and input (11: libdrm, Wayland, xkbcommon, libinput, libseat …) | compiled | libdisplay-info 68/68; Wayland 24/26 test programs — the 10 failing sub-tests in the other 2 are all fd-leak checks, broken by Rosetta (NUKE-002) |
| Desktop batch 40, graphics (14: CMake, LLVM/Clang 22, SPIR-V, glslang, Vulkan loader, Mesa 26.1, libepoxy) | compiled | Mesa: radeonsi r300 r600 iris crocus i915 nouveau virgl svga llvmpipe softpipe zink; Vulkan: RADV ANV hasvk lavapipe virtio |
| Desktop batch 50, compositor (7: XWayland 24.1, wlroots 0.20.2, labwc 0.20.3, DejaVu …) | **tested** | graphical session tests below |
| Desktop batch 60, Qt 6.11 (4: NASM, libjpeg-turbo, Qt desktop modules in `/usr`, ECM) | compiled | Qt built in 14 min; Wayland, EGL/OpenGL, Vulkan, XCB, libinput, accessibility found |
| Desktop batch 70, LXQt 2.4 (49: LXQt, KF6 parts, polkit, UPower, Breeze icons, MIME database …) | **tested** | graphical session tests below |
| Desktop batch 80, SDDM 0.21 (Wayland greeter in locked-down labwc) | **tested** | login screen check in the session tests |
| Desktop batch 88, Bluetooth (libical, BlueZ) | compiled | service enabled; QEMU has no controller, so it does not start |
| Desktop batch 90, audio (ALSA + UCM, PipeWire, WirePlumber, libpulse, pavucontrol-qt …) | **tested** | PipeWire and WirePlumber run in the session; `pactl` reports the PipeWire server |
| Desktop batch 91, network (NetworkManager, wpa_supplicant, GnuTLS, iw, regulatory db, nm-tray …) | **tested** | NetworkManager active and connected (wired, QEMU); privacy settings in `/etc/NetworkManager/conf.d` |
| Desktop batch 93, firmware: linux-firmware 20261124 (zstd, pruned), Intel CPU microcode 20261110, Intel Sound Open Firmware 2026.09.2 | compiled | linux-firmware signature verified; early microcode image built (Intel + AMD, 19 MB) and loaded by GRUB in all boot tests; applying an update needs a real CPU |
| Desktop batch 94, hardware support (lspci/lsusb, Intel VA-API media driver and legacy driver, gmmlib, libwacom; Mesa rebuilt with VA-API) | **tested** (installed) | `lspci`/`lsusb` list the VM's devices; VA-API drivers present for Intel, AMD, nouveau, virtio; video decoding itself needs real hardware |
| Desktop batch 96, lock screen (swaylock 1.8.6 + Nuke clock patch, swayidle 1.9.1, nuke-lock) | **tested** | without a password: refuses to lock; with one: logind lock engages it, a wrong password keeps it locked, the right one unlocks |
| Kernel: Arch `linux-lts` 6.18.65 configuration as the base + Nuke fragment, 2 amdgpu fixes | **tested** (boots) | 6,352 modules (was 321); all boot and desktop tests pass; built in 11 min |
| Desktop batch 95, look (Plymouth, fastfetch, Kvantum, Inter, JetBrains Mono, Papirus, Nuke artwork and themes) | **tested** | GRUB theme, boot splash, wallpaper, login and lock screens checked on screen; a QTerminal window started as from the desktop is dark (97 % brand navy, 0.1 % light pixels); `fc-match` gives Inter / JetBrains Mono; `fastfetch` reports "Nuke OS" |
| LXQt session, standard VGA (BIOS) | **tested — PASS** | 41/41: GRUB theme; SDDM active; LXQt session, panel, pcmanfm-qt desktop with the Nuke wallpaper; QTerminal window in the dark theme; X11 client via XWayland; context menu; PipeWire; NetworkManager; Bluetooth enabled; fastfetch; theme, icons, style, fonts; zram swap and systemd-oomd active; >5,000 kernel modules, lspci/lsusb, VA-API drivers; lock screen (5 checks); boot splash; login screen; no failed units; **no error-level messages in the boot log**; 533 MiB in use |
| LXQt session, virtio-gpu (UEFI) | **tested — PASS** | 41/41; 583 MiB |
| Safe Graphics Mode, BIOS and UEFI (`nomodeset`, firmware framebuffer) | **tested — PASS** | 41/41 each; 541 / 538 MiB |
| 0.1 boot matrix on the 0.2 ISO (BIOS/UEFI × CD/USB, Recovery) | **tested — PASS** | 5/5 |
| `make security` on the 0.2 system | **tested — PASS** | 23/23 (polkit's setuid helper allowlisted, `pkexec` without setuid) |
| SBOM / package manifests | compiled | 304 components, all with a declared license; 293 packages, 230,431 files (Papirus alone is ~88,000) |

Screenshots: `tests/results/desktop-*-{0a-grub,1-idle,2-menu,3-terminal,4-greeter,8-splash}.png`.
The desktop and login-screen checks require the wallpaper's brand navy over
most of the screen (89–90 % in these runs), so a garbled picture fails. In QEMU
(no 3D acceleration) wlroots declines OpenGL on llvmpipe and renders with its
pixman software renderer; the Mesa hardware drivers are untested (no physical
hardware has been tested).

## Milestone 0.1 Alpha — all exit criteria met (QEMU only)

**Artifact (0.1):** `NukeOS-x86_64.iso`, 395 MiB, SHA-256
`b7cee7f9adf65af19e18b18164d15104c32b99dd9d345e9a58e2d319d20472d2` (since replaced
in `build/output/` by the 0.2 development ISO; reproducible from commit 7face99)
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
| Boot: legacy BIOS, CD | **tested — PASS** | 15/15 checks, shell in 21.2 s, 245 MiB in use, 0 failed units, clean poweroff |
| Boot: UEFI, CD | **tested — PASS** | 15/15 checks, shell in 21.7 s |
| Boot: legacy BIOS, USB stick | **tested — PASS** | 15/15 checks, shell in 21.7 s (after the NUKE-017 fix) |
| Boot: UEFI, USB stick | **tested — PASS** | 15/15 checks, shell in 22.4 s |
| Recovery Mode | **tested — PASS** | root shell (uid 0) in `rescue.target`, clean poweroff; tested via the serial-console variant of the entry |
| Clean-checkout `make all` (no manual steps) | **tested — PASS** | fresh clone at 541c2c3 in a new VM: exit 0 in 2 h 21 min, 134/134 steps, all boot tests pass, `make security` 23/23 (details below) |
| SBOM / package manifest / checksums / reports | compiled | `build/output/`: SBOM 105 components (all with license + SHA-256), 97 package manifests (51,415 files) |

### Test conditions

All boot results come from one ISO (SHA-256 above), on QEMU with TCG software
emulation on an Apple Silicon Mac. Every run was checked for host sleep (none).
Details: `build/output/TEST_REPORT.md`, raw results in `tests/results/`.

## Clean-checkout verification (2026-11-27)

`git clone` of commit 541c2c3 into `build/cache/clean-checkout`, built in a new
VM `nukeos-verify` with `make VM=nukeos-verify all`: one invocation, 16:21–18:43
EST, exit 0, no host sleep. Its outputs stay in the clone's `build/output/`
(raw boot-test results of the second run: `build/output/test-results/` there).

| | session-1 build | clean-checkout build |
|---|---|---|
| ISO size | 413,876,224 B | 413,970,432 B |
| ISO SHA-256 | `b7cee7f9…` | `5ffbf0ca25d4015c702f3cfa67ecff59b386c573a49297f7fb3adf5681fecfd5` |
| packages / files in manifest | 97 / 51,415 | 97 / 51,415 |
| SBOM components | 105 | 105 |
| boot tests (bios-cd, uefi-cd, bios-usb, uefi-usb, recovery) | all PASS | all PASS in two runs: 18:40 inside `make all`, 18:47 again with `make test` (shell 20.9–22.1 s; recovery 19.5–19.8 s) |
| RAM after boot | 245–258 MiB | 245–257 MiB |
| `make security` | 23/23 | 23/23 |
| build time | 5 h 17 min summed over steps, run stage by stage (incl. ~2.5 h host sleep) | 2 h 16 min summed over steps; 2 h 21 min wall clock for the whole `make all` |

The checksums differ: the build is not bit-for-bit reproducible (NUKE-018).

## Measured numbers (QEMU TCG emulation on Apple M5 Pro: not real hardware)

| Metric | Value | Target |
|---|---|---|
| ISO size | 395 MiB | < 3 GB |
| SquashFS | 383 MB compressed from 1.6 GB | — |
| RAM in use after boot (console live session) | 245–258 MiB | idle < 800 MB |
| Time to live shell (software-emulated CPU, all four modes) | 21–22 s | < 20 s on NVMe hardware (not yet measurable) |
| Failed systemd units at boot | 0 | 0 |
| Full clean build, `make all` (M5 Pro, lid open) | 2 h 21 min: toolchain 10 min, ch. 7 15 min, ch. 8 1 h 42 min, extras 5 min, kernel 3.5 min, configure 3 min, ISO 1 min, boot tests 3 min | — |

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
- With the lid open, ran the full matrix. Found and fixed NUKE-017: USB and
  disk boots picked the wrong device. Fixed the recovery-test sequencing. All
  five boot modes pass on the final ISO; `make security` 23/23.
- Clean-checkout verification: a fresh clone built in a new VM with one
  `make all` (exit 0, 2 h 21 min). The first attempt stopped on transient
  download errors (fixed: retries + LFS mirror). The run exposed an empty
  `BUILD_REPORT.md` (fixed) and mixed time zones in the log (now UTC). 0.1
  exit criteria all met.
- Next: milestone 0.2: make-ca/curl, firmware, Mesa/Wayland/labwc, LXQt.

### Session 2 — 2026-11-28
- Built `make xcc`, a native-speed copy of the chroot's GCC, and proved it
  byte-identical (`make xcc-check`). Getting there exposed three faults in my
  first attempts, each caught by the comparison:
  - the C++ header path was stripped by `--with-sysroot=/`;
  - binutils was built without zstd;
  - a `specs` file made GCC drop `libgcc_s` from link lines.
- Added the desktop stage (`make desktop`) and built 93 steps in five batches,
  44 min of build time; LLVM/Clang took ~15 min instead of hours.
- Problems found and fixed:
  - clang compiles were OOM-killed (compile jobs capped, VM swap added);
  - libdrm and cairo silently lost Intel/X11 support when built before
    their optional dependencies (now required);
  - `mkiso` died with SIGPIPE;
  - the chroot lock descriptor leaked into builds;
  - a transient SIGSEGV under Rosetta (NUKE-019, retry).
- First graphical session: labwc on tty1 with XWayland. Desktop tests pass on
  standard VGA, virtio-gpu and Safe Graphics Mode under BIOS and UEFI; the 0.1
  boot matrix and `make security` still pass.
- Qt 6.11 (14 min), LXQt 2.4 and SDDM built (desktop stage now 147 steps,
  69 min). The ISO boots SDDM → LXQt on labwc; the login screen runs as a
  Wayland greeter in a labwc with no menus or shortcuts. Fixed on the way:
  - missing BLFS requirements (XML::Parser → File-ShareDir);
  - polkit's introspection default;
  - menu-cache's GTK-Doc build;
  - lxqt-panel plugins needing unpackaged libraries;
  - startlxqtwayland's first-run dialog (labwc made the default compositor);
  - missing MIME database (desktop icons);
  - `make security` caught polkit's setuid binaries.
- Added sound (PipeWire + WirePlumber, ALSA), NetworkManager with privacy
  defaults, BlueZ, linux-firmware (zstd, pruned), and Nuke branding: original
  logo, wallpaper, icons, Plymouth splash, GRUB theme, SDDM theme, LXQt and
  labwc themes, fastfetch logo (desktop stage now 179 steps).
  `tools/blfs-check-deps.py` checks BLFS requirements before a batch runs.
  Problems found and fixed:
  - Plymouth showed text only: `console=ttyS0` forces its text mode
    (`plymouth.ignore-serial-consoles`);
  - GRUB's `for` does not expand wildcards (theme fonts were not loaded);
  - UEFI Safe Graphics Mode showed a garbled screen once the GRUB menu went
    graphical: GRUB's bochs driver changed the mode behind the firmware, and
    Linux used the firmware's stale mode. Only GOP is used on UEFI now.
    The desktop checks had passed the garbled screen (they counted colours);
    they now require the wallpaper's navy;
  - the first logo resembled a well-known framework's atom logo; redesigned
    around a hexagonal cell and an "N";
  - the wallpaper wordmark sat where 4:3/5:4 screens crop the image (and,
    once moved, under the GRUB menu: GRUB now uses the wallpaper without it);
  - an SBOM entry (lm-sensors, dashed version) had no license.
- Result: 4 desktop runs × 25/25, boot matrix 5/5, `make security` 23/23.
- Round 3 (user request: as much driver support as possible, stability, lock
  screen, a darker and more modern desktop):
  - kernel configured from Arch Linux's `linux-lts` configuration for the same
    release (6,352 modules instead of 321) with Nuke's hardening on top; two
    upstream amdgpu fixes; Intel VMD built in; the initramfs keeps only what
    a live boot can need;
  - early CPU microcode (Intel + AMD), Intel Sound Open Firmware, VA-API
    video drivers, libwacom, lspci/lsusb;
  - lock screen: swaylock with a clock patch of our own, swayidle, nuke-lock
    (refuses to lock a password-less account); signatures of swaylock,
    swayidle and Kvantum verified before pinning;
  - look: Kvantum + KvNuke, Papirus-Dark, Inter / JetBrains Mono, restyled
    panel, menu, notifications, window frames, login screen, darker artwork;
  - stability: zram swap, systemd-oomd; the boot log has no error messages.
  Found and fixed on the way: the fontconfig link pointed into /etc/usr (so
  the font default never applied; the build step now verifies it); the
  test's empty-output probe waited out its timeout; the test launched apps
  without the session environment (so screenshots showed unthemed apps).
- Result: 4 desktop runs × 41/41, boot matrix 5/5, `make security` 23/23.
- Next: a clean-checkout `make all` for 0.2; real-hardware testing; then 0.3
  (installer).
