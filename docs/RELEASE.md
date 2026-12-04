# Publishing a Nuke OS release

For maintainers. A release is the ISO and its evidence, built from a tagged
commit and tested before it is published.

## 1. Build and test

From a clean checkout of the commit to release (the same command anyone can
run; see [BUILDING.md](BUILDING.md)):

```bash
make all
```

```bash
make test-desktop
```

```bash
make test-install
```

```bash
make security
```

All must pass. `build/output/` then holds:

| File | What |
|---|---|
| `NukeOS-x86_64.iso` | the image (must stay under GitHub's 2 GiB limit per release file) |
| `NukeOS-x86_64.iso.sha256` | the ISO's checksum alone (`sha256sum -c NukeOS-x86_64.iso.sha256`) |
| `SHA256SUMS` | checksums of the ISO, `SBOM.json` and `PACKAGE_MANIFEST.json` |
| `SBOM.json` | CycloneDX list of every source package, version, checksum and declared license |
| `PACKAGE_MANIFEST.json` | which files each package installed |
| `BUILD_REPORT.md`, `TEST_REPORT.md` | build steps and test results |

## 2. Sign (recommended)

Sign the checksum file with the project's release key so users can check
that the download is yours:

```bash
gpg --armor --detach-sign build/output/SHA256SUMS
```

Publish the public key (for example in the repository as
`docs/release-key.asc` and on keys.openpgp.org) and its fingerprint in the
release notes. **Never commit or upload the private key.** The module-signing
key the kernel build uses is generated per build and destroyed with the build
tree; it is not a release key.

## 3. Publish on GitHub

1. Tag the commit: `git tag -s v0.2.0-alpha -m "Nuke OS 0.2 Alpha"` and push
   the tag.
2. Create a release from the tag, marked as a **pre-release**.
3. Attach `NukeOS-x86_64.iso`, `NukeOS-x86_64.iso.sha256`, `SHA256SUMS`
   (and `SHA256SUMS.asc`),
   `SBOM.json`, `PACKAGE_MANIFEST.json`, `BUILD_REPORT.md`, `TEST_REPORT.md`.
4. Release notes: the CHANGELOG section, the known issues that matter most
   (real hardware: one user report from a laptop; the fixes are verified
   only in QEMU; Secure Boot off, no base-system updates,
   no disk encryption), and the checksum.

## 4. Source availability

The ISO contains GPL and LGPL software. Its exact sources are pinned in
`packages/sources/sources.list` with checksums, and `make download` fetches
them from their upstream locations. If an upstream location disappears, the
project must still be able to provide the sources (GPL v2 §3, v3 §6): keep
`build/cache/sources/` for every published release, or publish it alongside
the release. GitHub limits each release file to 2 GiB, so split the files
listed in `packages/manifests/sources.sha256` into plain tar archives under
that size (0.2: `NukeOS-0.2-alpha-dev-sources-1-of-2.tar` and `-2-of-2.tar`,
1.56 GB each), check them by unpacking and running `shasum -a 256 -c`
against that list, and attach them with the list as `SOURCES.sha256`.
