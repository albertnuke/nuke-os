# Building Nuke OS

## Host

Supported today: **Apple Silicon Mac** (arm64) with Homebrew, `lima` and
`qemu`. The build runs entirely inside a Lima VM; the target root filesystem is
on that VM's virtual disk. Nothing touches host partitions or devices.

Also supported (0.3.1): a native **x86_64 Linux** host, for example a Debian 13
x86_64 machine. See [Native x86_64 Linux host](#native-x86_64-linux-host).

Resources used by the VM (`tools/lima/nukeos-builder.yaml`): 14 vCPUs, 16 GiB
RAM, 160 GiB sparse disk. Adjust `cpus`/`memory` for smaller machines;
`NUKE_JOBS` overrides parallelism.

### Native x86_64 Linux host

`NUKE_HOST=native` replaces the Lima VM with a Debian 13 x86_64 *build root*
that you provide: a directory tree (or machine) with this checkout at
`/nukeos`, on a block-device-backed filesystem with at least 60 GiB free. Every
command that goes into the VM on a Mac goes through a *runner* instead: a
program of yours that executes its arguments as root inside that build root
(for example a small `chroot`/`systemd-nspawn`/`unshare` wrapper). The runner
is operator tooling and is not part of this repository.

```sh
make NUKE_HOST=native LIMA="sudo /path/to/runner --" NUKE_XCC=0 all
make NUKE_HOST=native LIMA="sudo /path/to/runner --" NUKE_XCC=0 desktop BATCH="10 20"
```

- `make vm` does not call `limactl`: it only runs
  `$(LIMA) sudo bash /nukeos/build/scripts/host/vm-provision.sh` (Debian
  packages; the build root needs `sudo`). Every other stage uses `$(LIMA)` as
  on a Mac, so the chroot stages follow automatically.
- `NUKE_XCC=0` is right on x86_64: `make xcc` exists only to speed up the
  emulated x86_64 chroot on an aarch64 VM; on x86_64 the chroot's own
  compiler already runs natively.
- `make check` reports "native x86_64 host" instead of the Rosetta check and
  accepts any block-device-backed root. `vm-provision.sh` sets up Rosetta,
  `rosettad` and the 8 GiB `/swapfile` only on aarch64 and never calls
  `systemctl` on x86_64.
- The QEMU test targets use `caffeinate -i` only where it exists (macOS).
- Without `NUKE_HOST=native` (default `NUKE_HOST=lima`) nothing changes on a Mac.

## Pipeline

```
make vm         create + provision Lima VM (Debian 13, Rosetta binfmt + AOT cache)
make check      LFS §2.2 host requirements, isolation checks
make download   sources.list → build/cache/sources (MD5/SHA-256/GPG verified, SHA-256 pinned)
make toolchain  LFS ch.4–6 as user 'lfs' (cross build, native speed)
make base       LFS ch.7–8 + extras inside the chroot (x86_64 via Rosetta)
make desktop    BLFS batches: graphics, Qt, LXQt, SDDM, sound, network, branding, installer, apps
make kernel     cross-compiled natively with the ch.5 cross GCC, installed in chroot
make configure  strip, clean up, configuration overlay, security baseline
make iso        SquashFS + initramfs + GRUB hybrid ISO (2 GiB limit, .sha256) + release metadata
make test       QEMU boot tests on the host
```

Measured on an Apple M5 Pro (18 cores, 24 GB): toolchain ≈ 10 min, kernel
(cross) ≈ see BUILD_STATUS.md, base under emulation: several hours
(KNOWN_ISSUES NUKE-003).

## Resuming and rebuilding

- Every step writes `build/checkpoints/<step>.done` after its outputs are
  validated. Re-running a target skips completed steps. `make status` shows
  progress.
- To rebuild one step, delete its checkpoint and re-run the target. Steps are
  not undone first. Rebuilding an LFS package re-installs it over itself, as
  the book does.
- Recreating the rootfs (`rm -rf /mnt/lfs` in the VM) invalidates every
  checkpoint automatically (build id mismatch).
- After chapter 7 a backup of the temporary system is kept in the VM at
  `/var/lib/nukeos/backups/`.

## Test policy

`NUKE_TESTS=critical` (default) runs the binutils and GMP suites plus the
toolchain sanity checks. `NUKE_TESTS=all` runs every suite in the book
(recommended on native x86_64, see KNOWN_ISSUES NUKE-002). `NUKE_TESTS=none`
skips suites, but the sanity checks still run.

## Debugging

- `make chroot` opens a shell in the target system with all mounts set up.
- Logs: `build/logs/<stage>/<package>.log`. A failing step prints its last 40
  lines and stops the build.
- `tests/diag/*.c` are small probes for emulator behaviour.
