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
arch=$(uname -m)
if [[ $arch == aarch64 ]]; then
  # Lima VM on Apple Silicon: x86_64 programs run through Rosetta.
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
elif [[ $arch == x86_64 ]]; then
  # Native x86_64 build root (NUKE_HOST=native): no emulation, no swap file,
  # and no systemctl (the build root may have no systemd running).
  echo "native x86_64 host: no Rosetta or swap file setup needed"
else
  echo "unsupported build host architecture: $arch" >&2; exit 1
fi
# Log every process killed by a fatal signal (which program crashed: NUKE-019).
echo 'debug.exception-trace = 1' > /etc/sysctl.d/90-nukeos-diagnostics.conf
if [[ $arch == aarch64 ]]; then
  sysctl -q -p /etc/sysctl.d/90-nukeos-diagnostics.conf
else
  # A build root may not be allowed to change the host kernel's settings.
  sysctl -q -p /etc/sysctl.d/90-nukeos-diagnostics.conf 2>/dev/null ||
    echo "note: could not set debug.exception-trace (diagnostics only)" >&2
fi
