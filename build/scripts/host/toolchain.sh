#!/bin/bash
# make toolchain — LFS chapters 4-6 (root on the build VM; builds run as 'lfs').
source "$(dirname "$0")/../lib/common.sh"
[[ $EUID -eq 0 ]] || die "run as root on the build VM"
"$NUKE_SCRIPTS/host/prepare.sh"
if [[ -f $LFS/.nukeos-chown-done ]]; then
  preserve_cross_tools
  log "chapter 7 has already taken ownership of \$LFS; chapters 5-6 are final"; exit 0
fi
# LFS ch.7 deletes /tools. Keep a copy of the cross toolchain on the VM so the
# kernel can be cross-compiled at native speed (nuke/kernel.sh).
preserve_cross_tools() {
  local dst=/var/lib/nukeos/cross-tools
  [[ -x $dst/bin/$LFS_TGT-gcc ]] && return 0
  [[ -x $LFS/tools/bin/$LFS_TGT-gcc ]] || { warn "no cross toolchain in \$LFS/tools to preserve"; return 0; }
  mkdir -p /var/lib/nukeos && cp -a "$LFS/tools" "$dst" && log "cross toolchain preserved at $dst"
}
as_lfs() {
  su lfs -s /bin/bash -c "env -i HOME=/home/lfs TERM=${TERM:-dumb} LFS=$LFS \
    NUKE_JOBS=$NUKE_JOBS NUKE_TESTS=$NUKE_TESTS /bin/bash $1"
}
as_lfs "$NUKE_SCRIPTS/lfs/ch5-cross-toolchain.sh"
as_lfs "$NUKE_SCRIPTS/lfs/ch6-temp-tools.sh"
preserve_cross_tools
log "toolchain stage complete"
