#!/bin/bash
# Desktop stage, batch 30 — DRM, Wayland, keyboard and input (BLFS 13.1). After
# batch 20: libxkbcommon's X11 support needs libxcb.
# Runs in the chroot. Each b_* function follows the BLFS 13.1 page of that package.
source "$(dirname "$0")/../lib/common.sh"
source "$NUKE_SCRIPTS/lib/blfs.sh"

b_libdrm() {
  unpack libdrm-2.4.134.tar.xz
  # The x86 GPU components are required, not "auto": Intel support silently
  # disappears when libpciaccess (batch 20) is missing, and Mesa then fails.
  meson_build -D udev=true -D valgrind=disabled -D intel=enabled -D radeon=enabled \
    -D amdgpu=enabled -D nouveau=enabled -D vmwgfx=enabled
  ninja install
}

b_wayland() {
  unpack wayland-1.26.0.tar.xz
  meson_build -D documentation=false
  t critical env -u XDG_RUNTIME_DIR ninja test
  ninja install
}

b_wayland-protocols() {
  unpack wayland-protocols-1.49.tar.xz
  meson_build
  ninja install
}

b_xkeyboard-config() {
  unpack xkeyboard-config-2.48.tar.xz
  meson_build
  ninja install
}

b_libxkbcommon() {
  unpack libxkbcommon-1.13.2.tar.gz
  patch -Np1 -i "$(src libxkbcommon-1.13.2-upstream_fix-1.patch)"
  meson_build -D enable-docs=false
  ninja install
}

b_libevdev() {
  unpack libevdev-1.13.6.tar.xz
  meson_build -D documentation=disabled -D tests=disabled
  ninja install
}

b_mtdev() {
  unpack mtdev-1.1.7.tar.bz2
  autobuild
  make install
}

b_libinput() {
  unpack libinput-1.31.3.tar.gz
  meson_build -D debug-gui=false -D tests=false -D libwacom=false -D udev-dir=/usr/lib/udev
  ninja install
}

b_seatd() {
  unpack seatd-0.9.3.tar.gz
  # libseat only, with the systemd-logind backend (as BLFS): no seatd daemon.
  meson_build -D server=disabled -D libseat-seatd=disabled
  ninja install
}

b_hwdata() {
  unpack hwdata-0.410.tar.gz
  ./configure --prefix=/usr --disable-blacklist
  make install
}

b_libdisplay-info() {
  unpack libdisplay-info-0.4.0.tar.xz
  meson_build
  t critical ninja test
  ninja install
}

step blfs.libdrm            b_libdrm            /usr/lib/libdrm.so
step blfs.wayland           b_wayland           /usr/bin/wayland-scanner /usr/lib/libwayland-server.so
step blfs.wayland-protocols b_wayland-protocols /usr/share/pkgconfig/wayland-protocols.pc
step blfs.xkeyboard-config  b_xkeyboard-config  /usr/share/xkeyboard-config-2/rules/evdev
step blfs.libxkbcommon      b_libxkbcommon      /usr/lib/libxkbcommon.so
step blfs.libevdev          b_libevdev          /usr/lib/libevdev.so
step blfs.mtdev             b_mtdev             /usr/lib/libmtdev.so
step blfs.libinput          b_libinput          /usr/lib/libinput.so
step blfs.seatd             b_seatd             /usr/lib/libseat.so
step blfs.hwdata            b_hwdata            /usr/share/hwdata/pnp.ids
step blfs.libdisplay-info   b_libdisplay-info   /usr/lib/libdisplay-info.so
log "batch 30 (wayland) complete"
