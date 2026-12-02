# Proposal: a dedicated, throwaway build VM (NUKE-013 item 4)

**Status: proposal only.** Nothing is provisioned, bought or changed. Prices were read from the
official pages on 2026-12-02 (links below); anything not read from a page is marked *Assumption*.
Author: FORGE. Needs Albert's approval before any provider account, purchase or host change.

## Why

A merge PASS needs a build from a fresh rootfs plus a boot and install test (SENTINEL, NUKE-011/012).
No such run has been done since the NUKE-010 patches. The only supported host today is aarch64
Lima on Apple Silicon (`docs/BUILDING.md`), which ties up Albert's Mac for hours. Per the NUKE-013
brief, the v0.2.1 build took 242 min on a 14-core Mac.

## Options

| | A. Cloud VM (x86_64) | B. Lima on Albert's Mac | C. VM on Albert's Ubuntu homelab |
|---|---|---|---|
| Host fit | x86_64: `NUKE_XCC=0`, no Rosetta. **Needs porting** (see Risks) | The supported, tested path (aarch64 + Rosetta, `NUKE_XCC=1`) | x86_64 if the homelab is x86 (*Assumption*: specs unknown). Same porting work as A |
| Isolation | Strong: throwaway, no Albert data | Medium: shares the Mac, one project mount | Medium: shares the homelab |
| Cost | Cents to a few dollars per build (below) | $0 extra, Mac busy about 4 h | $0 extra plus power (*Assumption*) |
| Fresh rootfs each time | Yes by construction (new VM) | Manual (`rm -rf /mnt/lfs`) | Possible with VM snapshots |
| Touches Albert's machines | No | Yes | Yes (needs approval) |

**Recommendation: A**, with B as the fallback until A has been validated once.
ARM cloud (e.g. Hetzner CAX, AWS Graviton) does not help: Rosetta is Apple-only, so x86_64 chroot code would
run under qemu-user, which is slower than Rosetta (*Assumption*).

## Specs (for A)

| Resource | Recommendation | Reason |
|---|---|---|
| vCPU | 16 (the Mac VM had 14) | `NUKE_JOBS` follows vCPU count |
| RAM | **32 GiB** (Mac VM: 16 GiB) | BUILD_STATUS records clang compiles OOM-killed at 16 GiB, fixed by capping jobs and adding swap; Qt6 and LLVM link steps are the peaks |
| Swap | 16 GiB swap file (safety net, not for speed) | same OOM history |
| Disk | at least 250 GiB NVMe (Mac VM: 160 GiB sparse; real use *not measured here*) | rootfs, source cache, build trees, ISO, test disks |
| OS | Debian 13 (same as the Lima guest) | matches `vm-provision.sh` |

## Cost (compute only; build assumed 4.5 h billed = 242 min build plus about 30 min of tests; *Assumption*, a native x86 build could be faster or slower)

| Provider and plan | Specs | Price | Per build | 6 builds/month |
|---|---|---|---|---|
| Hetzner CPX62 (shared) | 16 vCPU, 32 GB, 640 GB NVMe | EUR 0.1779/h, ex VAT, first-listed location (*Assumption*: location) | about EUR 0.80 | about EUR 4.80 |
| Hetzner CCX43 (dedicated) | 16 vCPU, 64 GB, 360 GB NVMe | EUR 0.3766/h | about EUR 1.70 | about EUR 10.20 |
| DigitalOcean CPU-Optimized | 16 vCPU, 32 GiB, 200 GiB | USD 0.50/h (per-second billing since 2026-01-01) | about USD 2.25 | about USD 13.50 |
| AWS EC2 spot, 16 vCPU / 32 GiB class (e.g. c7a.4xlarge) | n/a | **Not verified**: the spot page's price table is dynamic and did not load. *Assumption*: about USD 0.25 to 0.40/h, so about USD 1.1 to 1.8 per build | | |

Leaving a server running costs the monthly price instead (CPX62 EUR 110.99, DO USD 336), so **destroy it after each
build**. 6 builds per month (a weekly security build plus retries) is an *Assumption*. Not included: snapshot or
volume storage, taxes, egress (the downloads are small next to the included traffic). Hetzner's general-purpose
page said some plans were "currently unavailable" in some locations; check at order time.

## How a run works

1. Create a VM from a clean Debian 13 image with a cloud-init script (packages from `build/scripts/host/vm-provision.sh`
   plus `qemu-system-x86`, `ovmf`, `python3`). No Albert credentials, no SSH agent forwarding, no tokens: the repo is
   public, so clone over https at the commit under test.
2. **Fresh-rootfs build:** `make download` (MD5/SHA-256/GPG pins verified) then `check`, `toolchain`, `base`, `desktop`,
   `kernel`, `configure`, `iso`. The new VM has no checkpoints, so every step runs. `iso` runs the 2 GiB size gate
   and prints the size; the stage fails if the ISO is over `NUKE_ISO_MAX_BYTES`.
3. **Boot test:** `tests/boot/qemu-boot-test.py` (BIOS and UEFI, CD and USB, recovery). The harness already uses TCG software
   emulation (`accel: tcg` in its JSON), so no KVM or nested virtualisation is needed. OVMF is at `/usr/share/OVMF`, which the harness searches.
4. **Install test:** `tests/install/qemu-install-test.py` (Calamares onto a blank virtual disk, UEFI and BIOS), then the
   installed system is booted.
5. Copy out only: the ISO, `SHA256SUMS`, `iso-boot-report.txt`, `tests/results/*.json`, logs. Verify checksums on
   the receiving side, then **destroy the VM**. Nothing is kept on the VM.

## Security

- Throwaway: one VM per build, destroyed afterwards; no secrets, keys or tokens on it; no inbound ports except SSH
  from one address (provider firewall); key-only SSH with a one-off key.
- The build downloads pinned sources over https and checks their hashes. A hash mismatch stops the build.
- Output is copied off; the VM is never reused, so a compromised build cannot persist.
- Signing and tagging stay with Albert, off the VM. Releases need his approval anyway (ORG.md).

## Risks and open items

- **Porting (largest):** `make` wraps every stage in `limactl shell` (`LIMA :=` in the Makefile), and BUILDING.md lists native
  x86_64 hosts as *planned*, not tested. A first run needs a small Makefile change (empty `LIMA`) and `NUKE_XCC=0`. Expect one
  or two fix-up iterations (*Assumption*). Falling back to B costs nothing until A works.
- Native x86_64 runs the book's full test suites (`NUKE_TESTS=all` is recommended there), which adds time (not measured).
- Build time on 16 x86 vCPUs is unmeasured. The first run should be timed and the cost table updated.
- The build is not bit-for-bit reproducible (NUKE-018), so a rebuilt ISO has a different SHA-256 from earlier ones.

## Decisions for Albert

1. Is a cloud provider acceptable (needs an account and a payment method, which only Albert can set up)? If not, B or C.
2. If yes: Hetzner CPX62 (cheapest verified) or DigitalOcean (per-second billing, USD)?
3. Approve a porting task (empty `LIMA` plus `NUKE_XCC=0`) on a branch, still with no build until approved.

## Sources

- Hetzner general purpose: https://www.hetzner.com/cloud/general-purpose
- Hetzner regular performance: https://www.hetzner.com/cloud/regular-performance
- Hetzner server overview: https://docs.hetzner.com/cloud/servers/overview/
- DigitalOcean Droplets: https://www.digitalocean.com/pricing/droplets
- AWS Spot pricing: https://aws.amazon.com/ec2/spot/pricing/ (table did not load; AWS figures are an Assumption)
