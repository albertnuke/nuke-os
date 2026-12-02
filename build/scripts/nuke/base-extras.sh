#!/bin/bash
# Stage "extras" — packages Nuke OS adds on top of LFS 13.1 for the 0.1 base
# (inside the chroot). Instructions follow BLFS 13.1 where BLFS has the package;
# squashfs-tools, mtools, libnftnl and nftables follow upstream build docs.
#   ISO/live tooling : cpio, squashfs-tools, libburn+libisofs+libisoburn (xorriso),
#                      mtools, dosfstools (EFI system partition images)
#   Security         : libmnl, libnftnl, nftables (default-deny firewall), sudo (PAM)
#   Usability        : which, nano
source "$(dirname "$0")/../lib/common.sh"
[[ -f /.nukeos-chroot ]] || die "must run inside the chroot"

b_which() {
  unpack which-2.25.tar.gz
  ./configure --prefix=/usr; make; make install
}

b_nano() {
  unpack nano-9.2.tar.xz
  ./configure --prefix=/usr --sysconfdir=/etc --enable-utf8 --docdir=/usr/share/doc/nano-9.2
  make; make install
  install -v -m644 doc/{nano.html,sample.nanorc} /usr/share/doc/nano-9.2
}

b_cpio() {
  unpack cpio-2.15.tar.bz2
  sed -e "/^extern int (\*xstat)/s/()/(const char * restrict,  struct stat * restrict)/" -i src/extern.h
  sed -e "/^int (\*xstat)/s/()/(const char * restrict,  struct stat * restrict)/" -i src/global.c
  ./configure --prefix=/usr --enable-mt --with-rmt=/usr/libexec/rmt
  make; make install
}

b_dosfstools() {
  unpack dosfstools-4.2.tar.gz
  ./configure --prefix=/usr --enable-compat-symlinks --mandir=/usr/share/man \
    --docdir=/usr/share/doc/dosfstools-4.2
  make; make install
}

b_mtools() {
  unpack mtools-4.0.50.tar.gz
  ./configure --prefix=/usr --sysconfdir=/etc --mandir=/usr/share/man \
    --infodir=/usr/share/info --without-x
  make; make install
}

b_squashfs() {
  unpack squashfs-tools-4.7.5.tar.gz
  cd squashfs-tools
  make XZ_SUPPORT=1 LZ4_SUPPORT=1 ZSTD_SUPPORT=1 LZO_SUPPORT=0 LZMA_XZ_SUPPORT=0
  install -v -m755 mksquashfs unsquashfs /usr/bin
  ln -sfv mksquashfs /usr/bin/sqfstar
  ln -sfv unsquashfs /usr/bin/sqfscat
}

b_libburn()    { unpack libburn-1.5.8.tar.gz;          ./configure --prefix=/usr --disable-static; make; make install; }
b_libisofs()   { unpack libisofs-1.5.8.pl02.tar.gz;    ./configure --prefix=/usr --disable-static; make; make install; }
b_libisoburn() {
  unpack libisoburn-1.5.8.pl02.tar.gz
  ./configure --prefix=/usr --disable-static --enable-pkg-check-modules
  make; make install
}

b_libmnl()   { unpack libmnl-1.0.5.tar.bz2;   ./configure --prefix=/usr --disable-static; make; make install; }
b_libnftnl() { unpack libnftnl-1.3.2.tar.xz;  ./configure --prefix=/usr --disable-static; make; make install; }
b_nftables() {
  unpack nftables-1.1.7.tar.xz
  ./configure --prefix=/usr --sysconfdir=/etc --disable-static --disable-debug \
    --disable-man-doc --with-cli=readline --without-json
  make; make install
}

b_sudo() {
  unpack sudo-1.9.17p2.tar.gz
  # CVE-2026-35535 fix from upstream (packages/patches/sudo-1.9.17p2/README.md).
  local p
  for p in "$NUKE_ROOT"/packages/patches/sudo-1.9.17p2/*.patch; do
    echo "applying ${p##*/}"; patch -Np1 -i "$p"
  done
  sed -e 's/\([->.a-zA-Z_]*\)->length/ASN1_STRING_length(\1)/' -i lib/iolog/hostcheck.c
  ./configure --prefix=/usr --libexecdir=/usr/lib --with-secure-path --with-env-editor \
    --docdir=/usr/share/doc/sudo-1.9.17p2 --with-passprompt="[sudo] password for %p: "
  make; make install
  install -d -m 0750 /etc/sudoers.d
  cat > /etc/sudoers.d/00-sudo << "EOF"
Defaults secure_path="/usr/sbin:/usr/bin"
Defaults use_pty
Defaults logfile="/var/log/sudo.log"
%wheel ALL=(ALL) ALL
EOF
  chmod 0440 /etc/sudoers.d/00-sudo
  cat > /etc/pam.d/sudo << "EOF"
# Begin /etc/pam.d/sudo
auth      include     system-auth
account   include     system-account
session   required    pam_env.so
session   include     system-session
# End /etc/pam.d/sudo
EOF
  chmod 644 /etc/pam.d/sudo
}

S=extras
step $S.which      b_which      /usr/bin/which
step $S.nano       b_nano       /usr/bin/nano
step $S.cpio       b_cpio       /usr/bin/cpio
step $S.dosfstools b_dosfstools /usr/sbin/mkfs.fat
step $S.mtools     b_mtools     /usr/bin/mformat
step $S.squashfs   b_squashfs   /usr/bin/mksquashfs /usr/bin/unsquashfs
step $S.libburn    b_libburn    /usr/lib/libburn.so
step $S.libisofs   b_libisofs   /usr/lib/libisofs.so
step $S.libisoburn b_libisoburn /usr/bin/xorriso
step $S.libmnl     b_libmnl     /usr/lib/libmnl.so
step $S.libnftnl   b_libnftnl   /usr/lib/libnftnl.so
step $S.nftables   b_nftables   /usr/sbin/nft
step $S.sudo       b_sudo       /usr/bin/sudo /etc/pam.d/sudo
log "Nuke OS base extras complete"
