#!/bin/bash
# make desktop — milestone 0.2 desktop stage: BLFS 13.1 packages, built in the
# chroot in numbered batches (build/scripts/blfs/NN-*.sh), each package one
# checkpointed step with its own log and file manifest.
#   desktop.sh          every batch, in order
#   desktop.sh 10 20    only these batches
# Compiles with the native-speed compiler (make xcc) unless NUKE_XCC=0.
source "$(dirname "$0")/../lib/common.sh"
[[ $EUID -eq 0 ]] || die "run as root on the build VM"
ckpt_done ch8.e2fsprogs || die "base system incomplete (run: make base)"
export NUKE_XCC=${NUKE_XCC:-1}
if [[ $NUKE_XCC == 1 ]]; then bash "$NUKE_SCRIPTS/host/xcc.sh"; fi
batches=("$NUKE_SCRIPTS"/blfs/[0-9][0-9]-*.sh)
for b in "${batches[@]}"; do
  n=${b##*/}; n=${n%%-*}
  if (( $# )) && [[ " $* " != *" $n "* ]]; then continue; fi
  "$NUKE_SCRIPTS/host/chroot.sh" "$b"
done
log "desktop stage complete"
