#!/bin/bash
# Stage "prepare" (LFS ch. 2-4) — runs as root on the build VM.
# Creates the isolated target root $LFS (a plain directory on the VM's own ext4
# disk — no host partitions or devices are touched), its minimal layout, the
# unprivileged 'lfs' build user, and the rootfs build id used by checkpoints.
source "$(dirname "$0")/../lib/common.sh"
[[ $EUID -eq 0 ]] || die "prepare.sh must run as root on the build VM"
[[ $LFS == /mnt/lfs ]] || die "refusing unexpected LFS=$LFS"
[[ ! -f /.nukeos-chroot ]] || die "must not run inside the chroot"
grep -q 'lima' /etc/hostname 2>/dev/null || warn "not on the Lima build VM? hostname=$(cat /etc/hostname)"

mkdir -p "$LFS"
if [[ ! -f $LFS/.nukeos-build-id ]]; then
  cat /proc/sys/kernel/random/uuid > "$LFS/.nukeos-build-id"
  log "new rootfs, build id $(build_id)"
fi

# LFS 13.1 §4.2 minimal layout (x86_64 target, so lib64 is always created)
mkdir -p "$LFS"/{etc,var,tools,work} "$LFS"/usr/{bin,lib,sbin} "$LFS/lib64"
for i in bin lib sbin; do [[ -L $LFS/$i ]] || ln -s usr/$i "$LFS/$i"; done

# §4.3 build user
getent group lfs >/dev/null || groupadd lfs
id lfs >/dev/null 2>&1 || useradd -s /bin/bash -g lfs -m -k /dev/null lfs
if [[ ! -f $LFS/.nukeos-chown-done ]]; then   # only before ch.7 changes ownership to root
  chown lfs "$LFS"/{usr{,/*},var,etc,tools,lib64,work}
fi
[[ ! -e /etc/bash.bashrc ]] || mv /etc/bash.bashrc /etc/bash.bashrc.NOUSE
log "prepared $LFS (build id $(build_id))"
