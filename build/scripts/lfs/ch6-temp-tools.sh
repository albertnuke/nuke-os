#!/bin/bash
# Stage "toolchain" part 2 — LFS 13.1 chapter 6: cross-compiled temporary tools.
# Runs as the 'lfs' user on the build VM.
source "$(dirname "$0")/../lib/common.sh"
[[ $(id -un) == lfs ]] || die "run as the lfs user (use: make toolchain)"
set +h; umask 022
export LC_ALL=POSIX PATH=$LFS/tools/bin:/usr/bin CONFIG_SITE=$LFS/usr/share/config.site LFS LFS_TGT

b_m4() {
  unpack m4-1.4.21.tar.xz
  cat > $LFS/usr/share/config.site << EOF
ac_cv_func_posix_spawn_file_actions_addchdir=yes
ac_cv_func_posix_spawn_file_actions_addfchdir=yes
EOF
  ./configure --prefix=/usr --host=$LFS_TGT --build=$(build-aux/config.guess)
  make; make DESTDIR=$LFS install
}

b_ncurses() {
  unpack ncurses-6.6.tar.gz
  mkdir build
  pushd build
    ../configure --prefix=$LFS/tools AWK=gawk
    make -C include
    make -C progs tic
    install progs/tic $LFS/tools/bin
  popd
  ./configure --prefix=/usr --host=$LFS_TGT --build=$(./config.guess) \
    --mandir=/usr/share/man --with-manpage-format=normal --with-shared \
    --without-normal --with-cxx-shared --without-debug --without-ada \
    --disable-stripping AWK=gawk
  make
  make DESTDIR=$LFS install
  ln -sv libncursesw.so $LFS/usr/lib/libncurses.so
  sed -e 's/^#if.*XOPEN.*$/#if 1/' -i $LFS/usr/include/curses.h
}

b_bash() {
  unpack bash-5.3.tar.gz
  ./configure --prefix=/usr --build=$(sh support/config.guess) --host=$LFS_TGT \
    --without-bash-malloc --docdir=/usr/share/doc/bash-5.3
  make; make DESTDIR=$LFS install
  ln -sv bash $LFS/bin/sh
}

b_coreutils() {
  unpack coreutils-9.11.tar.xz
  ./configure --prefix=/usr --host=$LFS_TGT --build=$(build-aux/config.guess) \
    --enable-install-program=hostname
  make; make DESTDIR=$LFS install
  mv -v $LFS/usr/bin/chroot $LFS/usr/sbin
  mkdir -pv $LFS/usr/share/man/man8
  mv -v $LFS/usr/share/man/man1/chroot.1 $LFS/usr/share/man/man8/chroot.8
  sed -i 's/"1"/"8"/' $LFS/usr/share/man/man8/chroot.8
}

b_diffutils() {
  unpack diffutils-3.12.tar.xz
  ./configure --prefix=/usr --host=$LFS_TGT gl_cv_func_strcasecmp_works=yes \
    --build=$(./build-aux/config.guess)
  make; make DESTDIR=$LFS install
}

b_file() {
  unpack file-5.48.tar.gz
  mkdir build
  pushd build
    ../configure --disable-bzlib --disable-libseccomp --disable-xzlib --disable-zlib
    make
  popd
  ./configure --prefix=/usr --host=$LFS_TGT --build=$(./config.guess)
  make FILE_COMPILE=$(pwd)/build/src/file
  make DESTDIR=$LFS install
  rm -v $LFS/usr/lib/libmagic.la
}

b_findutils() {
  unpack findutils-4.11.0.tar.xz
  ./configure --prefix=/usr --localstatedir=/var/lib/locate --host=$LFS_TGT \
    --build=$(build-aux/config.guess)
  make; make DESTDIR=$LFS install
}

b_gawk() {
  unpack gawk-5.4.1.tar.xz
  sed -i 's/extras//' Makefile.in
  ./configure --prefix=/usr --host=$LFS_TGT --build=$(build-aux/config.guess)
  make; make DESTDIR=$LFS install
}

b_grep() {
  unpack grep-3.12.tar.xz
  ./configure --prefix=/usr --host=$LFS_TGT --build=$(./build-aux/config.guess)
  make; make DESTDIR=$LFS install
}

b_gzip() {
  unpack gzip-1.14.tar.xz
  ./configure --prefix=/usr --host=$LFS_TGT
  make; make DESTDIR=$LFS install
}

b_make() {
  unpack make-4.4.1.tar.gz
  ./configure --prefix=/usr --host=$LFS_TGT --build=$(build-aux/config.guess)
  make; make DESTDIR=$LFS install
}

b_patch() {
  unpack patch-2.8.tar.xz
  ./configure --prefix=/usr --host=$LFS_TGT --build=$(build-aux/config.guess)
  make; make DESTDIR=$LFS install
}

b_sed() {
  unpack sed-4.10.tar.xz
  ./configure --prefix=/usr --host=$LFS_TGT --build=$(./build-aux/config.guess)
  make; make DESTDIR=$LFS install
}

b_tar() {
  unpack tar-1.35.tar.xz
  ./configure --prefix=/usr --host=$LFS_TGT --build=$(build-aux/config.guess)
  make; make DESTDIR=$LFS install
}

b_xz() {
  unpack xz-5.8.3.tar.xz
  ./configure --prefix=/usr --host=$LFS_TGT --build=$(build-aux/config.guess) \
    --disable-static --docdir=/usr/share/doc/xz-5.8.3
  make; make DESTDIR=$LFS install
  rm -v $LFS/usr/lib/liblzma.la
}

b_binutils_pass2() {
  unpack binutils-2.47.tar.xz
  sed '6031s/$add_dir//' -i ltmain.sh
  mkdir -v build && cd build
  ../configure --prefix=/usr --build=$(../config.guess) --host=$LFS_TGT \
    --disable-nls --enable-shared --enable-gprofng=no --disable-werror \
    --enable-64-bit-bfd --enable-new-dtags --enable-default-hash-style=gnu
  make; make DESTDIR=$LFS install
  rm -v $LFS/usr/lib/lib{bfd,ctf,ctf-nobfd,opcodes,sframe}.{a,la}
}

b_gcc_pass2() {
  unpack gcc-16.2.0.tar.xz
  tar -xf "$(src mpfr-4.2.2.tar.xz)" && mv -v mpfr-4.2.2 mpfr
  tar -xf "$(src gmp-6.3.0.tar.xz)"  && mv -v gmp-6.3.0 gmp
  tar -xf "$(src mpc-1.4.1.tar.xz)"  && mv -v mpc-1.4.1 mpc
  sed -e '/m64=/s/lib64/lib/' -i.orig gcc/config/i386/t-linux64
  mkdir -v build && cd build
  ../configure --build=$(../config.guess) --host=$LFS_TGT --target=$LFS_TGT \
    --prefix=/usr --with-build-sysroot=$LFS --enable-default-pie --enable-default-ssp \
    --disable-fixincludes --disable-nls --disable-multilib --disable-libatomic \
    --disable-libgomp --disable-libquadmath --disable-libsanitizer --disable-libssp \
    --disable-libvtv --enable-languages=c,c++ \
    CXX_FOR_TARGET="$LFS_TGT-gcc -nostdinc++" \
    LDFLAGS_FOR_TARGET=-L$PWD/$LFS_TGT/libgcc \
    target_configargs=gcc_cv_target_thread_file=posix
  make; make DESTDIR=$LFS install
  ln -sv gcc $LFS/usr/bin/cc
}

step ch6.m4             b_m4             /usr/bin/m4
step ch6.ncurses        b_ncurses        /usr/lib/libncursesw.so
step ch6.bash           b_bash           /usr/bin/bash /bin/sh
step ch6.coreutils      b_coreutils      /usr/sbin/chroot /usr/bin/ls
step ch6.diffutils      b_diffutils      /usr/bin/diff
step ch6.file           b_file           /usr/bin/file
step ch6.findutils      b_findutils      /usr/bin/find
step ch6.gawk           b_gawk           /usr/bin/gawk
step ch6.grep           b_grep           /usr/bin/grep
step ch6.gzip           b_gzip           /usr/bin/gzip
step ch6.make           b_make           /usr/bin/make
step ch6.patch          b_patch          /usr/bin/patch
step ch6.sed            b_sed            /usr/bin/sed
step ch6.tar            b_tar            /usr/bin/tar
step ch6.xz             b_xz             /usr/bin/xz
step ch6.binutils-pass2 b_binutils_pass2 /usr/bin/ld
step ch6.gcc-pass2      b_gcc_pass2      /usr/bin/gcc /usr/bin/cc
log "chapter 6 temporary tools complete"
