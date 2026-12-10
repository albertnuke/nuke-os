#!/bin/bash
# make check — verify the build VM meets LFS 13.1 host requirements (§2.2) and the
# Nuke OS isolation assumptions. Prints a report; exits non-zero on any failure.
source "$(dirname "$0")/../lib/common.sh"
fail=0
ok()  { printf '  OK    %s\n' "$*"; }
bad() { printf '  FAIL  %s\n' "$*"; fail=1; }
ver() { # ver NAME MIN CMD...
  local name=$1 min=$2; shift 2
  local v; v=$("$@" 2>&1 | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1)
  if [[ -n $v ]] && printf '%s\n%s\n' "$min" "$v" | sort -V -C; then ok "$name $v (>= $min)"; else bad "$name ${v:-missing} (need >= $min)"; fi
}
echo "Build VM: $(uname -srm), $(nproc) CPUs, $(free -g | awk '/Mem:/{print $2}') GiB RAM"
ver Bash 3.2 bash --version
ver Binutils 2.13.1 ld --version
ver Bison 2.7 bison --version
ver Coreutils 8.1 sort --version
ver Diffutils 2.8.1 diff --version
ver Findutils 4.2.31 find --version
ver Gawk 4.0.1 gawk --version
ver GCC 5.4 gcc --version
ver G++ 5.4 g++ --version
ver Grep 2.5.1 grep --version
ver Gzip 1.3.12 gzip --version
ver M4 1.4.10 m4 --version
ver Make 4.0 make --version
ver Patch 2.5.4 patch --version
ver Perl 5.8.8 perl -V:version
ver Python 3.4 python3 --version
ver Sed 4.1.5 sed --version
ver Tar 1.22 tar --version
ver Texinfo 5.0 texi2any --version
ver Xz 5.0.0 xz --version
ver Kernel 5.4 uname -r
[[ $(readlink -f /bin/sh) == */bash ]] && ok "/bin/sh -> bash" || bad "/bin/sh is not bash"
[[ $(readlink -f "$(command -v awk)") == */gawk ]] && ok "awk -> gawk" || bad "awk is not gawk"
host_arch=$(uname -m)
if [[ $host_arch == aarch64 ]]; then
  grep -q enabled /proc/sys/fs/binfmt_misc/rosetta 2>/dev/null && ok "x86_64 emulation (Rosetta binfmt) active" || bad "x86_64 binfmt emulation missing"
elif [[ $host_arch == x86_64 ]]; then
  ok "native x86_64 host (no emulation needed)"
else
  bad "unsupported build host architecture $host_arch (need aarch64 with Rosetta, or x86_64)"
fi
avail=$(df -BG --output=avail / | tail -1 | tr -dc 0-9)
(( avail >= 60 )) && ok "free space on VM disk: ${avail}G" || bad "free space ${avail}G (need >= 60G)"
if mountpoint -q /nukeos; then ok "project shared at /nukeos"
elif [[ $host_arch == x86_64 && -f /nukeos/Makefile && -d /nukeos/build/scripts ]]; then ok "project checkout at /nukeos"
else bad "/nukeos not mounted"; fi
rootsrc=$(findmnt -no SOURCE / 2>/dev/null || true)
if [[ $host_arch == x86_64 ]]; then
  # Native host: any block-device-backed root (a bind-mounted build root shows
  # as /dev/X[/subdir]).
  [[ -b ${rootsrc%%\[*} ]] && ok "LFS root is on block device $rootsrc" || bad "root filesystem is not on a block device (${rootsrc:-unknown})"
else
  grep -q '^/dev/vd' <<< "$rootsrc" && ok "LFS root is on the VM's virtual disk ($rootsrc)" || bad "unexpected root device"
fi
(( fail == 0 )) && echo "host check: PASSED" || { echo "host check: FAILED"; exit 1; }
