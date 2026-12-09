# Kernel base configuration

`arch-linux-lts-6.18.65-2.config` is the x86_64 configuration of Arch Linux's
`linux-lts` package for the same kernel release (6.18.65), used as the starting
point so that Nuke OS supports the same broad range of hardware as a mainstream
distribution kernel (about 6,200 driver modules, against about 300 from
`x86_64_defconfig`). Nuke OS's own settings (`../nukeos.fragment`) are merged on
top and win where they differ: hardening, AppArmor, built-in live-boot drivers,
no debug info, module signing with a per-build key.

| | |
|---|---|
| Source | https://gitlab.archlinux.org/archlinux/packaging/packages/linux-lts |
| File | `config.x86_64` at commit `b405a0e06a3074ed0b844a042f9b4e79327a676a` ("6.18.65-2", 2026-11-28) |
| SHA-256 | `a9d691733eb835297003fb1a26e6a6073e10cf8c0f5598a0fff4862b3f726ebb` |
| License | 0BSD (Arch Linux contributors; the package repository's `REUSE.toml` covers `config.*`) |

The file is unmodified. To move to a newer kernel release, take the matching
`config.x86_64` from the same repository and record it here.

Since NUKE-018 (0.3.1) the kernel built is 6.18.67 (two stable releases newer); this
6.18.65-2 base config is still used and `make olddefconfig` resolves any new
options. Replace it with Arch's config for the built release when one is published.
