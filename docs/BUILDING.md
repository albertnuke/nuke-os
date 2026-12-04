# Building Nuke OS

## Host

Supported today: **Apple Silicon Mac** (arm64) with Homebrew, `lima` and
`qemu`. The build runs entirely inside a Lima VM; the target root filesystem is
on that VM's virtual disk. Nothing touches host partitions or devices.

Planned: native **x86_64 Linux** hosts (the same scripts run on any LFS-capable
host without the Rosetta layer; `make vm` will be skipped there).

Resources used by the VM (`tools/lima/nukeos-builder.yaml`): 14 vCPUs, 16 GiB
RAM, 160 GiB sparse disk. Adjust `cpus`/`memory` for smaller machines;
`NUKE_JOBS` overrides parallelism.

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
