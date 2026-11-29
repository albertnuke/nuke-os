#!/bin/bash
# Stage "packages" (milestone 0.4, system updates): pacman packages, the
# repository (build/output/repo/) and the image's package database, made from
# the build's per-package file manifests (mkpackages.py). Runs inside the
# chroot after "configure" and before "iso"; it re-applies on every build, as
# the configure stage does, because it depends on everything before it.
source "$(dirname "$0")/../lib/common.sh"
[[ -f /.nukeos-chroot ]] || die "must run inside the chroot"
ckpt_clear packages.repo
step packages.repo "python3 $NUKE_SCRIPTS/nuke/mkpackages.py" /var/lib/pacman/local
log "packages: $(grep -c . "$NUKE_BUILD/output/repo/PACKAGES.txt") in $NUKE_BUILD/output/repo"
