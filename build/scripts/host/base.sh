#!/bin/bash
# make base — LFS chapters 7-8 plus the Nuke OS extras (root on the build VM).
#   base.sh            ch7 -> backup -> ch8 -> extras
#   base.sh ch7|ch8|extras   run one part only
source "$(dirname "$0")/../lib/common.sh"
[[ $EUID -eq 0 ]] || die "run as root on the build VM"
BACKUP_DIR=/var/lib/nukeos/backups
part=${1:-all}

# LFS §7.2: hand the tree to root (once) — after this chapters 5-6 are frozen.
for c in ch5.libstdcxx ch6.gcc-pass2; do ckpt_done $c || die "toolchain incomplete ($c) — run: make toolchain"; done
if [[ ! -f $LFS/.nukeos-chown-done ]]; then
  chown --from lfs -R root:root "$LFS"/{usr,var,etc,tools,lib64,work}
  touch "$LFS/.nukeos-chown-done"
fi

# Safety net: keep the cross toolchain before chapter 7 removes /tools.
if [[ ! -x /var/lib/nukeos/cross-tools/bin/$LFS_TGT-gcc && -x $LFS/tools/bin/$LFS_TGT-gcc ]]; then
  mkdir -p /var/lib/nukeos && cp -a "$LFS/tools" /var/lib/nukeos/cross-tools
fi
CHROOT="$NUKE_SCRIPTS/host/chroot.sh"
if [[ $part == all || $part == ch7 ]]; then
  "$CHROOT" "$NUKE_SCRIPTS/lfs/ch7-chroot-tools.sh"
  # LFS §7.13: recovery point before the final system build (kept on the VM disk).
  if [[ ! -f $BACKUP_DIR/lfs-temp-tools-$(build_id).tar.zst ]]; then
    mkdir -p "$BACKUP_DIR"
    log "backing up temporary system to $BACKUP_DIR"
    tar --exclude=./work --exclude=./nukeos -C "$LFS" -cpf - . | zstd -T0 -q -o "$BACKUP_DIR/lfs-temp-tools-$(build_id).tar.zst"
  fi
fi
[[ $part == all || $part == ch8 ]]    && "$CHROOT" "$NUKE_SCRIPTS/lfs/ch8-base-system.sh"
[[ $part == all || $part == extras ]] && "$CHROOT" "$NUKE_SCRIPTS/nuke/base-extras.sh"
log "base stage ($part) complete"
