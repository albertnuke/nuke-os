#!/bin/bash
# Nuke OS build library. Sourced by every stage script, on the build VM and inside
# the LFS chroot (where the project is bind-mounted read-only at /nukeos, with
# build/logs, build/checkpoints and packages/manifests bind-mounted writable).
#
# Checkpoints: a step is only skipped when build/checkpoints/<step>.done exists AND
# records the same build id as the current rootfs ($ROOTFS/.nukeos-build-id).
# Recreating the rootfs therefore invalidates every checkpoint automatically.

set -o errexit -o nounset -o pipefail
shopt -s nullglob

NUKE_ROOT=/nukeos
NUKE_BUILD=$NUKE_ROOT/build
NUKE_SCRIPTS=$NUKE_BUILD/scripts
NUKE_SOURCES=$NUKE_BUILD/cache/sources
NUKE_LOGS=$NUKE_BUILD/logs
NUKE_CKPT=$NUKE_BUILD/checkpoints
NUKE_MANIFESTS=$NUKE_ROOT/packages/manifests
source "$NUKE_ROOT/VERSION"                       # NUKE_VERSION_ID, NUKE_VERSION_STAGE
NUKE_VERSION="$NUKE_VERSION_ID $NUKE_VERSION_STAGE"
LFS_TGT=x86_64-lfs-linux-gnu

# Inside the chroot the target root is "/", outside it is $LFS.
if [[ -f /.nukeos-chroot ]]; then
  ROOTFS=""
else
  LFS=${LFS:-/mnt/lfs}
  ROOTFS=$LFS
fi
NUKE_WORK=$ROOTFS/work
NUKE_JOBS=${NUKE_JOBS:-$(nproc)}
export MAKEFLAGS="-j$NUKE_JOBS" TESTSUITEFLAGS="-j$NUKE_JOBS"
# Test policy: none | critical (binutils, gmp; gcc sanity checks always run) | all
NUKE_TESTS=${NUKE_TESTS:-critical}

_c() { [[ -t 2 ]] && printf '\033[%sm' "$1" || true; }
log()  { printf '%s[nuke %s]%s %s\n' "$(_c '1;36')" "$(date -u +%H:%M:%SZ)" "$(_c 0)" "$*" >&2; }
warn() { printf '%s[nuke WARN]%s %s\n' "$(_c '1;33')" "$(_c 0)" "$*" >&2; }
die()  { printf '%s[nuke FAIL]%s %s\n' "$(_c '1;31')" "$(_c 0)" "$*" >&2; exit 1; }

source "$(dirname "${BASH_SOURCE[0]}")/patches.sh"
source "$(dirname "${BASH_SOURCE[0]}")/guards.sh"

build_id() { cat "$ROOTFS/.nukeos-build-id" 2>/dev/null || echo none; }

ckpt_file() { echo "$NUKE_CKPT/$1.done"; }
ckpt_done() {
  local f; f=$(ckpt_file "$1")
  [[ -f $f ]] && grep -qx "build_id=$(build_id)" "$f"
}
ckpt_mark() {
  mkdir -p "$NUKE_CKPT"
  printf 'step=%s\nbuild_id=%s\nfinished=%s\nseconds=%s\nstatus=compiled\n' \
    "$1" "$(build_id)" "$(date -u +%FT%TZ)" "${2:-0}" > "$(ckpt_file "$1")"
}
ckpt_clear() { rm -f "$(ckpt_file "$1")"; }

tests_wanted() { # tests_wanted critical|all
  case $NUKE_TESTS in all) return 0 ;; critical) [[ $1 == critical ]] ;; *) return 1 ;; esac
}

# verify_source FILE — FILE (in build/cache/sources) must match its SHA-256 pin
# in packages/manifests/sources.sha256 (read-only inside the chroot), so no
# stage builds from a cached file that was changed after 'make verify'.
verify_source() {
  local f=$NUKE_SOURCES/$1 pin pinned sha
  pin=$NUKE_MANIFESTS/sources.sha256
  [[ -f $f ]] || die "missing source $1 (run: make download)"
  [[ -f $pin ]] || die "missing $pin"
  pinned=$(awk -v f="$1" '$2 == f {print $1}' "$pin")
  [[ -n $pinned ]] || die "no SHA-256 pin for $1 in packages/manifests/sources.sha256"
  [[ $pinned != *$'\n'* ]] || die "several SHA-256 pins for $1 in packages/manifests/sources.sha256"
  sha=$(sha256sum "$f") || die "cannot read source $1"
  [[ ${sha%% *} == "$pinned" ]] || die "SHA-256 MISMATCH for source $1 (delete it and run: make download)"
}

# unpack TARBALL — verify a source tarball against its pin, extract it into this
# step's private work dir ($NUKE_WORK/src.<pkg>, set by step) and cd into it.
# Steps running at the same time (e.g. the kernel cross build next to a chroot
# build) never share a tree.
unpack() {
  local tb=$NUKE_SOURCES/$1 sd=${NUKE_STEP_SRC:-$NUKE_WORK/src.manual}
  verify_source "$1"
  rm -rf "$sd"; mkdir -p "$sd"
  tar -xf "$tb" -C "$sd" --no-same-owner
  local d=("$sd"/*/)
  [[ ${#d[@]} -eq 1 ]] || die "unexpected layout in $1"
  cd "${d[0]}"
}
# src FILE — path of a verified source file. On a missing pin or a mismatch it
# prints nothing (and the error), so the command using "$(src FILE)" fails.
src() { verify_source "$1"; echo "$NUKE_SOURCES/$1"; }

# Per-package file manifests (chroot stages only): every file whose inode changed
# (ctime) during the step is recorded. This is the ownership data the native
# package manager database is seeded from later (see ARCHITECTURE.md §6).
_manifest_scan() {
  find / -xdev \( -path /work -o -path /nukeos -o -path /tools -o -path /proc -o -path /sys \
    -o -path /dev -o -path /run -o -path /tmp -o -path /var/tmp -o -path /root -o -path /var/cache/rosettad \) -prune -o \
    \( -type f -o -type l \) -cnewer "$1" -print 2>/dev/null | LC_ALL=C sort
}

# step NAME FUNCTION [EXPECTED_PATH...]
# Runs FUNCTION in a subshell with errexit, logs to build/logs/<stage>/<pkg>.log,
# validates the expected outputs exist, then writes the checkpoint.
# FUNCTION may carry arguments as one quoted word: step x.y "x_lib foo.tar.xz".
step() {
  local name=$1 fn=$2; shift 2
  if ckpt_done "$name"; then log "skip  $name (checkpoint valid)"; return 0; fi
  local stage=${name%%.*} pkg=${name#*.}
  local logf=$NUKE_LOGS/$stage/$pkg.log stamp
  mkdir -p "$NUKE_LOGS/$stage" "$NUKE_WORK"
  stamp=$NUKE_WORK/.stamp-$pkg; : > "$stamp"; sleep 1
  log "build $name  (log: ${logf#$NUKE_ROOT/})"
  local t0=$SECONDS rc
  NUKE_STEP_SRC=$NUKE_WORK/src.$pkg
  local -a cmd; read -r -a cmd <<< "$fn"
  local attempt
  for attempt in 1 2; do
    set +e
    ( set -e; cd "$NUKE_WORK"; "${cmd[@]}" ) > "$logf" 2>&1
    rc=$?
    set -e
    (( rc == 0 )) && break
    # NUKE-019: under Rosetta an x86_64 process (make, ninja, sh) very rarely
    # dies with SIGSEGV/SIGBUS/SIGILL. Retry such a crash once, keeping the first
    # log; a genuine, reproducible crash fails again and stops the build. GLib
    # tools report a crashed child as "Child process killed by signal N".
    if (( attempt == 1 )) && { (( rc == 132 || rc == 135 || rc == 139 )) ||
         tail -n 300 "$logf" | grep -qE 'FAILED: \[code=(132|135|139)\]|Error (132|135|139)\b|Segmentation fault|Bus error|Illegal instruction|killed by signal (4|7|11)\b'; }; then
      mv "$logf" "${logf%.log}.crash-attempt1.log"
      warn "$name: a process crashed (exit $rc; see ${logf#$NUKE_ROOT/} .crash-attempt1); retrying once (NUKE-019)"
      continue
    fi
    break
  done
  if (( rc != 0 )); then
    tail -n 40 "$logf" >&2
    die "$name failed (exit $rc). Full log: ${logf#$NUKE_ROOT/}"
  fi
  local p
  for p in "$@"; do
    [[ -e $ROOTFS$p || -L $ROOTFS$p ]] || die "$name: expected output $p is missing"
  done
  # Manifests only for stages that install packages (not ch7 temporary tools,
  # nor finalize/iso, which rewrite files that belong to other packages).
  if [[ -z $ROOTFS && $stage =~ ^(ch8|extras|kernel|blfs)$ ]]; then
    mkdir -p "$NUKE_MANIFESTS/files"
    _manifest_scan "$stamp" > "$NUKE_MANIFESTS/files/$pkg.files"
    # Optional per-stage hook (lib/blfs.sh: strip and drop .la files).
    if declare -F post_install >/dev/null; then
      post_install "$NUKE_MANIFESTS/files/$pkg.files" >> "$logf" 2>&1 || die "$name: post_install failed"
    fi
  fi
  rm -rf "$NUKE_STEP_SRC" "$stamp"
  ckpt_mark "$name" $((SECONDS - t0))
  log "done  $name in $((SECONDS - t0))s"
}
