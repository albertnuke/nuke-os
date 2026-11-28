#!/bin/bash
# make xcc — a native-speed compiler for the x86_64 chroot (build acceleration only).
#
# Inside the chroot every x86_64 program runs under Rosetta, where compiling is
# about 7x slower than native (NUKE-003). This builds GCC 16.2 + binutils 2.47 —
# the same tarballs and the same target-visible configure options as the chroot's
# own compiler (ch8-base-system.sh) — as an aarch64 -> x86_64-pc-linux-gnu cross
# compiler, installed at /tools/xcc on the build VM.
#
# Only the compiler programs come from this build. Everything that ends up inside
# a compiled program comes from the chroot itself: crt*.o, libgcc, libgcc_eh,
# GCC's own headers (lib/gcc/.../include) are symlinks to the chroot's
# /usr/lib/gcc/x86_64-pc-linux-gnu/16.2.0, and C++ uses the chroot's libstdc++
# headers and libraries. tests/xcc/compare.sh proves the output is identical.
#
# chroot.sh mounts /tools/xcc read-only into the chroot only for the desktop
# stages (never for ch7-8, whose cleanup removes /tools). /tools is excluded from
# the ISO and from package manifests. The programs carry their own aarch64 loader
# and libraries (/tools/xcc/host, copied from the build VM) so they run inside
# the x86_64 rootfs without touching it.
source "$(dirname "$0")/../lib/common.sh"
[[ $EUID -eq 0 ]] || die "run as root on the build VM"
[[ -n $ROOTFS ]] || die "run on the build VM, not inside the chroot"
XCC=/tools/xcc
TGT=x86_64-pc-linux-gnu
GCCV=16.2.0
SYSGCC=/usr/lib/gcc/$TGT/$GCCV          # path inside the chroot
[[ -f $LFS$SYSGCC/crtbeginS.o ]] || die "the chroot has no GCC $GCCV yet (run: make base)"
command -v patchelf >/dev/null || die "patchelf is missing on the build VM (run: make vm)"

b_binutils() {
  unpack binutils-2.47.tar.xz
  mkdir -v build && cd build
  ../configure --prefix=$XCC --target=$TGT --with-sysroot=/ --with-lib-path=/usr/lib \
    --enable-ld=default --enable-plugins --enable-64-bit-bfd --enable-new-dtags \
    --enable-default-hash-style=gnu --disable-shared --disable-werror --disable-nls \
    --disable-gprofng --with-zstd     # ch8's binutils has zstd (as --compress-debug-sections=zstd)
  make
  make install
  [[ -x $XCC/bin/$TGT-ld && -x $XCC/bin/$TGT-as ]]
}

b_gcc() {
  unpack gcc-$GCCV.tar.xz
  local p
  for p in gmp-6.3.0 mpfr-4.2.2 mpc-1.4.1; do
    tar -xf "$(src $p.tar.xz)"; mv -v $p ${p%%-*}
  done
  sed -e '/m64=/s/lib64/lib/' -i.orig gcc/config/i386/t-linux64     # as in ch8
  mkdir -v build && cd build
  # Target-visible options match ch8 (default PIE + SSP, no multilib, no
  # fixincludes); --with-build-sysroot points configure at the real rootfs.
  # (No --with-gxx-include-dir: with --with-sysroot=/ configure strips its leading
  # "/" and C++ headers are searched in a relative path. The default location is
  # linked to the chroot's libstdc++ headers below.)
  # --with-specs: record header paths exactly as the chroot's GCC does (debug info,
  # __FILE__ in system headers), so even -g builds are byte-identical; the later
  # map wins for C++ headers. (Not a lib/gcc "specs" file: GCC then skips its
  # built-in spec setup and stops linking libgcc_s.)
  local L=$XCC/lib/gcc/$TGT/$GCCV
  ../configure --prefix=$XCC --target=$TGT --with-sysroot=/ --with-build-sysroot=$LFS \
    --with-specs="-ffile-prefix-map=$L=$SYSGCC -ffile-prefix-map=$L/../../../../$TGT/include/c++=$SYSGCC/../../../../include/c++" \
    --enable-languages=c,c++ --enable-default-pie --enable-default-ssp --enable-host-pie \
    --enable-targets=all --disable-multilib --disable-fixincludes --disable-nls \
    --without-isl --disable-libsanitizer
  make all-gcc
  rm -rf $XCC/lib/gcc/$TGT/$GCCV          # links from a previous run (re-runs)
  make install-gcc
  # Runtime objects and GCC headers: use the chroot's own files.
  local libdir=$XCC/lib/gcc/$TGT/$GCCV e
  rm -rf "${libdir:?}"/*
  for e in "$LFS$SYSGCC"/*; do ln -sv "$SYSGCC/${e##*/}" "$libdir/${e##*/}"; done
  rm -rf $XCC/$TGT/include/c++; mkdir -p $XCC/$TGT/include/c++
  ln -sv /usr/include/c++/$GCCV $XCC/$TGT/include/c++/$GCCV
}

b_bundle() {
  # Give every aarch64 program its own loader + libraries under $XCC/host, so it
  # runs inside the x86_64 chroot. DT_RPATH (not RUNPATH) covers indirect deps.
  local host=$XCC/host f lib
  rm -rf "$host"; mkdir -p "$host"
  mapfile -t elfs < <(find $XCC -path $host -prune -o -type f -perm -u+x -print |
                      xargs file | awk -F: '/ELF 64-bit.*ARM aarch64/ {print $1}')
  strip --strip-unneeded "${elfs[@]}"     # the compiler's own debug info: ~1.4 GB
  for f in "${elfs[@]}"; do
    ldd "$f" | awk '/=> \// {print $3} /^\s*\/lib.*ld-linux/ {print $1}'
  done | sort -u | while read -r lib; do cp -Lv "$lib" "$host/"; done
  cp -Lv /lib/ld-linux-aarch64.so.1 "$host/"
  for f in "${elfs[@]}"; do
    if file "$f" | grep -q 'interpreter'; then
      patchelf --set-interpreter $host/ld-linux-aarch64.so.1 --force-rpath --set-rpath $host "$f"
    else
      patchelf --force-rpath --set-rpath $host "$f"
    fi
  done
  for lib in "$host"/*.so*; do
    [[ ${lib##*/} == ld-linux-* ]] || patchelf --force-rpath --set-rpath '$ORIGIN' "$lib"
  done
  # Unprefixed names, put first in PATH by the desktop stage (NUKE_XCC=1).
  mkdir -p $XCC/wrap
  local t
  for t in gcc g++ c++ cpp gcc-ar gcc-nm gcc-ranlib; do
    ln -sfv ../bin/$TGT-$t $XCC/wrap/$t; ln -sfv ../bin/$TGT-$t $XCC/wrap/$TGT-$t
  done
  ln -sfv gcc $XCC/wrap/cc
  for t in as ld ld.bfd ar nm ranlib strip objcopy objdump readelf size strings addr2line \
           c++filt elfedit; do
    ln -sfv ../bin/$TGT-$t $XCC/wrap/$t
  done
  # Record exactly what this compiler is, for the build report.
  { echo "xcc: $TGT GCC $GCCV + binutils 2.47 (aarch64 host), built $(date -u +%FT%TZ)"
    echo "runtime files and C++ library: the chroot's own ($SYSGCC, /usr/include/c++/$GCCV)"
    echo "host libraries bundled from the build VM:"; ls -1 "$host" | sed 's/^/  /'
  } > $XCC/XCC-INFO
}

step xcc.binutils b_binutils
step xcc.gcc b_gcc
step xcc.bundle b_bundle
log "native-speed compiler ready at $XCC (validate with: make xcc-check)"
