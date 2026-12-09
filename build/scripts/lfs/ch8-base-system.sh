#!/bin/bash
# Stage "base" part 2 — LFS 13.1 (systemd) chapter 8, inside the chroot.
# Deviations from the book (all deliberate, see ARCHITECTURE.md §4):
#   * Linux-PAM is built after Meson, shadow is rebuilt against it and systemd is
#     built with PAM (BLFS 13.1 instructions), so no later rebuild is needed.
#   * GMP uses --enable-fat and libffi --with-gcc-arch=x86-64: the image must run
#     on any x86-64 CPU, not just the (emulated) build CPU.
#   * Documentation-only tarballs (tcl html, python docs, sqlite docs, systemd man)
#     are not used; interactive steps (passwd, tzselect, vim :options) are skipped.
#   * Test suites follow NUKE_TESTS (critical = binutils, gmp, gcc sanity checks;
#     all = every suite the book lists, including glibc and gcc).
source "$(dirname "$0")/../lib/common.sh"
[[ -f /.nukeos-chroot ]] || die "must run inside the chroot (use: make base)"
[[ $(uname -m) == x86_64 ]] || die "x86_64 emulation is not active in the chroot"

# t LEVEL CMD... — run a test suite if the policy wants it; failures are recorded,
# not fatal (the book documents expected failures). Use 'strict' for must-pass.
t() {
  local lvl=$1; shift
  if tests_wanted "$lvl"; then
    echo "=== NUKE TEST: $*"
    if "$@"; then echo "=== NUKE TEST RESULT: PASS"; else echo "=== NUKE TEST RESULT: FAILURES (see above)"; fi
  fi
  return 0
}
as_tester() { chown -R tester .; su tester -c "PATH=$PATH $*"; }

b_man_pages() {
  unpack man-pages-6.18.tar.xz
  rm -v man3/crypt*
  make -R GIT=false prefix=/usr install
}

b_iana_etc() { unpack iana-etc-20260805.tar.gz; cp -v services protocols /etc; }

b_glibc() {
  unpack glibc-2.44.tar.xz
  patch -Np1 -i "$(src glibc-fhs-1.patch)"
  patch -Np1 -i "$(src glibc-2.44-upstream_fixes-1.patch)"
  # Security fixes from upstream's release/2.44/master branch, in branch order
  # (packages/patches/glibc-2.44/README.md).
  apply_patch_dir "$NUKE_ROOT/packages/patches/glibc-2.44" 10
  mkdir -v build && cd build
  echo "rootsbindir=/usr/sbin" > configparms
  ../configure --prefix=/usr --disable-werror --disable-nscd libc_cv_slibdir=/usr/lib \
    --enable-stack-protector=strong --enable-kernel=5.4   # 5.4: keep faccessat2 fallback (NUKE-001)
  make
  # Under Rosetta the glibc suite mainly reports emulator gaps (clone3, pidfd_*,
  # rseq... are missing, NUKE-002) and takes hours, so it runs only with
  # NUKE_TESTS=all. The full suite must run on native x86_64 before 1.0.
  TIMEOUTFACTOR=8 t all make check
  grep "Timed out" $(find -name \*.out) </dev/null || true
  touch /etc/ld.so.conf
  sed '/test-installation/s@$(PERL)@echo not running@' -i ../Makefile
  make DESTDIR=$PWD/dest install
  install -vm755 dest/usr/lib/*.so.* /usr/lib
  DIR=$(dirname $(gcc -print-libgcc-file-name))
  [ -e $DIR/include/limits.h ]    || mv $DIR/include{-fixed,}/limits.h
  [ -e $DIR/include/syslimits.h ] || mv $DIR/include{-fixed,}/syslimits.h
  rm -rfv $DIR/include-fixed/*
  make install
  sed '/RTLDLIST=/s@/usr@@g' -i /usr/bin/ldd
  # Locales: every locale glibc lists as SUPPORTED (needed by the installer's
  # language selection), plus C.UTF-8.
  localedef -i C -f UTF-8 C.UTF-8
  make localedata/install-locales
  cat > /etc/nsswitch.conf << "EOF"
# Begin /etc/nsswitch.conf

passwd: files systemd
group: files systemd
shadow: files systemd

hosts: mymachines resolve [!UNAVAIL=return] files myhostname dns
networks: files

protocols: files
services: files
ethers: files
rpc: files

# End /etc/nsswitch.conf
EOF
  tar -xf "$(src tzdata2026c.tar.gz)"
  ZONEINFO=/usr/share/zoneinfo
  mkdir -pv $ZONEINFO/{posix,right}
  for tz in etcetera southamerica northamerica europe africa antarctica \
            asia australasia backward; do
    zic -L /dev/null   -d $ZONEINFO       ${tz}
    zic -L /dev/null   -d $ZONEINFO/posix ${tz}
    zic -L leapseconds -d $ZONEINFO/right ${tz}
  done
  cp -v zone.tab zone1970.tab iso3166.tab $ZONEINFO
  zic -d $ZONEINFO -p America/New_York
  ln -sfv /usr/share/zoneinfo/UTC /etc/localtime
  cat > /etc/ld.so.conf << "EOF"
# Begin /etc/ld.so.conf
/usr/local/lib
/opt/lib

# Add an include directory
include /etc/ld.so.conf.d/*.conf

EOF
  mkdir -pv /etc/ld.so.conf.d
}

b_zlib() {
  unpack zlib-1.3.2.tar.gz
  ./configure --prefix=/usr
  make; t all make check; make install
  rm -fv /usr/lib/libz.a
}

b_bzip2() {
  unpack bzip2-1.0.8.tar.gz
  patch -Np1 -i "$(src bzip2-1.0.8-install_docs-1.patch)"
  sed -i 's@\(ln -s -f \)$(PREFIX)/bin/@\1@' Makefile
  sed -i "s@(PREFIX)/man@(PREFIX)/share/man@g" Makefile
  make -f Makefile-libbz2_so
  make clean
  make
  make PREFIX=/usr install
  cp -av libbz2.so.* /usr/lib
  ln -sfv libbz2.so.1.0.8 /usr/lib/libbz2.so
  ln -sfv libbz2.so.1.0.8 /usr/lib/libbz2.so.1
  cp -v bzip2-shared /usr/bin/bzip2
  for i in /usr/bin/{bzcat,bunzip2}; do ln -sfv bzip2 $i; done
  rm -fv /usr/lib/libbz2.a
}

b_xz() {
  unpack xz-5.8.3.tar.xz
  ./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/xz-5.8.3
  make; t all make check; make install
}

b_lz4() {
  unpack lz4-1.10.0.tar.gz
  make BUILD_STATIC=no PREFIX=/usr
  t all make -j1 check
  make BUILD_STATIC=no PREFIX=/usr install
}

b_zstd() {
  unpack zstd-1.5.7.tar.gz
  make prefix=/usr; t all make check; make prefix=/usr install
  rm -v /usr/lib/libzstd.a
}

b_file() {
  unpack file-5.48.tar.gz
  ./configure --prefix=/usr
  make; t all make check; make install
}

b_readline() {
  unpack readline-8.3.tar.gz
  sed -i '/MV.*old/d' Makefile.in
  sed -i '/{OLDSUFF}/c:' support/shlib-install
  sed -i 's/-Wl,-rpath,[^ ]*//' support/shobj-conf
  sed -e '270a\
     else\
       chars_avail = 1;'      \
      -e '288i\   result = -1;' \
      -i.orig input.c
  ./configure --prefix=/usr --disable-static --with-curses --docdir=/usr/share/doc/readline-8.3
  make SHLIB_LIBS="-lncursesw"
  make install
  install -v -m644 doc/*.{ps,pdf,html,dvi} /usr/share/doc/readline-8.3
}

b_pcre2() {
  unpack pcre2-10.48.tar.bz2
  ./configure --prefix=/usr --docdir=/usr/share/doc/pcre2-10.48 --enable-unicode \
    --enable-jit --enable-pcre2-16 --enable-pcre2-32 --enable-pcre2grep-libz \
    --enable-pcre2grep-libbz2 --enable-pcre2test-libreadline --disable-static
  make; t all make check; make install
}

b_m4() {
  unpack m4-1.4.21.tar.xz
  ./configure --prefix=/usr
  make; t all make check; make install
}

b_bc() {
  unpack bc-7.0.3.tar.xz
  CC='gcc -std=c99' ./configure --prefix=/usr -G -O3 -r
  make; t all make test; make install
}

b_flex() {
  unpack flex-2.6.4.tar.gz
  ./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/flex-2.6.4
  make; t all make check; make install
  ln -sv flex   /usr/bin/lex
  ln -sv flex.1 /usr/share/man/man1/lex.1
}

b_tcl() {
  unpack tcl8.6.18-src.tar.gz
  SRCDIR=$(pwd)
  cd unix
  ./configure --prefix=/usr --mandir=/usr/share/man --disable-rpath
  make
  sed -e "s|$SRCDIR/unix|/usr/lib|" -e "s|$SRCDIR|/usr/include|" -i tclConfig.sh
  sed -e "s|$SRCDIR/unix/pkgs/tdbc1.1.13|/usr/lib/tdbc1.1.13|" \
      -e "s|$SRCDIR/pkgs/tdbc1.1.13/generic|/usr/include|"     \
      -e "s|$SRCDIR/pkgs/tdbc1.1.13/library|/usr/lib/tcl8.6|"  \
      -e "s|$SRCDIR/pkgs/tdbc1.1.13|/usr/include|"             \
      -i pkgs/tdbc1.1.13/tdbcConfig.sh
  sed -e "s|$SRCDIR/unix/pkgs/itcl4.3.7|/usr/lib/itcl4.3.7|" \
      -e "s|$SRCDIR/pkgs/itcl4.3.7/generic|/usr/include|"    \
      -e "s|$SRCDIR/pkgs/itcl4.3.7|/usr/include|"            \
      -i pkgs/itcl4.3.7/itclConfig.sh
  unset SRCDIR
  LC_ALL=C.UTF-8 t all make test
  make install
  chmod 644 /usr/lib/libtclstub8.6.a
  chmod -v u+w /usr/lib/libtcl8.6.so
  make install-private-headers
  ln -sfv tclsh8.6 /usr/bin/tclsh
  mv -v /usr/share/man/man3/{Thread,Tcl_Thread}.3
}

b_expect() {
  unpack expect5.45.4.tar.gz
  python3 -c 'from pty import spawn; spawn(["echo", "ok"])'   # PTYs must work
  patch -Np1 -i "$(src expect-5.45.4-gcc15-1.patch)"
  ./configure --prefix=/usr --with-tcl=/usr/lib --enable-shared --disable-rpath \
    --mandir=/usr/share/man --with-tclinclude=/usr/include
  make; t all make test; make install
  ln -svf expect5.45.4/libexpect5.45.4.so /usr/lib
}

b_dejagnu() {
  unpack dejagnu-1.6.3.tar.gz
  mkdir -v build && cd build
  ../configure --prefix=/usr
  makeinfo --html --no-split -o doc/dejagnu.html ../doc/dejagnu.texi
  makeinfo --plaintext       -o doc/dejagnu.txt  ../doc/dejagnu.texi
  t all make check
  make install
  install -v -dm755  /usr/share/doc/dejagnu-1.6.3
  install -v -m644   doc/dejagnu.{html,txt} /usr/share/doc/dejagnu-1.6.3
}

b_ninja() {
  unpack ninja-1.13.2.tar.gz
  sed -i '/int Guess/a \
  int   j = 0;\
  char* jobs = getenv( "NINJAJOBS" );\
  if ( jobs != NULL ) j = atoi( jobs );\
  if ( j > 0 ) return j;\
' src/ninja.cc
  python3 configure.py --bootstrap --verbose
  install -vm755 ninja /usr/bin/
  install -vDm644 misc/bash-completion /usr/share/bash-completion/completions/ninja
  install -vDm644 misc/zsh-completion  /usr/share/zsh/site-functions/_ninja
}

b_pkgconf() {
  unpack pkgconf-3.0.5.tar.xz
  tar -xf "$(src meson-1.12.0.tar.gz)"
  mkdir build && cd build
  python3 ../meson-1.12.0/meson.py setup --prefix=/usr --buildtype=release ..
  ninja; t all ninja test; ninja install
  mv /usr/share/doc/pkgconf{,-3.0.5}
  ln -sv pkgconf   /usr/bin/pkg-config
  ln -sv pkgconf.1 /usr/share/man/man1/pkg-config.1
}

b_binutils() {
  unpack binutils-2.47.tar.xz
  mkdir -v build && cd build
  ../configure --prefix=/usr --sysconfdir=/etc --enable-ld=default --enable-plugins \
    --enable-shared --disable-werror --enable-64-bit-bfd --enable-new-dtags \
    --with-system-zlib --with-lib-path=/usr/lib --enable-default-hash-style=gnu
  make tooldir=/usr
  t critical make -k check
  grep '^FAIL:' $(find -name '*.log') </dev/null || true
  make tooldir=/usr install
  rm -rfv /usr/lib/lib{bfd,ctf,ctf-nobfd,gprofng,opcodes,sframe}.a /usr/share/doc/gprofng/
}

b_gmp() {
  unpack gmp-6.3.0.tar.xz
  sed -i '/long long t1;/,+1s/()/(...)/' configure
  ./configure --prefix=/usr --enable-cxx --enable-fat --disable-static \
    --docdir=/usr/share/doc/gmp-6.3.0
  make
  make html
  if tests_wanted critical; then          # must pass (LFS §8.21): strict
    make check 2>&1 | tee gmp-check.log
    echo "GMP PASS count: $(awk '/# PASS:/{s+=$3} END{print s}' gmp-check.log)"
  fi
  make install
  make install-html
}

b_mpfr() {
  unpack mpfr-4.2.2.tar.xz
  ./configure --prefix=/usr --disable-static --enable-thread-safe --docdir=/usr/share/doc/mpfr-4.2.2
  make; make html; t all make check; make install; make install-html
}

b_mpc() {
  unpack mpc-1.4.1.tar.xz
  ./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/mpc-1.4.1
  make; make html; t all make check; make install; make install-html
}

b_attr() {
  unpack attr-2.6.0.tar.gz
  ./configure --prefix=/usr --disable-static --sysconfdir=/etc --docdir=/usr/share/doc/attr-2.6.0
  make; t all make check; make install
}

b_acl() {
  unpack acl-2.4.0.tar.xz
  ./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/acl-2.4.0
  make; t all make check; make install
}

b_libcap() {
  unpack libcap-2.78.tar.xz
  sed -i '/install -m.*STA/d' libcap/Makefile
  make prefix=/usr lib=lib; t all make test; make prefix=/usr lib=lib install
}

b_libxcrypt() {
  unpack libxcrypt-4.5.2.tar.xz
  sed -i '/strchr/s/const//' lib/crypt-{sm3,gost}-yescrypt.c
  ./configure --prefix=/usr --enable-hashes=strong,glibc --enable-obsolete-api=no \
    --disable-static --disable-failure-tokens
  make; t all make check; make install
  make distclean
  ./configure --prefix=/usr --enable-hashes=strong,glibc --enable-obsolete-api=glibc \
    --disable-static --disable-failure-tokens
  make
  cp -av --remove-destination .libs/libcrypt.so.1* /usr/lib
}

b_shadow() {
  unpack shadow-4.20.2.tar.xz
  find man -name Makefile.in -exec sed -i 's/getspnam\.3 / /' {} \;
  find man -name Makefile.in -exec sed -i 's/passwd\.5 / /'   {} \;
  sed -e 's:#ENCRYPT_METHOD SHA512:ENCRYPT_METHOD YESCRYPT:' \
      -e 's:/var/spool/mail:/var/mail:' \
      -e '/PATH=/{s@/sbin:@@;s@/bin:@@}' -i etc/login.defs
  touch /usr/bin/passwd
  ./configure --sysconfdir=/etc --disable-static --with-{b,yes}crypt --without-libbsd \
    --disable-logind --with-group-name-max-length=32
  make
  make exec_prefix=/usr install
  make -C man install-man
  pwconv
  grpconv
  mkdir -p /etc/default
  useradd -D --gid 999
  sed -i '/MAIL/s/yes/no/' /etc/default/useradd
  touch /etc/sub{u,g}id
  usermod -p '!' root          # root stays locked; admin access is via sudo (wheel)
}

b_gawk() {
  unpack gawk-5.4.1.tar.xz
  sed -i 's/extras//' Makefile.in
  ./configure --prefix=/usr
  make
  tests_wanted all && as_tester make check || true
  rm -f /usr/bin/gawk-5.4.1
  make install
  ln -sv gawk.1 /usr/share/man/man1/awk.1
  install -vDm644 doc/{awkforai.txt,*.{eps,pdf,jpg}} -t /usr/share/doc/gawk-5.4.1
}

b_gcc() {
  unpack gcc-16.2.0.tar.xz
  sed -e '/m64=/s/lib64/lib/' -i.orig gcc/config/i386/t-linux64
  mkdir -v build && cd build
  ../configure --prefix=/usr LD=ld --enable-languages=c,c++ --enable-default-pie \
    --enable-default-ssp --enable-host-pie --enable-targets=all --disable-multilib \
    --disable-bootstrap --disable-fixincludes --with-system-zlib
  make
  if tests_wanted all; then
    ulimit -s -H unlimited
    as_tester make -k check || true
    ../contrib/test_summary -t || true
  fi
  make install
  chown -v -R root:root $(gcc -print-file-name=include){,-fixed}
  ln -svr /usr/bin/cpp /usr/lib
  ln -sv gcc.1 /usr/share/man/man1/cc.1
  ln -sfvr $(gcc -print-prog-name=liblto_plugin.so) /usr/lib/bfd-plugins/
  # Toolchain sanity checks (LFS §8.29) — these are mandatory.
  echo 'int main(){}' | cc -x c - -v -Wl,--verbose &> dummy.log
  readelf -l a.out | grep ': /lib'
  readelf -l a.out | grep -q 'Requesting program interpreter: /lib64/ld-linux-x86-64.so.2'
  grep -E -o '/usr/lib.*/S?crt[1in].*succeeded' dummy.log
  grep "/lib.*/libc.so.6 " dummy.log
  grep found dummy.log
  rm -v a.out dummy.log
  mkdir -pv /usr/share/gdb/auto-load/usr/lib
  mv -v /usr/lib/*gdb.py /usr/share/gdb/auto-load/usr/lib
}

b_ncurses() {
  unpack ncurses-6.6.tar.gz
  ./configure --prefix=/usr --mandir=/usr/share/man --with-shared --without-debug \
    --without-normal --with-cxx-shared --enable-pc-files \
    --with-pkg-config-libdir=/usr/lib/pkgconfig
  make
  make DESTDIR=$PWD/dest install
  sed -e 's/^#if.*XOPEN.*$/#if 1/' -i dest/usr/include/curses.h
  cp --remove-destination -av dest/* /
  for lib in ncurses form panel menu ; do
    ln -sfv lib${lib}w.so /usr/lib/lib${lib}.so
    ln -sfv ${lib}w.pc    /usr/lib/pkgconfig/${lib}.pc
  done
  ln -sfv libncursesw.so /usr/lib/libcurses.so
  cp -v -R doc -T /usr/share/doc/ncurses-6.6
  make distclean
  ./configure --prefix=/usr --with-shared --without-normal --without-debug \
    --without-cxx-binding --with-abi-version=5
  make sources libs
  cp -av lib/lib*.so.5* /usr/lib
}

b_sed() {
  unpack sed-4.10.tar.xz
  ./configure --prefix=/usr
  make; make html
  tests_wanted all && as_tester make check || true
  make install
  install -vDm644 doc/sed.html -t /usr/share/doc/sed-4.10
}

b_psmisc() { unpack psmisc-23.7.tar.xz; ./configure --prefix=/usr; make; t all make check; make install; }

b_gettext() {
  unpack gettext-1.0.tar.xz
  ./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/gettext-1.0
  make; t all make check; make install
  chmod -v 0755 /usr/lib/preloadable_libintl.so
}

b_bison() {
  unpack bison-3.8.2.tar.xz
  ./configure --prefix=/usr --docdir=/usr/share/doc/bison-3.8.2
  make; t all make check; make install
}

b_grep() {
  unpack grep-3.12.tar.xz
  sed -i "s/echo/#echo/" src/egrep.sh
  ./configure --prefix=/usr
  make; t all make check; make install
}

b_bash() {
  unpack bash-5.3.tar.gz
  ./configure --prefix=/usr --without-bash-malloc --with-installed-readline \
    --docdir=/usr/share/doc/bash-5.3
  make
  if tests_wanted all; then
    chown -R tester .
    LC_ALL=C.UTF-8 su -s /usr/bin/expect tester << "EOF" || true
set timeout -1
spawn make tests
expect eof
lassign [wait] _ _ _ value
exit $value
EOF
  fi
  make install
}

b_libtool() {
  unpack libtool-2.6.2.tar.xz
  ./configure --prefix=/usr
  make; t all make check; make install
  rm -fv /usr/lib/libltdl.a
}

b_gdbm() {
  unpack gdbm-1.26.tar.gz
  ./configure --prefix=/usr --disable-static --enable-libgdbm-compat
  make; t all make check; make install
}

b_gperf() {
  unpack gperf-3.3.tar.gz
  ./configure --prefix=/usr --docdir=/usr/share/doc/gperf-3.3
  make; t all make check; make install
}

b_expat() {
  unpack expat-2.11.0.tar.xz
  ./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/expat-2.11.0
  make; t all make check; make install
  install -v -m644 doc/*.{html,css} /usr/share/doc/expat-2.11.0
}

b_inetutils() {
  unpack inetutils-2.8.tar.gz
  sed -i 's/def HAVE_TERMCAP_TGETENT/ 1/' telnet/telnet.c
  ./configure --prefix=/usr --bindir=/usr/bin --localstatedir=/var --disable-logger \
    --disable-whois --disable-rcp --disable-rexec --disable-rlogin --disable-rsh \
    --disable-servers
  make; t all make check; make install
  mv -v /usr/{,s}bin/ifconfig
}

b_less() {
  unpack less-704.tar.gz
  ./configure --prefix=/usr --sysconfdir=/etc
  make; t all make check; make install
}

b_perl() {
  unpack perl-5.44.0.tar.xz
  export BUILD_ZLIB=False BUILD_BZIP2=0
  sh Configure -des -D prefix=/usr -D vendorprefix=/usr \
    -D privlib=/usr/lib/perl5/5.44/core_perl -D archlib=/usr/lib/perl5/5.44/core_perl \
    -D sitelib=/usr/lib/perl5/5.44/site_perl -D sitearch=/usr/lib/perl5/5.44/site_perl \
    -D vendorlib=/usr/lib/perl5/5.44/vendor_perl -D vendorarch=/usr/lib/perl5/5.44/vendor_perl \
    -D man1dir=/usr/share/man/man1 -D man3dir=/usr/share/man/man3 \
    -D pager="/usr/bin/less -isR" -D useshrplib -D usethreads
  make
  TEST_JOBS=$(nproc) t all make test_harness
  # Chapter 7's temporary Perl (the same version) installed the same library
  # files, and Perl's installer skips identical files: the package manifest
  # then missed about 1,600 of them (milestone 0.4 packaging). Remove the
  # temporary library first so every file is written and recorded.
  rm -rf /usr/lib/perl5/5.44/core_perl
  make install
}

b_autoconf() {
  unpack autoconf-2.73.tar.xz
  ./configure --prefix=/usr; make; t all make check; make install
}

b_automake() {
  unpack automake-1.18.1.tar.xz
  ./configure --prefix=/usr --docdir=/usr/share/doc/automake-1.18.1
  make; t all make -j$(($(nproc)>4?$(nproc):4)) check; make install
}

b_openssl() {
  unpack openssl-4.0.4.tar.gz
  ./config --prefix=/usr --openssldir=/etc/ssl --libdir=lib shared zlib-dynamic
  make
  t all make test
  make INSTALL_LIBS= MANSUFFIX=ssl install
  mv -v /usr/share/doc/openssl /usr/share/doc/openssl-4.0.4
  cp -vfr doc/* /usr/share/doc/openssl-4.0.4
}

b_libelf() {
  unpack elfutils-0.195.tar.bz2
  ./configure --prefix=/usr --disable-debuginfod --enable-libdebuginfod=dummy
  make -C lib
  make -C libelf
  t all make -k check
  make -C libelf install
  install -vm644 config/libelf.pc /usr/lib/pkgconfig
  rm /usr/lib/libelf.a
}

b_libffi() {
  unpack libffi-3.8.0.tar.gz
  ./configure --prefix=/usr --disable-static --with-gcc-arch=x86-64   # generic, not 'native'
  make; t all make check; make install
}

b_sqlite() {
  unpack sqlite-autoconf-3550000.tar.gz
  ./configure --prefix=/usr --disable-static --enable-fts{4,5} \
    CPPFLAGS="-D SQLITE_ENABLE_COLUMN_METADATA=1 -D SQLITE_ENABLE_UNLOCK_NOTIFY=1 \
              -D SQLITE_ENABLE_DBSTAT_VTAB=1 -D SQLITE_SECURE_DELETE=1"
  make LDFLAGS.rpath=""
  make install
}

b_mpdecimal() {
  unpack mpdecimal-4.0.1.tar.gz
  ./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/mpdecimal-4.0.1
  make; t all make check_local; make install
}

b_python() {
  unpack Python-3.14.7.tar.xz
  patch -Np1 -i "$(src Python-3.14.7-openssl_4-1.patch)"
  # Security fixes backported upstream to the 3.14 branch
  # (packages/patches/Python-3.14.7/README.md).
  apply_patch_dir "$NUKE_ROOT/packages/patches/Python-3.14.7" 12
  # No --enable-optimizations (PGO) while building under Rosetta: its profiling
  # run would take ~1 h emulated. Performance-only deviation (NUKE-011).
  local pgo=""; [[ ${NUKE_PYTHON_PGO:-0} == 1 ]] && pgo=--enable-optimizations
  ./configure --prefix=/usr --enable-shared --with-system-expat $pgo \
    --without-static-libpython
  make
  t all make test TESTOPTS="--timeout 120"
  make install
  cat > /etc/pip.conf << EOF
[global]
root-user-action = ignore
disable-pip-version-check = true
EOF
}

pywheel() { # pywheel TARBALL DISTNAME
  unpack "$1"
  pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
  pip3 install --no-index --find-links dist "$2"
}
b_flit_core()  { pywheel flit_core-4.0.2.tar.gz flit_core; }
b_packaging()  { pywheel packaging-26.3.tar.gz packaging; }
b_wheel()      { pywheel wheel-0.48.0.tar.gz wheel; }
b_setuptools() { pywheel setuptools-84.0.0.tar.gz setuptools; }
b_meson() {
  pywheel meson-1.12.0.tar.gz meson
  install -vDm644 data/shell-completions/bash/meson /usr/share/bash-completion/completions/meson
  install -vDm644 data/shell-completions/zsh/_meson /usr/share/zsh/site-functions/_meson
}

# --- BLFS 13.1: Linux-PAM, then shadow rebuilt with PAM -------------------------
b_linux_pam() {
  unpack Linux-PAM-1.7.2.tar.xz
  mkdir build && cd build
  meson setup .. --prefix=/usr --buildtype=release -D docdir=/usr/share/doc/Linux-PAM-1.7.2
  ninja
  ninja install
  chmod -v 4755 /usr/sbin/unix_chkpwd
  install -v -m755 -d /etc/pam.d
  cat > /etc/pam.d/system-account << "EOF"
# Begin /etc/pam.d/system-account
account   required    pam_unix.so
# End /etc/pam.d/system-account
EOF
  cat > /etc/pam.d/system-auth << "EOF"
# Begin /etc/pam.d/system-auth
# Delay failed attempts and lock out brute force (pam_faillock: 5 tries / 10 min).
auth      optional    pam_faildelay.so  delay=2000000
auth      required    pam_faillock.so   preauth deny=5 unlock_time=600
auth      [success=1 default=bad] pam_unix.so
auth      [default=die] pam_faillock.so authfail deny=5 unlock_time=600
auth      required    pam_faillock.so   authsucc deny=5 unlock_time=600
# End /etc/pam.d/system-auth
EOF
  cat > /etc/pam.d/system-session << "EOF"
# Begin /etc/pam.d/system-session
session   required    pam_unix.so
# End /etc/pam.d/system-session
EOF
  cat > /etc/pam.d/system-password << "EOF"
# Begin /etc/pam.d/system-password
password  required    pam_unix.so       yescrypt shadow try_first_pass
# End /etc/pam.d/system-password
EOF
  cat > /etc/pam.d/other << "EOF"
# Begin /etc/pam.d/other
auth        required        pam_warn.so
auth        required        pam_deny.so
account     required        pam_warn.so
account     required        pam_deny.so
password    required        pam_warn.so
password    required        pam_deny.so
session     required        pam_warn.so
session     required        pam_deny.so
# End /etc/pam.d/other
EOF
}

b_shadow_pam() {
  unpack shadow-4.20.2.tar.xz
  find man -name Makefile.in -exec sed -i 's/getspnam\.3 / /' {} \;
  find man -name Makefile.in -exec sed -i 's/passwd\.5 / /'   {} \;
  sed -e 's@#ENCRYPT_METHOD DES@ENCRYPT_METHOD YESCRYPT@' \
      -e 's@/var/spool/mail@/var/mail@' \
      -e '/PATH=/{s@/sbin:@@;s@/bin:@@}' -i etc/login.defs
  ./configure --sysconfdir=/etc --disable-static --without-libbsd --with-{b,yes}crypt \
    --disable-logind --with-group-name-max-length=32
  make
  make exec_prefix=/usr pamddir= install
  make -C man install-man
  install -v -m644 /etc/login.defs /etc/login.defs.orig
  for FUNCTION in FAIL_DELAY FAILLOG_ENAB LASTLOG_ENAB MAIL_CHECK_ENAB \
                  OBSCURE_CHECKS_ENAB PORTTIME_CHECKS_ENAB QUOTAS_ENAB CONSOLE MOTD_FILE \
                  FTMP_FILE NOLOGINS_FILE ENV_HZ PASS_MIN_LEN SU_WHEEL_ONLY \
                  PASS_CHANGE_TRIES PASS_ALWAYS_WARN CHFN_AUTH ENCRYPT_METHOD ENVIRON_FILE; do
    sed -i "s/^${FUNCTION}/# &/" /etc/login.defs
  done
  cat > /etc/pam.d/login << "EOF"
# Begin /etc/pam.d/login
auth      optional    pam_faildelay.so  delay=3000000
auth      requisite   pam_nologin.so
auth      include     system-auth
account   required    pam_access.so
account   include     system-account
session   required    pam_env.so
session   required    pam_limits.so
session   include     system-session
password  include     system-password
# End /etc/pam.d/login
EOF
  cat > /etc/pam.d/passwd << "EOF"
# Begin /etc/pam.d/passwd
password  include     system-password
# End /etc/pam.d/passwd
EOF
  cat > /etc/pam.d/su << "EOF"
# Begin /etc/pam.d/su
auth      sufficient  pam_rootok.so
auth      include     system-auth
# Only members of 'wheel' may use su (least privilege).
auth      required    pam_wheel.so use_uid
account   include     system-account
session   required    pam_env.so
session   include     system-session
# End /etc/pam.d/su
EOF
  cat > /etc/pam.d/chpasswd << "EOF"
# Begin /etc/pam.d/chpasswd
auth      sufficient  pam_rootok.so
auth      include     system-auth
account   include     system-account
password  include     system-password
# End /etc/pam.d/chpasswd
EOF
  sed -e s/chpasswd/newusers/ /etc/pam.d/chpasswd > /etc/pam.d/newusers
  cat > /etc/pam.d/chage << "EOF"
# Begin /etc/pam.d/chage
auth      sufficient  pam_rootok.so
auth      include     system-auth
account   include     system-account
# End /etc/pam.d/chage
EOF
  for PROGRAM in chfn chgpasswd chsh groupadd groupdel groupmems groupmod useradd userdel usermod; do
    install -v -m644 /etc/pam.d/chage /etc/pam.d/${PROGRAM}
    sed -i "s/chage/$PROGRAM/" /etc/pam.d/${PROGRAM}
  done
  if [ -f /etc/login.access ]; then mv -v /etc/login.access{,.NOUSE}; fi
  if [ -f /etc/limits ]; then mv -v /etc/limits{,.NOUSE}; fi
}

b_kmod() {
  unpack kmod-34.2.tar.xz
  mkdir -p build && cd build
  meson setup --prefix=/usr .. --buildtype=release -D manpages=false
  ninja; ninja install
}

b_coreutils() {
  unpack coreutils-9.11.tar.xz
  patch -Np1 -i "$(src coreutils-9.11-i18n-1.patch)"
  autoreconf -fv
  automake -af
  FORCE_UNSAFE_CONFIGURE=1 ./configure --prefix=/usr
  make
  if tests_wanted all; then
    make NON_ROOT_USERNAME=tester check-root || true
    groupadd -g 102 dummy -U tester
    chown -R tester .
    su tester -c "PATH=$PATH make -k RUN_EXPENSIVE_TESTS=yes check" < /dev/null || true
    groupdel dummy
  fi
  make install
  mv -v /usr/bin/chroot /usr/sbin
  mv -v /usr/share/man/man1/chroot.1 /usr/share/man/man8/chroot.8
  sed -i 's/"1"/"8"/' /usr/share/man/man8/chroot.8
}

b_diffutils() { unpack diffutils-3.12.tar.xz; ./configure --prefix=/usr; make; t all make check; make install; }

b_findutils() {
  unpack findutils-4.11.0.tar.xz
  ./configure --prefix=/usr --localstatedir=/var/lib/locate
  make
  tests_wanted all && as_tester make check -k || true
  make install
}

b_groff() {
  unpack groff-1.24.1.tar.gz
  PAGE=A4 ./configure --prefix=/usr
  make -j1; t all make check; make install
}

b_grub() {
  unpack grub-2.14.tar.xz
  sed 's/--image-base/--nonexist-linker-option/' -i configure
  # BIOS (i386-pc), 64-bit UEFI and 32-bit UEFI images, as in LFS 13.1 §8.65.
  ./configure --prefix=/usr --sysconfdir=/etc --disable-efiemu --disable-werror
  make; make install; make clean
  ./configure --prefix=/usr --sysconfdir=/etc --target=x86_64 --with-platform=efi \
    --disable-efiemu --disable-werror
  make; make install; make clean
  ./configure --prefix=/usr --sysconfdir=/etc --target=i386 --with-platform=efi \
    --disable-efiemu --disable-werror
  make; make install
}

b_gzip() { unpack gzip-1.14.tar.xz; ./configure --prefix=/usr; make; t all make check; make install; }

b_iproute2() {
  unpack iproute2-7.1.0.tar.xz
  sed -i /ARPD/d Makefile
  rm -fv man/man8/arpd.8
  make NETNS_RUN_DIR=/run/netns
  make SBINDIR=/usr/sbin install
  install -vDm644 COPYING README* -t /usr/share/doc/iproute2-7.1.0
}

b_kbd() {
  unpack kbd-2.10.0.tar.xz
  patch -Np1 -i "$(src kbd-2.10.0-backspace-1.patch)"
  sed -i '/RESIZECONS_PROGS=/s/yes/no/' configure
  sed -i 's/resizecons.8 //' docs/man/man8/Makefile.in
  ./configure --prefix=/usr --disable-vlock
  make; t all make check; make install
  cp -R -v docs/doc -T /usr/share/doc/kbd-2.10.0
}

b_libpipeline() { unpack libpipeline-1.5.8.tar.gz; ./configure --prefix=/usr; make; make install; }

b_make() {
  unpack make-4.4.1.tar.gz
  ./configure --prefix=/usr
  make
  tests_wanted all && as_tester make check || true
  make install
}

b_patch() { unpack patch-2.8.tar.xz; ./configure --prefix=/usr; make; t all make check; make install; }

b_tar() {
  unpack tar-1.35.tar.xz
  patch -Np1 -i "$(src tar-1.35-acl_fix-1.patch)"
  FORCE_UNSAFE_CONFIGURE=1 ./configure --prefix=/usr
  make; t all make check; make install
  make -C doc install-html docdir=/usr/share/doc/tar-1.35
}

b_texinfo() {
  unpack texinfo-7.3.tar.xz
  ./configure --prefix=/usr
  make; t all make check; make install
  make TEXMF=/usr/share/texmf install-tex
  pushd /usr/share/info
    rm -v dir
    for f in *; do install-info $f dir 2>/dev/null || true; done
  popd
}

b_vim() {
  unpack vim-9.2.1025.tar.gz
  echo '#define SYS_VIMRC_FILE "/etc/vimrc"' >> src/feature.h
  ./configure --prefix=/usr
  make
  make install
  ln -sv vim /usr/bin/vi
  for L in /usr/share/man/{,*/}man1/vim.1; do ln -sv vim.1 $(dirname $L)/vi.1; done
  ln -sv ../vim/vim92/doc /usr/share/doc/vim-9.2.1025
  cat > /etc/vimrc << "EOF"
" Begin /etc/vimrc
source $VIMRUNTIME/defaults.vim
let skip_defaults_vim=1
set nocompatible
set backspace=2
set mouse=
syntax on
if (&term == "xterm") || (&term == "putty")
  set background=dark
endif
" End /etc/vimrc
EOF
}

b_markupsafe() { pywheel markupsafe-3.0.3.tar.gz Markupsafe; }
b_jinja2()     { pywheel jinja2-3.1.6.tar.gz Jinja2; }

b_systemd() {
  unpack systemd-261.2.tar.gz
  sed -e 's/GROUP="render"/GROUP="video"/' -e 's/GROUP="sgx", //' \
      -i rules.d/50-udev-default.rules.in
  mkdir -p build && cd build
  meson setup .. --prefix=/usr --buildtype=release -D default-dnssec=no \
    -D firstboot=false -D install-tests=false -D ldconfig=false -D sysusers=false \
    -D rpmmacrosdir=no -D homed=disabled -D man=disabled -D mode=release \
    -D pam=enabled -D pamconfdir=/etc/pam.d -D dev-kvm-mode=0660 \
    -D nobody-group=nogroup -D sysupdate=disabled -D ukify=disabled \
    -D docdir=/usr/share/doc/systemd-261.2 \
    -D ntp-servers='0.pool.ntp.org 1.pool.ntp.org 2.pool.ntp.org 3.pool.ntp.org' \
    -D dns-servers=''
  # Privacy: no compiled-in fallback DNS resolvers (systemd's default is a list of
  # public US providers); DNS comes only from the network (DHCP/RA) or the user.
  ninja
  if tests_wanted all; then echo 'NAME="Nuke OS"' > /etc/os-release; unshare -m ninja test || true; fi
  ninja install
  grep -q 'pam_systemd' /etc/pam.d/system-session || cat >> /etc/pam.d/system-session << "EOF"
# Begin Systemd addition
session  required    pam_loginuid.so
session  optional    pam_systemd.so
# End Systemd addition
EOF
  cat > /etc/pam.d/systemd-user << "EOF"
# Begin /etc/pam.d/systemd-user
account  required    pam_access.so
account  include     system-account
session  required    pam_env.so
session  required    pam_limits.so
session  required    pam_loginuid.so
session  optional    pam_keyinit.so force revoke
session  optional    pam_systemd.so
auth     required    pam_deny.so
password required    pam_deny.so
# End /etc/pam.d/systemd-user
EOF
  systemctl preset-all
}

b_dbus() {
  unpack dbus-1.16.2.tar.xz
  mkdir build && cd build
  meson setup --prefix=/usr --buildtype=release --wrap-mode=nofallback ..
  ninja; t all ninja test; ninja install
  ln -sfv /etc/machine-id /var/lib/dbus
}

b_man_db() {
  unpack man-db-2.13.1.tar.xz
  ./configure --prefix=/usr --docdir=/usr/share/doc/man-db-2.13.1 --sysconfdir=/etc \
    --disable-setuid --enable-cache-owner=bin --with-browser=/usr/bin/lynx \
    --with-vgrind=/usr/bin/vgrind --with-grap=/usr/bin/grap
  make; t all make check; make install
}

b_procps() {
  unpack procps-ng-4.0.7.tar.xz
  ./configure --prefix=/usr --docdir=/usr/share/doc/procps-ng-4.0.7 --disable-static \
    --disable-kill --enable-watch8bit --with-systemd
  make
  tests_wanted all && as_tester make check || true
  make install
}

b_util_linux() {
  unpack util-linux-2.42.2.tar.xz
  ./configure --bindir=/usr/bin --libdir=/usr/lib --runstatedir=/run --sbindir=/usr/sbin \
    --disable-chfn-chsh --disable-login --disable-nologin --disable-su --disable-setpriv \
    --disable-runuser --disable-pylibmount --disable-liblastlog2 --disable-static \
    --without-python ADJTIME_PATH=/var/lib/hwclock/adjtime \
    --docdir=/usr/share/doc/util-linux-2.42.2
  make
  touch /etc/fstab
  tests_wanted all && { chown -R tester .; su tester -c "make -k check" || true; }
  make install
}

b_e2fsprogs() {
  unpack e2fsprogs-1.47.4.tar.gz
  mkdir -v build && cd build
  ../configure --prefix=/usr --sysconfdir=/etc --enable-elf-shlibs --disable-libblkid \
    --disable-libuuid --disable-uuidd --disable-fsck
  make; t all make check; make install
  rm -fv /usr/lib/{libcom_err,libe2p,libext2fs,libss}.a
  gunzip -v /usr/share/info/libext2fs.info.gz
  install-info --dir-file=/usr/share/info/dir /usr/share/info/libext2fs.info
  makeinfo -o doc/com_err.info ../lib/et/com_err.texinfo
  install -v -m644 doc/com_err.info /usr/share/info
  install-info --dir-file=/usr/share/info/dir /usr/share/info/com_err.info
  sed 's/metadata_csum_seed,//' -i /etc/mke2fs.conf
}

S=ch8
step $S.man-pages   b_man_pages   /usr/share/man/man2/open.2
step $S.iana-etc    b_iana_etc    /etc/services
step $S.glibc       b_glibc       /usr/lib/libc.so.6 /etc/nsswitch.conf /usr/share/zoneinfo/UTC
step $S.zlib        b_zlib        /usr/lib/libz.so
step $S.bzip2       b_bzip2       /usr/bin/bzip2 /usr/lib/libbz2.so
step $S.xz          b_xz          /usr/lib/liblzma.so
step $S.lz4         b_lz4         /usr/lib/liblz4.so
step $S.zstd        b_zstd        /usr/lib/libzstd.so
step $S.file        b_file        /usr/lib/libmagic.so
step $S.readline    b_readline    /usr/lib/libreadline.so
step $S.pcre2       b_pcre2       /usr/lib/libpcre2-8.so
step $S.m4          b_m4          /usr/bin/m4
step $S.bc          b_bc          /usr/bin/bc
step $S.flex        b_flex        /usr/bin/flex
step $S.tcl         b_tcl         /usr/bin/tclsh
step $S.expect      b_expect      /usr/bin/expect
step $S.dejagnu     b_dejagnu     /usr/bin/runtest
step $S.ninja       b_ninja       /usr/bin/ninja
step $S.pkgconf     b_pkgconf     /usr/bin/pkg-config
step $S.binutils    b_binutils    /usr/bin/ld
step $S.gmp         b_gmp         /usr/lib/libgmp.so
step $S.mpfr        b_mpfr        /usr/lib/libmpfr.so
step $S.mpc         b_mpc         /usr/lib/libmpc.so
step $S.attr        b_attr        /usr/lib/libattr.so
step $S.acl         b_acl         /usr/lib/libacl.so
step $S.libcap      b_libcap      /usr/lib/libcap.so
step $S.libxcrypt   b_libxcrypt   /usr/lib/libcrypt.so.2
step $S.shadow      b_shadow      /usr/bin/passwd /etc/shadow
step $S.gawk        b_gawk        /usr/bin/gawk
step $S.gcc         b_gcc         /usr/bin/gcc /usr/lib/libstdc++.so
step $S.ncurses     b_ncurses     /usr/lib/libncursesw.so
step $S.sed         b_sed         /usr/bin/sed
step $S.psmisc      b_psmisc      /usr/bin/killall
step $S.gettext     b_gettext     /usr/bin/gettext
step $S.bison       b_bison       /usr/bin/bison
step $S.grep        b_grep        /usr/bin/grep
step $S.bash        b_bash        /usr/bin/bash
step $S.libtool     b_libtool     /usr/bin/libtool
step $S.gdbm        b_gdbm        /usr/lib/libgdbm.so
step $S.gperf       b_gperf       /usr/bin/gperf
step $S.expat       b_expat       /usr/lib/libexpat.so
step $S.inetutils   b_inetutils   /usr/bin/ping
step $S.less        b_less        /usr/bin/less
step $S.perl        b_perl        /usr/bin/perl
step $S.autoconf    b_autoconf    /usr/bin/autoconf
step $S.automake    b_automake    /usr/bin/automake
step $S.openssl     b_openssl     /usr/bin/openssl /usr/lib/libssl.so
step $S.libelf      b_libelf      /usr/lib/libelf.so
step $S.libffi      b_libffi      /usr/lib/libffi.so
step $S.sqlite      b_sqlite      /usr/lib/libsqlite3.so
step $S.mpdecimal   b_mpdecimal   /usr/lib/libmpdec.so
step $S.python      b_python      /usr/bin/python3 /usr/bin/pip3
step $S.flit-core   b_flit_core
step $S.packaging   b_packaging
step $S.wheel       b_wheel       /usr/bin/wheel
step $S.setuptools  b_setuptools
step $S.meson       b_meson       /usr/bin/meson
step $S.linux-pam   b_linux_pam   /usr/lib/libpam.so /etc/pam.d/system-auth
step $S.shadow-pam  b_shadow_pam  /etc/pam.d/login
step $S.kmod        b_kmod        /usr/bin/kmod
step $S.coreutils   b_coreutils   /usr/bin/ls /usr/sbin/chroot
step $S.diffutils   b_diffutils   /usr/bin/diff
step $S.findutils   b_findutils   /usr/bin/find
step $S.groff       b_groff       /usr/bin/groff
step $S.grub        b_grub        /usr/bin/grub-mkrescue /usr/lib/grub/i386-pc/boot.img /usr/lib/grub/x86_64-efi/kernel.img
step $S.gzip        b_gzip        /usr/bin/gzip
step $S.iproute2    b_iproute2    /usr/sbin/ip
step $S.kbd         b_kbd         /usr/bin/loadkeys
step $S.libpipeline b_libpipeline /usr/lib/libpipeline.so
step $S.make        b_make        /usr/bin/make
step $S.patch       b_patch       /usr/bin/patch
step $S.tar         b_tar         /usr/bin/tar
step $S.texinfo     b_texinfo     /usr/bin/makeinfo
step $S.vim         b_vim         /usr/bin/vim
step $S.markupsafe  b_markupsafe
step $S.jinja2      b_jinja2
step $S.systemd     b_systemd     /usr/lib/systemd/systemd /usr/lib/security/pam_systemd.so
step $S.dbus        b_dbus        /usr/bin/dbus-daemon
step $S.man-db      b_man_db      /usr/bin/man
step $S.procps      b_procps      /usr/bin/ps
step $S.util-linux  b_util_linux  /usr/bin/lsblk /usr/sbin/fdisk
step $S.e2fsprogs   b_e2fsprogs   /usr/sbin/mkfs.ext4
log "chapter 8 base system complete"
