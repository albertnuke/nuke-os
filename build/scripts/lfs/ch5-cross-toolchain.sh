#!/bin/bash
# Stage "toolchain" part 1 — LFS 13.1 chapter 5: the x86_64 cross toolchain.
# Runs as the unprivileged 'lfs' user on the build VM. The build machine is
# aarch64; everything here targets x86_64-lfs-linux-gnu (a true cross build).
source "$(dirname "$0")/../lib/common.sh"
[[ $(id -un) == lfs || ${NUKE_ALLOW_ROOT_TOOLCHAIN:-0} == 1 ]] || die "run as the lfs user (use: make toolchain)"
set +h; umask 022
export LC_ALL=POSIX PATH=$LFS/tools/bin:/usr/bin CONFIG_SITE=$LFS/usr/share/config.site LFS LFS_TGT

b_binutils_pass1() {
  unpack binutils-2.47.tar.xz
  mkdir -v build && cd build
  ../configure --prefix=$LFS/tools --with-sysroot=$LFS --target=$LFS_TGT \
    --disable-nls --enable-gprofng=no --disable-werror --enable-new-dtags \
    --enable-default-hash-style=gnu
  make
  make install
}

gcc_deps() {
  tar -xf "$(src mpfr-4.2.2.tar.xz)" && mv -v mpfr-4.2.2 mpfr
  tar -xf "$(src gmp-6.3.0.tar.xz)"  && mv -v gmp-6.3.0 gmp
  tar -xf "$(src mpc-1.4.1.tar.xz)"  && mv -v mpc-1.4.1 mpc
  sed -e '/m64=/s/lib64/lib/' -i.orig gcc/config/i386/t-linux64   # x86_64 target
}

b_gcc_pass1() {
  unpack gcc-16.2.0.tar.xz
  gcc_deps
  mkdir -v build && cd build
  ../configure --target=$LFS_TGT --prefix=$LFS/tools --with-glibc-version=2.44 \
    --with-sysroot=$LFS --with-newlib --without-headers --enable-default-pie \
    --enable-default-ssp --disable-fixincludes --disable-nls --disable-shared \
    --disable-multilib --disable-threads --disable-libatomic --disable-libgomp \
    --disable-libquadmath --disable-libssp --disable-libvtv --disable-libstdcxx \
    --enable-languages=c,c++
  make
  make install
  cd ..
  cat gcc/{limitx,glimits,limity}.h > "$($LFS_TGT-gcc -print-file-name=include)/limits.h"
}

b_linux_headers() {
  unpack linux-6.18.65.tar.xz
  make ARCH=x86_64 mrproper            # ARCH is explicit: the build host is aarch64
  make ARCH=x86_64 headers
  find usr/include -type f ! -name '*.h' -delete
  cp -rv usr/include $LFS/usr
}

b_glibc() {
  unpack glibc-2.44.tar.xz
  ln -sfv ../lib/ld-linux-x86-64.so.2 $LFS/lib64
  ln -sfv ../lib/ld-linux-x86-64.so.2 $LFS/lib64/ld-lsb-x86-64.so.3
  patch -Np1 -i "$(src glibc-fhs-1.patch)"
  patch -Np1 -i "$(src glibc-2.44-upstream_fixes-1.patch)"
  mkdir -v build && cd build
  echo "rootsbindir=/usr/sbin" > configparms
  ../configure --prefix=/usr --host=$LFS_TGT --build=$(../scripts/config.guess) \
    --disable-nscd libc_cv_slibdir=/usr/lib --enable-kernel=5.4
  # 5.4 instead of the book's 5.10: below 5.8 glibc keeps its faccessat2 -> faccessat
  # fallback. Rosetta (our x86_64 chroot emulator) lacks faccessat2, and without
  # the fallback 'test -x' fails for every file (see KNOWN_ISSUES.md, NUKE-001).
  make
  make DESTDIR=$LFS install
  sed '/RTLDLIST=/s@/usr@@g' -i $LFS/usr/bin/ldd
  # Sanity check (LFS §5.5): the cross compiler must link against the new glibc.
  echo 'int main(){}' | $LFS_TGT-gcc -x c - -v -Wl,--verbose &> dummy.log
  $LFS_TGT-readelf -l a.out | tee interp.txt | grep ': /lib'
  grep -q 'Requesting program interpreter: /lib64/ld-linux-x86-64.so.2' interp.txt
  grep -E -o "$LFS/lib.*/S?crt[1in].*succeeded" dummy.log
  grep "/lib.*/libc.so.6 " dummy.log
  rm -v a.out dummy.log interp.txt
}

b_libstdcxx() {
  unpack gcc-16.2.0.tar.xz
  mkdir -v build && cd build
  ../libstdc++-v3/configure --host=$LFS_TGT --build=$(../config.guess) \
    CXX=$LFS_TGT-gcc --prefix=/usr --disable-multilib --disable-nls \
    --disable-libstdcxx-pch --with-gxx-include-dir=/tools/$LFS_TGT/include/c++/16.2.0
  make
  make DESTDIR=$LFS install
  rm -v $LFS/usr/lib/lib{stdc++{,exp,fs},supc++}.la
}

step ch5.binutils-pass1 b_binutils_pass1 /tools/bin/$LFS_TGT-ld
step ch5.gcc-pass1      b_gcc_pass1      /tools/bin/$LFS_TGT-gcc
step ch5.linux-headers  b_linux_headers  /usr/include/linux/version.h
step ch5.glibc          b_glibc          /usr/lib/libc.so.6 /lib64/ld-linux-x86-64.so.2
step ch5.libstdcxx      b_libstdcxx      /usr/lib/libstdc++.so
log "chapter 5 cross toolchain complete"
