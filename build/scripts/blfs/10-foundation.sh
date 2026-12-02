#!/bin/bash
# Desktop stage, batch 10 — foundation libraries (BLFS 13.1). Runs in the chroot.
# Each b_* function follows the BLFS 13.1 page of that package; deviations are
# commented. Order follows the dependencies.
source "$(dirname "$0")/../lib/common.sh"
source "$NUKE_SCRIPTS/lib/blfs.sh"

b_libtasn1() {
  unpack libtasn1-4.21.0.tar.gz
  autobuild
  t critical make check
  make install
}

b_p11-kit() {
  unpack p11-kit-0.26.5.tar.xz
  # BLFS: let trust-extract-compat call make-ca, which owns the trust stores.
  sed '20,$ d' -i trust/trust-extract-compat
  cat >> trust/trust-extract-compat <<'EOF'
# Copy existing anchor modifications to /etc/ssl/local
/usr/libexec/make-ca/copy-trust-modifications
# Update trust stores
/usr/sbin/make-ca -r
EOF
  meson_build -D trust_paths=/etc/pki/anchors
  ninja install
  ln -sfv /usr/libexec/p11-kit/trust-extract-compat /usr/bin/update-ca-certificates
  ln -sfv ./pkcs11/p11-kit-trust.so /usr/lib/libnssckbi.so
}

b_make-ca() {
  unpack make-ca-1.16.1.tar.gz
  sed '/mktemp/s/-t //' -i make-ca
  make install
  install -vdm755 /etc/ssl/local
  # Deviation: BLFS runs "make-ca -g", which downloads the newest certdata.txt.
  # Nuke OS uses the copy pinned in sources.list (NSS 3.126), so the build is
  # offline and verified. The update-pki.timer (periodic downloads from Mozilla)
  # is not enabled; CA updates ship as package updates (0.4).
  /usr/sbin/make-ca -C "$(src certdata.txt)"
  test -s /etc/pki/tls/certs/ca-bundle.crt
  ls /etc/ssl/certs | wc -l
}

b_icu() {
  unpack icu4c-78.3-sources.tgz
  cd source
  ./configure --prefix=/usr
  make
  t all make check
  make install
}

b_libxml2() {
  unpack libxml2-2.15.3.tar.xz
  sed -i "/'git'/,+3d" meson.build
  meson_build -D history=enabled -D icu=enabled
  t all ninja test
  ninja install
  sed "s/--static/--shared/" -i /usr/bin/xml2-config
}

b_curl() {
  unpack curl-8.23.0.tar.xz
  # Deviation: --without-libpsl until libpsl is packaged (cookie domain checks
  # fall back to curl's built-in rules).
  ./configure --prefix=/usr --disable-static --with-openssl --without-libpsl \
    --with-ca-path=/etc/ssl/certs
  make
  make install
}

b_libpng() {
  unpack libpng-1.6.58.tar.xz
  zcat "$(src libpng-1.6.58-apng.patch.gz)" | patch -p1
  autobuild
  t critical make check
  make install
}

b_freetype2() {
  unpack freetype-2.14.3.tar.xz
  sed -ri "s:.*(AUX_MODULES.*valid):\1:" modules.cfg
  sed -r "s:.*(#.*SUBPIXEL_RENDERING) .*:\1:" -i include/freetype/config/ftoption.h
  # HarfBuzz is loaded at run time (built later in this batch): no rebuild cycle.
  ./configure --prefix=/usr --disable-static --enable-freetype-config --with-harfbuzz=dynamic
  make
  make install
}

b_fontconfig() {
  unpack fontconfig-2.18.3.tar.xz
  ./configure --prefix=/usr --sysconfdir=/etc --localstatedir=/var --disable-docs \
    --docdir=/usr/share/doc/fontconfig-2.18.3
  make
  make install
}

b_glib2() {
  unpack glib-2.88.3.tar.xz
  patch -Np1 -i "$(src glib-skip_warnings-1.patch)"
  # CVE-2026-58016 fix from upstream (packages/patches/glib-2.88.3/README.md).
  local p
  for p in "$NUKE_ROOT"/packages/patches/glib-2.88.3/*.patch; do
    echo "applying ${p##*/}"; patch -Np1 -i "$p"
  done
  # Deviation: no GObject introspection yet (nothing in 0.2's LXQt stack needs
  # it) and no man pages (rst2man is not in the base system).
  meson_build -D introspection=disabled -D glib_debug=disabled -D man-pages=disabled \
    -D sysprof=disabled
  ninja install
}

b_fribidi() {
  unpack fribidi-1.0.16.tar.xz
  meson_build -D docs=false
  t critical ninja test
  ninja install
}

b_pixman() {
  unpack pixman-0.46.4.tar.gz
  meson_build
  t all ninja test
  ninja install
}

b_harfbuzz() {
  unpack harfbuzz-14.3.1.tar.xz
  # Deviation: without graphite2 for now (needed only for Graphite smart fonts).
  # Cairo is built later (batch 20); hb-view and libharfbuzz-cairo are not
  # needed, so the option is pinned instead of depending on build order.
  meson_build -D graphite2=disabled -D tests=disabled -D cairo=disabled
  ninja install
}
# (cairo and Pango are built at the end of batch 20, after the X11 libraries,
# as in BLFS: cairo's X11 backends need them.)

step blfs.libtasn1   b_libtasn1   /usr/lib/libtasn1.so
step blfs.p11-kit    b_p11-kit    /usr/bin/trust /usr/lib/pkcs11/p11-kit-trust.so
step blfs.make-ca    b_make-ca    /usr/sbin/make-ca /etc/pki/tls/certs/ca-bundle.crt
step blfs.icu        b_icu        /usr/lib/libicuuc.so
step blfs.libxml2    b_libxml2    /usr/lib/libxml2.so
step blfs.curl       b_curl       /usr/bin/curl /usr/lib/libcurl.so
step blfs.libpng     b_libpng     /usr/lib/libpng16.so
step blfs.freetype2  b_freetype2  /usr/lib/libfreetype.so
step blfs.fontconfig b_fontconfig /usr/bin/fc-cache /usr/lib/libfontconfig.so
step blfs.glib2      b_glib2      /usr/lib/libglib-2.0.so /usr/lib/libgio-2.0.so
step blfs.fribidi    b_fribidi    /usr/lib/libfribidi.so
step blfs.pixman     b_pixman     /usr/lib/libpixman-1.so
step blfs.harfbuzz   b_harfbuzz   /usr/lib/libharfbuzz.so
log "batch 10 (foundation) complete"
