#!/bin/bash
# Desktop stage, batch 50 — the Wayland compositor: wlroots, XWayland, labwc, and
# a base font set (BLFS 13.1, plus labwc and DejaVu from upstream). Runs in the chroot.
source "$(dirname "$0")/../lib/common.sh"
source "$NUKE_SCRIPTS/lib/blfs.sh"

b_libtirpc() {
  unpack libtirpc-1.3.7.tar.bz2
  ./configure --prefix=/usr --sysconfdir=/etc --disable-static --disable-gssapi
  make
  make install
}

# Deviation: BLFS lists all of "Xorg Fonts" and "Xorg Applications" as required
# for XWayland. It uses only font-util (build) and xkbcomp (keymaps at run time),
# so only those two are built from those sets.
b_font-util() { unpack font-util-1.4.2.tar.xz; ./configure $XORG_CONFIG; make; make install; }
b_xkbcomp()   { unpack xkbcomp-1.5.0.tar.xz;   ./configure $XORG_CONFIG; make; make install; }

b_xwayland() {
  unpack xwayland-24.1.13.tar.xz
  sed -i '/install_man/,$d' meson.build
  meson_build -D xkb_output_dir=/var/lib/xkb
  ninja install
}

b_wlroots() {
  unpack wlroots-0.20.2.tar.bz2
  # X11 client support is required (fail if a dependency is missing).
  meson_build -D xwayland=enabled
  ninja install
}

b_labwc() {
  unpack labwc-0.20.3.tar.gz
  # Not in BLFS 13.1 (upstream release). No SVG buttons and no window icons yet:
  # they need librsvg (Rust) and libsfdo, which are not packaged.
  meson_build -D xwayland=enabled -D svg=disabled -D icon=disabled -D man-pages=disabled
  ninja install
  install -Dm644 ../docs/rc.xml   /usr/share/doc/labwc-0.20.3/rc.xml
  install -Dm644 ../docs/menu.xml /usr/share/doc/labwc-0.20.3/menu.xml
}

b_dejavu-fonts() {
  unpack dejavu-fonts-ttf-2.37.tar.bz2
  install -v -d -m755 /usr/share/fonts/dejavu
  install -v -m644 ttf/*.ttf /usr/share/fonts/dejavu
  install -v -m644 fontconfig/*.conf /usr/share/fontconfig/conf.avail/
  local c; for c in fontconfig/*.conf; do ln -sfv ../../../usr/share/fontconfig/conf.avail/${c##*/} /etc/fonts/conf.d/${c##*/}; done
  fc-cache -f
  fc-list | grep -c DejaVu
}

step blfs.libtirpc     b_libtirpc     /usr/lib/libtirpc.so
step blfs.font-util    b_font-util    /usr/lib/pkgconfig/fontutil.pc
step blfs.xkbcomp      b_xkbcomp      /usr/bin/xkbcomp
step blfs.xwayland     b_xwayland     /usr/bin/Xwayland
step blfs.wlroots      b_wlroots      /usr/lib/libwlroots-0.20.so
step blfs.labwc        b_labwc        /usr/bin/labwc
step blfs.dejavu-fonts b_dejavu-fonts /usr/share/fonts/dejavu/DejaVuSans.ttf
log "batch 50 (compositor) complete"
