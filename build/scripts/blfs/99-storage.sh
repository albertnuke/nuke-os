#!/bin/bash
# Desktop stage, batch 99 — storage services for the desktop (BLFS 13.1). Runs
# in the chroot.
#   * udisks2 (through libblockdev): the file manager and the panel mount USB
#     drives, SD cards and other disks for the logged-in user (polkit: active
#     local sessions, no password for removable media);
#   * gvfs with local backends only (trash, file metadata such as trusted
#     desktop launchers, udisks2 volumes): no network shares, online accounts,
#     cameras or phones;
#   * cryptsetup and device-mapper (also the basis for encrypted installs,
#     NUKE-022), keyutils, libnvme, libatasmart, libbytesize.
source "$(dirname "$0")/../lib/common.sh"
source "$NUKE_SCRIPTS/lib/blfs.sh"

b_json-c() {
  unpack json-c-0.19.tar.gz
  cmake_build -D BUILD_STATIC_LIBS=OFF -D BUILD_TESTING=OFF
  ninja install
}

b_libaio() {
  unpack libaio_0.3.113.orig.tar.gz
  sed -i '/install.*libaio.a/s/^/#/' src/Makefile      # no static library
  make
  make install
}

b_lvm2() {
  # The device-mapper library and tools (cryptsetup needs them); the LVM
  # tools themselves come with it.
  unpack LVM2.2.03.42.tgz
  PATH+=:/usr/sbin ./configure --prefix=/usr --enable-cmdlib --enable-pkgconfig --enable-udev_sync \
    --with-thin-check= --with-thin-dump= --with-thin-repair= --with-thin-restore= \
    --with-cache-check= --with-cache-dump= --with-cache-repair= --with-cache-restore=
  make
  make install
}

b_cryptsetup() {
  unpack cryptsetup-2.8.7.tar.xz
  ./configure --prefix=/usr --disable-ssh-token --disable-asciidoc
  make
  make install
}

b_keyutils() {
  unpack keyutils-1.6.3.tar.gz
  make CFLAGS="$CFLAGS" LDFLAGS="$LDFLAGS"
  make NO_ARLIB=1 LIBDIR=/usr/lib BINDIR=/usr/bin SBINDIR=/usr/sbin install
}

b_libnvme() {
  unpack libnvme-1.16.2.tar.gz
  meson_build -D libdbus=auto -D python=disabled -D docs=false -D tests=false -D examples=false
  ninja install
}

b_libblockdev() {
  unpack libblockdev-3.5.0.tar.gz
  ./configure --prefix=/usr --sysconfdir=/etc --without-python3 --without-escrow --without-gtk-doc \
    --without-lvm --without-lvm_dbus --without-nvdimm --without-tools --without-smartmontools \
    --without-mpath --without-s390
  make
  make install
}

b_udisks2() {
  unpack udisks-2.11.2.tar.bz2
  ./configure --prefix=/usr --sysconfdir=/etc --localstatedir=/var --disable-static \
    --enable-available-modules --disable-man --disable-gtk-doc --disable-introspection
  make
  make install
}

b_gsettings-desktop-schemas() {
  unpack gsettings-desktop-schemas-50.1.tar.xz
  sed -i -r 's:"(/system):"/org/gnome\1:g' schemas/*.in
  meson_build -D introspection=false
  ninja install
  glib-compile-schemas /usr/share/glib-2.0/schemas
}

b_gvfs() {
  unpack gvfs-1.60.2.tar.xz
  meson_build -D admin=false -D afc=false -D afp=false -D archive=false -D burn=false \
    -D cdda=false -D dnssd=false -D goa=false -D google=false -D gphoto2=false -D http=false \
    -D mtp=false -D nfs=false -D onedrive=false -D sftp=false -D smb=false -D wsdd=false \
    -D bluray=false -D fuse=false -D gcr=false -D gcrypt=false -D keyring=false -D libusb=false \
    -D udisks2=true -D gudev=true -D logind=true -D man=false -D installed_tests=false \
    -D unit_tests=false -D devel_utils=false
  ninja install
  glib-compile-schemas /usr/share/glib-2.0/schemas
}

step blfs.json-c        b_json-c        /usr/lib/libjson-c.so
step blfs.libaio        b_libaio        /usr/lib/libaio.so
step blfs.lvm2          b_lvm2          /usr/lib/libdevmapper.so /usr/sbin/dmsetup
step blfs.cryptsetup    b_cryptsetup    /usr/sbin/cryptsetup /usr/lib/libcryptsetup.so
step blfs.keyutils      b_keyutils      /usr/lib/libkeyutils.so
step blfs.libnvme       b_libnvme       /usr/lib/libnvme.so
step blfs.libatasmart   "eval unpack libatasmart-0.19.tar.xz && autobuild && make install" /usr/lib/libatasmart.so
step blfs.libbytesize   "eval unpack libbytesize-2.12.tar.gz && autobuild --without-python3 --without-tools && make install" /usr/lib/libbytesize.so
step blfs.libblockdev   b_libblockdev   /usr/lib/libblockdev.so
step blfs.udisks2       b_udisks2       /usr/libexec/udisks2/udisksd
step blfs.gsettings-desktop-schemas b_gsettings-desktop-schemas /usr/share/glib-2.0/schemas/org.gnome.desktop.interface.gschema.xml
step blfs.gvfs          b_gvfs          /usr/libexec/gvfsd /usr/libexec/gvfsd-metadata
log "batch 99 (storage) complete"
