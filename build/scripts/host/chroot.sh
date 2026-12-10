#!/bin/bash
# chroot.sh SCRIPT [ARGS...] — run a build script inside the LFS chroot (root, build VM).
#
# Mounts (LFS §7.3) the virtual kernel filesystems, plus the project folder:
#   $LFS/nukeos                     <- /nukeos (READ-ONLY bind; protects host files)
#   $LFS/nukeos/build/logs          <- writable bind
#   $LFS/nukeos/build/checkpoints   <- writable bind
#   $LFS/nukeos/packages/manifests  <- writable bind, except
#   $LFS/nukeos/packages/manifests/sources.sha256 <- READ-ONLY bind (the source pins
#                                      that unpack()/src() check; F13)
#   $LFS/nukeos/build/output        <- writable bind
#   $LFS/tools/xcc                  <- /tools/xcc, READ-ONLY, only with NUKE_XCC=1
#                                      (native-speed compiler, see host/xcc.sh)
# Everything is unmounted again on exit, so the rootfs never retains host mounts.
source "$(dirname "$0")/../lib/common.sh"
[[ $EUID -eq 0 ]] || die "run as root on the build VM"
[[ $# -ge 1 ]] || die "usage: chroot.sh SCRIPT [ARGS]"
[[ -x $LFS/usr/bin/bash ]] || die "no bash in \$LFS — build the toolchain first"

RW_DIRS=(build/logs build/checkpoints packages/manifests build/output)
PINS=packages/manifests/sources.sha256      # read-only inside the writable manifests bind

# One chroot session at a time: a second session's exit would otherwise unmount
# the filesystems the first one is still using.
exec 9>/run/nukeos-chroot.lock
flock -n 9 || { log "another chroot stage is running; waiting for it"; flock 9; }

mount_all() {
  mkdir -p "$LFS"/{dev,proc,sys,run,nukeos}
  mountpoint -q "$LFS/dev"     || mount --bind /dev "$LFS/dev"
  mountpoint -q "$LFS/dev/pts" || mount -t devpts devpts -o gid=5,mode=0620 "$LFS/dev/pts"
  mountpoint -q "$LFS/proc"    || mount -t proc proc "$LFS/proc"
  mountpoint -q "$LFS/sys"     || mount -t sysfs sysfs "$LFS/sys"
  mountpoint -q "$LFS/run"     || mount -t tmpfs tmpfs "$LFS/run"
  if [[ -h $LFS/dev/shm ]]; then install -d -m 1777 "$LFS$(realpath /dev/shm)"
  else mountpoint -q "$LFS/dev/shm" || mount -t tmpfs -o nosuid,nodev tmpfs "$LFS/dev/shm"; fi
  if ! mountpoint -q "$LFS/nukeos"; then
    mount --bind "$NUKE_ROOT" "$LFS/nukeos"
    mount -o remount,bind,ro "$LFS/nukeos"
    local d
    for d in "${RW_DIRS[@]}"; do
      mkdir -p "$NUKE_ROOT/$d"
      mount --bind "$NUKE_ROOT/$d" "$LFS/nukeos/$d"
    done
    [[ -f $NUKE_ROOT/$PINS ]] || die "missing $PINS"
    mount --bind "$NUKE_ROOT/$PINS" "$LFS/nukeos/$PINS"
    mount -o remount,bind,ro "$LFS/nukeos/$PINS"
  fi
  # Rosetta AOT translation cache (build-speed only): share rosettad's socket.
  if [[ -S /var/cache/rosettad/uds/rosetta.sock ]]; then
    # An empty cache entry can be a translation that never completed; Rosetta
    # then aborts every later run of that library ("AOT header specified too
    # many segments", SIGTRAP). Entries are regenerated on demand.
    find /var/cache/rosettad -maxdepth 1 -name '*.aotcache' -size 0 -delete 2>/dev/null || true
    mkdir -p "$LFS/var/cache/rosettad" "$LFS/run/rosettad"
    mountpoint -q "$LFS/var/cache/rosettad" || mount --bind /var/cache/rosettad "$LFS/var/cache/rosettad"
    ln -sf /var/cache/rosettad/uds/rosetta.sock "$LFS/run/rosettad/rosetta.sock"
  fi
  # Native-speed compiler (desktop stages only; never during ch7-8, whose
  # cleanup removes /tools). /tools is excluded from the ISO and manifests.
  if [[ ${NUKE_XCC:-0} == 1 ]]; then
    [[ -x /tools/xcc/wrap/gcc ]] || die "NUKE_XCC=1 but /tools/xcc is not built (run: make xcc)"
    mkdir -p "$LFS/tools/xcc"
    if ! mountpoint -q "$LFS/tools/xcc"; then
      mount --bind /tools/xcc "$LFS/tools/xcc"
      mount -o remount,bind,ro "$LFS/tools/xcc"
    fi
  fi
  touch "$LFS/.nukeos-chroot"
}

# umount_one PATH — retry briefly (virtiofs binds can be transiently busy while
# another process writes through the same share), then detach lazily.
umount_one() {
  mountpoint -q "$1" || return 0
  local i
  for i in 1 2 3 4 5; do umount "$1" 2>/dev/null && return 0; sleep 1; done
  warn "$1 busy; detaching lazily"; umount -l "$1" || true
}
umount_all() {
  local d m
  # (a file bind mount: mountpoint(1) only handles directories)
  if findmnt -n --mountpoint "$LFS/nukeos/$PINS" >/dev/null 2>&1; then
    umount "$LFS/nukeos/$PINS" 2>/dev/null || umount -l "$LFS/nukeos/$PINS" || true
  fi
  for d in "${RW_DIRS[@]}"; do umount_one "$LFS/nukeos/$d"; done
  umount_one "$LFS/nukeos"
  umount_one "$LFS/var/cache/rosettad"
  umount_one "$LFS/tools/xcc"
  umount_one "$LFS/dev/shm"
  umount_one "$LFS/dev/pts"
  for m in sys proc run dev; do umount_one "$LFS/$m"; done
  rm -f "$LFS/.nukeos-chroot"
  true
}
trap 'rc=$?; umount_all; exit $rc' EXIT

mount_all
script=$1; shift
log "chroot: $script"
# 9>&-: the lock stays held by this script; build processes do not inherit it
# (an inherited descriptor shows up as a leak in fd-leak test suites).
chroot "$LFS" /usr/bin/env -i HOME=/root TERM="${TERM:-dumb}" \
  PATH=/usr/bin:/usr/sbin NUKE_JOBS="$NUKE_JOBS" NUKE_TESTS="$NUKE_TESTS" NUKE_XCC="${NUKE_XCC:-0}" \
  /bin/bash "$script" "$@" 9>&-
