# Kernel patches

Applied in file-name order to the kernel.org tarball by
`build/scripts/nuke/kernel.sh`. Only fixes from upstream maintainers that are
not yet in the stable release we build.

| Patch | Origin | Why |
|---|---|---|
| `0001-drm-amdgpu-avoid-memory-allocation-in-the-critical-c.patch` | Christian König (AMD), reviewed by Alex Deucher; as carried by Arch Linux `linux-lts` 6.18.65-2 | GPU job submissions could fail or deadlock when the driver ran out of VM IDs and had to allocate memory ([drm/amd#4258](https://gitlab.freedesktop.org/drm/amd/-/issues/4258)) |
| `0002-drm-amdgpu-use-GFP_ATOMIC-instead-of-NOWAIT-in-the-c.patch` | same | same issue: job submissions failing with ENOMEM |

SHA-256 (identical to the checksums in Arch's PKGBUILD):
`a5497e9e0a47a581cf7d259419b1ede98096512d2e671222caf59a06816c9167` (0001),
`44caa7c6a79055539f16ab118bece58934cdf93557643a50017634366c864b91` (0002).
License: GPL-2.0-only, like the kernel.

NUKE-010 (2026-12-02): both patches still apply to linux-6.18.66 in order
(`git apply --check` and `patch -Np1 --dry-run`, offsets only, no fuzz).

NUKE-018 (2026-12-08): both patches are still needed with linux-6.18.67 (neither
is in the 6.18.67 ChangeLog; neither reverse-applies) and still apply in order
(`patch -Np1 --dry-run`: 0001 with a 1-line offset, 0002 cleanly on top of 0001).
