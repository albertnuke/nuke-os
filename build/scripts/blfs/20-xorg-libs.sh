#!/bin/bash
# Desktop stage, batch 20 — X11 protocol and client libraries (BLFS 13.1 "Xorg
# Libraries", XCB, xcb-utilities). Needed by Mesa's GLX/X11 platform, XWayland
# and X11 applications. Runs in the chroot.
#
# BLFS builds "Xorg Libraries" and "xcb-utilities" as one loop each; here every
# library is its own step (own log, checkpoint and file manifest), with the
# book's per-library configure options.
source "$(dirname "$0")/../lib/common.sh"
source "$NUKE_SCRIPTS/lib/blfs.sh"

b_util-macros() { unpack util-macros-1.20.2.tar.xz; ./configure $XORG_CONFIG; make install; }

b_xorgproto() {
  unpack xorgproto-2025.1.tar.xz
  meson_build
  ninja install
  mv -v $XORG_PREFIX/share/doc/xorgproto{,-2025.1}
}

b_libXau() { unpack libXau-1.0.12.tar.xz; ./configure $XORG_CONFIG; make; make install; }

b_libXdmcp() {
  unpack libXdmcp-1.1.5.tar.xz
  ./configure $XORG_CONFIG --docdir='${datadir}'/doc/libXdmcp-1.1.5
  make; make install
}

b_xcb-proto() {
  unpack xcb-proto-1.17.0.tar.xz
  PYTHON=python3 ./configure $XORG_CONFIG
  make install
  rm -f $XORG_PREFIX/lib/pkgconfig/xcb-proto.pc
}

b_libxcb() {
  unpack libxcb-1.17.0.tar.xz
  ./configure $XORG_CONFIG --without-doxygen --docdir='${datadir}'/doc/libxcb-1.17.0
  make; make install
}

# x_lib TARBALL — one member of BLFS "Xorg Libraries".
x_lib() {
  unpack "$1"
  local d=${1%.tar.?z*}
  local docdir="--docdir=$XORG_PREFIX/share/doc/$d"
  case $d in
    libXfont2-[0-9]*) ./configure $XORG_CONFIG $docdir --disable-devel-docs ;;
    libXt-[0-9]*)     ./configure $XORG_CONFIG $docdir --with-appdefaultdir=/etc/X11/app-defaults ;;
    libXpm-[0-9]*)    ./configure $XORG_CONFIG $docdir --disable-open-zfile ;;
    libpciaccess*|libxkbfile*)
      meson setup --prefix=$XORG_PREFIX --buildtype=plain --wrap-mode=nodownload build
      ninja -C build; ninja -C build install; return ;;
    *)                ./configure $XORG_CONFIG $docdir ;;
  esac
  make; make install
}

# xcb_util TARBALL — xcb-util and the members of BLFS "xcb-utilities".
xcb_util() { unpack "$1"; ./configure $XORG_CONFIG; make; make install; }

b_libxcvt() { unpack libxcvt-0.1.3.tar.xz; meson_build; ninja install; }

# cairo and Pango (BLFS 13.1) come after the X11 libraries: cairo's X11
# backends are required here, so they cannot silently be left out.
b_cairo() {
  unpack cairo-1.18.4.tar.xz
  meson_build -D xlib=enabled -D xcb=enabled
  ninja install
}
b_pango() {
  unpack pango-1.58.2.tar.xz
  # Deviation: no GObject introspection (see glib2 in batch 10).
  meson_build -D introspection=disabled
  ninja install
}

step blfs.util-macros b_util-macros /usr/share/pkgconfig/xorg-macros.pc
step blfs.xorgproto   b_xorgproto   /usr/share/pkgconfig/xproto.pc
step blfs.libXau      b_libXau      /usr/lib/libXau.so
step blfs.libXdmcp    b_libXdmcp    /usr/lib/libXdmcp.so
step blfs.xcb-proto   b_xcb-proto   /usr/share/xcb/xproto.xml
step blfs.libxcb      b_libxcb      /usr/lib/libxcb.so

# Xorg Libraries, in the book's order (one step each).
step blfs.xtrans              "x_lib xtrans-1.6.0.tar.xz"
step blfs.libX11              "x_lib libX11-1.8.13.tar.xz"
step blfs.libXext             "x_lib libXext-1.3.7.tar.xz"
step blfs.libFS               "x_lib libFS-1.0.10.tar.xz"
step blfs.libICE              "x_lib libICE-1.1.2.tar.xz"
step blfs.libSM               "x_lib libSM-1.2.6.tar.xz"
step blfs.libXScrnSaver       "x_lib libXScrnSaver-1.2.5.tar.xz"
step blfs.libXt               "x_lib libXt-1.3.1.tar.xz"
step blfs.libXmu              "x_lib libXmu-1.3.1.tar.xz"
step blfs.libXpm              "x_lib libXpm-3.5.19.tar.xz"
step blfs.libXaw              "x_lib libXaw-1.0.16.tar.xz"
step blfs.libXfixes           "x_lib libXfixes-6.0.2.tar.xz"
step blfs.libXcomposite       "x_lib libXcomposite-0.4.7.tar.xz"
step blfs.libXrender          "x_lib libXrender-0.9.12.tar.xz"
step blfs.libXcursor          "x_lib libXcursor-1.2.3.tar.xz"
step blfs.libXdamage          "x_lib libXdamage-1.1.7.tar.xz"
step blfs.libfontenc          "x_lib libfontenc-1.1.9.tar.xz"
step blfs.libXfont2           "x_lib libXfont2-2.0.9.tar.xz"
step blfs.libXft              "x_lib libXft-2.3.9.tar.xz"
step blfs.libXi               "x_lib libXi-1.8.3.tar.xz"
step blfs.libXinerama         "x_lib libXinerama-1.1.6.tar.xz"
step blfs.libXrandr           "x_lib libXrandr-1.5.5.tar.xz"
step blfs.libXres             "x_lib libXres-1.2.3.tar.xz"
step blfs.libXtst             "x_lib libXtst-1.2.5.tar.xz"
step blfs.libXv               "x_lib libXv-1.0.13.tar.xz"
step blfs.libXvMC             "x_lib libXvMC-1.0.15.tar.xz"
step blfs.libXxf86dga         "x_lib libXxf86dga-1.1.7.tar.xz"
step blfs.libXxf86vm          "x_lib libXxf86vm-1.1.7.tar.xz"
step blfs.libpciaccess        "x_lib libpciaccess-0.19.tar.xz"
step blfs.libxkbfile          "x_lib libxkbfile-1.2.0.tar.xz"
step blfs.libxshmfence        "x_lib libxshmfence-1.3.3.tar.xz"
step blfs.libXpresent         "x_lib libXpresent-1.0.2.tar.xz"
ldconfig

# xcb-util and xcb-utilities, in the book's order.
step blfs.xcb-util            "xcb_util xcb-util-0.4.1.tar.xz"
step blfs.xcb-util-image      "xcb_util xcb-util-image-0.4.1.tar.xz"
step blfs.xcb-util-keysyms    "xcb_util xcb-util-keysyms-0.4.1.tar.xz"
step blfs.xcb-util-renderutil "xcb_util xcb-util-renderutil-0.3.10.tar.xz"
step blfs.xcb-util-wm         "xcb_util xcb-util-wm-0.4.2.tar.xz"
step blfs.xcb-util-cursor     "xcb_util xcb-util-cursor-0.1.6.tar.xz"
step blfs.xcb-util-errors     "xcb_util xcb-util-errors-1.0.1.tar.xz"
step blfs.libxcvt b_libxcvt /usr/lib/libxcvt.so
step blfs.cairo   b_cairo   /usr/lib/libcairo.so /usr/lib/pkgconfig/cairo-xlib.pc /usr/lib/pkgconfig/cairo-xcb.pc
step blfs.pango   b_pango   /usr/lib/libpango-1.0.so /usr/lib/libpangocairo-1.0.so
log "batch 20 (X11 libraries) complete"
