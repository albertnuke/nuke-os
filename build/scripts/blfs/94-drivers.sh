#!/bin/bash
# Desktop stage, batch 94 — hardware support beyond the kernel and firmware
# (BLFS 13.1). Runs in the chroot.
#   * Intel hardware video decoding/encoding (VA-API): intel-media-driver for
#     Broadwell (2014) and newer GPUs, intel-vaapi-driver for older ones. AMD,
#     NVIDIA (nouveau) and virtio GPUs get VA-API from Mesa (batch 40).
#   * Drawing tablets: libwacom (device database) and libinput rebuilt with it
#     (libinput is first built in batch 30, before libwacom's dependency libgudev).
#   * lspci and lsusb, for identifying hardware.
source "$(dirname "$0")/../lib/common.sh"
source "$NUKE_SCRIPTS/lib/blfs.sh"

b_pciutils() {
  unpack pciutils-3.15.0.tar.gz
  # pci.ids comes from hwdata (batch 30); no update-pciids (it downloads).
  sed -r '/INSTALL/{/PCI_IDS|update-pciids /d; s/update-pciids.8//}' -i Makefile
  make PREFIX=/usr SHAREDIR=/usr/share/hwdata SHARED=yes OPT="$CFLAGS" LDFLAGS="$LDFLAGS"
  make PREFIX=/usr SHAREDIR=/usr/share/hwdata SHARED=yes install install-lib
  chmod -v 755 /usr/lib/libpci.so
}

b_gmmlib() {
  unpack gmmlib-22.10.0.tar.gz
  cmake_build -D BUILD_TYPE=Release -W no-author
  ninja install
}

b_intel-media-driver() {
  unpack intel-media-driver-26.2.4.tar.gz
  cmake_build -D CMAKE_POLICY_VERSION_MINIMUM=3.5 -D INSTALL_DRIVER_SYSCONF=OFF \
    -D BUILD_TYPE=Release -D MEDIA_BUILD_FATAL_WARNINGS=OFF -W no-author
  ninja install
}

b_intel-vaapi-driver() {
  unpack intel-vaapi-driver-2.4.1.tar.bz2
  autobuild
  make install
}

b_libwacom() {
  unpack libwacom-2.19.1.tar.xz
  meson_build -D tests=disabled
  rm -rf /usr/share/libwacom
  ninja install
}

b_libinput-wacom() {
  unpack libinput-1.31.3.tar.gz
  meson_build -D debug-gui=false -D tests=false -D libwacom=true -D udev-dir=/usr/lib/udev
  ninja install
}

step blfs.pciutils            b_pciutils            /usr/bin/lspci /usr/lib/libpci.so
step blfs.usbutils            "mb usbutils-019.tar.xz" /usr/bin/lsusb
step blfs.gmmlib              b_gmmlib              /usr/lib/libigdgmm.so
step blfs.intel-media-driver  b_intel-media-driver  /usr/lib/dri/iHD_drv_video.so
step blfs.intel-vaapi-driver  b_intel-vaapi-driver  /usr/lib/dri/i965_drv_video.so
step blfs.libwacom            b_libwacom            /usr/lib/libwacom.so
step blfs.libinput-wacom      b_libinput-wacom      /usr/lib/libinput.so
log "batch 94 (drivers) complete"
