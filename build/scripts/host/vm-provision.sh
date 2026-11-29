#!/bin/bash
# Install the build VM's host prerequisites (LFS 13.1 §2.2). Idempotent; root.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
cloud-init status --wait >/dev/null 2>&1 || true
pkgs=(build-essential bison gawk texinfo m4 patch perl python3 xz-utils wget curl rsync
      git file bc flex libelf-dev libssl-dev cpio zstd lz4 pigz time patchelf pkgconf libzstd-dev gnupg)
missing=()
for p in "${pkgs[@]}"; do dpkg -s "$p" >/dev/null 2>&1 || missing+=("$p"); done
if ((${#missing[@]})); then
  apt-get update -qq && apt-get install -y -qq "${missing[@]}" >/dev/null
fi
ln -sf bash /bin/sh
grep -q enabled /proc/sys/fs/binfmt_misc/rosetta 2>/dev/null \
  || { echo "Rosetta binfmt is not active in the VM (vmOpts.vz.rosetta)" >&2; exit 1; }
# Rosetta's AOT translation cache (rosettad) makes chroot builds much faster; it
# has been seen to crash (SEGV), so keep it restarting.
mkdir -p /etc/systemd/system/rosettad.service.d
cat > /etc/systemd/system/rosettad.service.d/nukeos-restart.conf <<'UNIT'
[Service]
Restart=always
RestartSec=2
UNIT
systemctl daemon-reload
systemctl is-active -q rosettad || systemctl restart rosettad
# 8 GiB of swap on the VM's own virtual disk: memory peaks in big C++ builds
# (LLVM, Qt) then slow down instead of being OOM-killed.
if ! swapon --show=NAME --noheadings | grep -qx /swapfile; then
  [[ -f /swapfile ]] || { fallocate -l 8G /swapfile && chmod 600 /swapfile && mkswap -q /swapfile; }
  swapon /swapfile
fi
grep -q '^/swapfile ' /etc/fstab || echo '/swapfile none swap sw 0 0' >> /etc/fstab
# Log every process killed by a fatal signal (which program crashed: NUKE-019).
echo 'debug.exception-trace = 1' > /etc/sysctl.d/90-nukeos-diagnostics.conf
sysctl -q -p /etc/sysctl.d/90-nukeos-diagnostics.conf
