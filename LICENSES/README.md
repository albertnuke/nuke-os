# Licenses

## Nuke OS project files

The build system, scripts, configuration files, tests and documentation in
this repository are released under the MIT License:

    Copyright (c) 2026 The Nuke OS contributors

    Permission is hereby granted, free of charge, to any person obtaining a copy
    of this software and associated documentation files (the "Software"), to deal
    in the Software without restriction, including without limitation the rights
    to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
    copies of the Software, and to permit persons to whom the Software is
    furnished to do so, subject to the following conditions:

    The above copyright notice and this permission notice shall be included in
    all copies or substantial portions of the Software.

    THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
    IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
    FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
    AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
    LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
    OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
    SOFTWARE.

The build instructions are derived from the Linux From Scratch and Beyond
Linux From Scratch books. LFS/BLFS instructions are MIT-licensed; the books'
text is CC BY-NC-SA 2.0 and is **not** redistributed here (it is downloaded to
the git-ignored `build/cache/`).

## Packaged software

Every program in the ISO keeps its upstream license. The declared license of
each source package is listed in
[`packages/sources/licenses.tsv`](../packages/sources/licenses.tsv) and in
`build/output/SBOM.json`. These are upstream declarations, not a legal audit.

**Source availability (GPL and similar).** The exact source tarballs and
patches used for a release are listed with URLs and SHA-256 sums in
`packages/sources/sources.list` and `packages/manifests/sources.sha256`. Every
public release ships them alongside the ISO: for 0.2 Alpha (development
build), the two `NukeOS-0.2-alpha-dev-sources-*.tar` archives on its
[release page](https://github.com/albertnuke/nuke-os/releases/tag/v0.2.0-alpha-dev)
(359 files, each matching the pinned checksums), together with the tagged
build scripts that turn them into the image.
