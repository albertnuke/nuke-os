#!/bin/bash
# Desktop stage, batch 88 — Bluetooth: BlueZ (BLFS 13.1). Runs in the chroot. Before
# the audio batch: PipeWire's Bluetooth audio plugin needs the BlueZ library.

source "$(dirname "$0")/../lib/common.sh"
source "$NUKE_SCRIPTS/lib/blfs.sh"

b_libical() {
  unpack libical-4.0.5.tar.gz
  # Deviation: no GObject introspection or Vala bindings (not built).
  cmake_build -D LIBICAL_STATIC=NO -D LIBICAL_BUILD_DOCS=false -D LIBICAL_GLIB_VAPI=false \
    -D LIBICAL_JAVA_BINDINGS=OFF -D LIBICAL_GOBJECT_INTROSPECTION=false
  ninja install
}

b_bluez() {
  unpack bluez-5.87.tar.xz
  # Deviation: no man pages (rst2man/docutils is not installed).
  ./configure --prefix=/usr --sysconfdir=/etc --localstatedir=/var --enable-library \
    --disable-manpages
  make
  make install
  ln -svf ../libexec/bluetooth/bluetoothd /usr/sbin
  install -v -dm555 /etc/bluetooth
  install -v -m644 src/main.conf /etc/bluetooth/main.conf
  printf '# Start rfcomm.conf\n# End of rfcomm.conf\n' > /etc/bluetooth/rfcomm.conf
  printf '# Start uart.conf\n# End of uart.conf\n' > /etc/bluetooth/uart.conf
  systemctl enable bluetooth
}

step blfs.libical b_libical /usr/lib/libical.so
step blfs.bluez   b_bluez   /usr/libexec/bluetooth/bluetoothd /usr/bin/bluetoothctl
log "batch 88 (bluetooth) complete"
