#!/bin/bash
# Desktop stage, batch 70 — the LXQt 2.4 desktop on Wayland (BLFS 13.1), with
# the KF6 pieces it uses, polkit, UPower and the Breeze icon theme. Runs in the
# chroot. Each b_* function follows the BLFS 13.1 page of that package.
source "$(dirname "$0")/../lib/common.sh"
source "$NUKE_SCRIPTS/lib/blfs.sh"

# (cm, pm and KF6_OPTS come from lib/blfs.sh.)

b_xml-parser() {   # perl XML::Parser (no longer in LFS 13.1; needed by intltool)
  unpack XML-Parser-2.59.tar.gz
  perl Makefile.PL
  make
  t critical make test
  make install
}

b_intltool() {
  unpack intltool-0.51.0.tar.gz
  sed -i 's:\\\${:\\\$\\{:' intltool-update.in
  ./configure --prefix=/usr
  make
  make install
}

b_duktape() {
  unpack duktape-2.7.0.tar.xz
  sed -i 's/-Os/-O2/' Makefile.sharedlibrary
  make -f Makefile.sharedlibrary INSTALL_PREFIX=/usr
  make -f Makefile.sharedlibrary INSTALL_PREFIX=/usr install
}

b_polkit() {
  unpack polkit-127.tar.gz
  getent group polkitd >/dev/null || groupadd -fg 27 polkitd
  id polkitd >/dev/null 2>&1 || useradd -c "PolicyKit Daemon Owner" -d /etc/polkit-1 -u 27 \
    -g polkitd -s /bin/false polkitd
  # Deviation: no man pages (needs libxslt + DocBook), no test suite, no
  # GObject introspection (not built; see glib2 in batch 10).
  meson_build -D man=false -D session_tracking=logind -D tests=false -D introspection=false
  ninja install
}

b_libfm-extra() {
  unpack libfm-1.3.2.tar.xz
  ./configure --prefix=/usr --sysconfdir=/etc --with-extra-only --with-gtk=no --disable-static
  make
  make install
}

b_menu-cache() {
  unpack menu-cache-1.1.1.tar.gz
  # Deviation: BLFS runs autogen.sh, which requires GTK-Doc (and through it
  # DocBook, itstool, libxslt, lxml, Pygments) only for API documentation.
  # configure.ac already disables the docs when GTK-Doc is absent; automake
  # just needs the include file to exist (and to define EXTRA_DIST, which the
  # unused docs Makefile appends to).
  echo 'EXTRA_DIST =' > gtk-doc.make
  autoreconf -fi
  ./configure --prefix=/usr --disable-static
  make
  make install
}

b_lxqt-config() {
  # lxqt-config-appearance and lxqt-config-input link the private
  # liblxqt-config-cursor.so in /usr/lib/lxqt-config; upstream gives both an
  # INSTALL_RPATH to that directory (lxqt-config-appearance/CMakeLists.txt:84,
  # lxqt-config-input/CMakeLists.txt:129), which cmake_build's default
  # CMAKE_SKIP_INSTALL_RPATH=ON dropped: on 0.2.1 both failed to start
  # (NUKE-016). Keep upstream's RPATH here only.
  cm lxqt-config-2.4.0.tar.xz -D WITH_TOUCHPAD=OFF -D CMAKE_SKIP_INSTALL_RPATH=OFF
  local b out
  for b in /usr/bin/lxqt-config-appearance /usr/bin/lxqt-config-input; do
    readelf -d "$b" | grep -E '\((RUNPATH|RPATH)\)' | grep -qF '[/usr/lib/lxqt-config]' ||
      die "$b has no RUNPATH /usr/lib/lxqt-config"
    out=$(ldd "$b")
    [[ $out != *'not found'* ]] || die "$b has unresolved libraries: $(grep 'not found' <<< "$out" | tr -s '\n\t ' ' ')"
  done
}

b_lxqt-session() {
  unpack lxqt-session-2.4.0.tar.xz
  sed -e '/TryExec/s|=|=/usr/bin/|' -i xsession/lxqt.desktop.in
  cmake_build
  ninja install
  # Nuke OS default: the Wayland session runs on labwc. Without a configured
  # compositor startlxqtwayland opens a first-run settings dialog instead of
  # the desktop. (BLFS sets this per user in ~/.config/lxqt/session.conf.)
  sed -i '/^\[General\]/a compositor=labwc' /usr/share/lxqt/session.conf
  grep -n compositor /usr/share/lxqt/session.conf
}

b_pcmanfm-qt() {
  unpack pcmanfm-qt-2.4.0.tar.xz
  # Upstream fix (commit 1e47f660, in 2.4.1): with Qt 6.11.2 and later every
  # desktop went to the first screen on Wayland, so other monitors stayed
  # black (reported on real hardware with two monitors).
  patch -Np1 -i "$NUKE_ROOT/packages/patches/pcmanfm-qt-2.4.0-wayland-desktop-screen.patch"
  cmake_build
  ninja install
  sed -e '/Categories=/s/=/=System;FileTools;/' -e '/Name=/s/=.*/=File Manager PCManFM-Qt'/ \
      -i /usr/share/applications/pcmanfm-qt.desktop
}

b_shared-mime-info() {     # the freedesktop MIME database (file types in the file manager)
  unpack shared-mime-info-2.5.1.tar.gz
  meson_build -D update-mimedb=true -D build-tests=false -D build-spec=false
  ninja install
}
b_desktop-file-utils() {
  unpack desktop-file-utils-0.28.tar.xz
  rm -fv /usr/bin/desktop-file-edit
  meson_build
  ninja install
  install -vdm755 /usr/share/applications
  update-desktop-database /usr/share/applications
}
b_libusb() { unpack libusb-1.0.30.tar.bz2; autobuild; make install; }   # (API docs need doxygen)
b_xdg-user-dirs() { unpack xdg-user-dirs-v0.20.tar.gz; meson_build -D docs=false; ninja install; }
b_libexif() { unpack libexif-0.6.26.tar.bz2; autobuild --with-doc-dir=/usr/share/doc/libexif-0.6.26; make install; }
b_libgudev() { unpack libgudev-238.tar.xz; meson_build; ninja install; }
b_upower() { unpack upower-v1.91.3.tar.bz2; meson_build -D gtk-doc=false -D man=false; ninja install; }

step blfs.perl-class-inspector     "pm Class-Inspector-1.36.tar.gz"
step blfs.perl-file-sharedir-install "pm File-ShareDir-Install-0.14.tar.gz"
step blfs.perl-file-sharedir       "pm File-ShareDir-1.118.tar.gz"
step blfs.xml-parser               b_xml-parser
step blfs.intltool                 b_intltool                /usr/bin/intltoolize
step blfs.lxqt-build-tools         "cm lxqt-build-tools-2.4.0.tar.xz"
step blfs.libqtxdg                 "cm libqtxdg-4.4.0.tar.xz"                /usr/lib/libQt6Xdg.so
step blfs.qtxdg-tools              "cm qtxdg-tools-4.4.0.tar.xz"
step blfs.plasma-wayland-protocols "cm plasma-wayland-protocols-1.21.0.tar.xz"
step blfs.lxqt-kwindowsystem       "cm kwindowsystem-6.29.0.tar.xz ${KF6_OPTS[*]}" /usr/lib/libKF6WindowSystem.so
step blfs.lxqt-layer-shell-qt      "cm layer-shell-qt-6.7.4.tar.xz -W no-author"   /usr/lib/libLayerShellQtInterface.so
step blfs.libdbusmenu-lxqt         "cm libdbusmenu-lxqt-0.4.0.tar.xz -W no-author"
step blfs.duktape                  b_duktape                 /usr/lib/libduktape.so
step blfs.polkit                   b_polkit                  /usr/lib/libpolkit-gobject-1.so /usr/lib/polkit-1/polkitd
step blfs.polkit-qt                "cm polkit-qt-1-0.201.1.tar.xz -D QT_MAJOR_VERSION=6 -W no-author"
step blfs.liblxqt                  "cm liblxqt-2.4.0.tar.xz"                 /usr/lib/liblxqt.so
step blfs.lxqt-globalkeys          "cm lxqt-globalkeys-2.4.0.tar.xz"         /usr/bin/lxqt-globalkeysd
step blfs.lxqt-menu-data           "cm lxqt-menu-data-2.4.0.tar.xz"
step blfs.lxqt-solid               "cm solid-6.29.0.tar.xz ${KF6_OPTS[*]}"   /usr/lib/libKF6Solid.so
step blfs.libfm-extra              b_libfm-extra             /usr/lib/libfm-extra.so
step blfs.menu-cache               b_menu-cache              /usr/lib/libmenu-cache.so
# Deviation: plugins whose libraries are not packaged yet are off: CPU load and
# network monitor (libstatgrab), sensors (lm-sensors), system statistics
# (libsysstat), and volume (PulseAudio/ALSA: returns with the audio batch).
step blfs.lxqt-panel               "cm lxqt-panel-2.4.1.tar.xz -D CPULOAD_PLUGIN=OFF -D NETWORKMONITOR_PLUGIN=OFF -D SENSORS_PLUGIN=OFF -D SYSSTAT_PLUGIN=OFF -D VOLUME_PLUGIN=OFF" /usr/bin/lxqt-panel
step blfs.xdg-user-dirs            b_xdg-user-dirs           /usr/bin/xdg-user-dirs-update
step blfs.lxqt-session             b_lxqt-session            /usr/bin/lxqt-session /usr/bin/startlxqt
step blfs.lxqt-wayland-session     "cm lxqt-wayland-session-0.4.1.tar.xz"    /usr/bin/startlxqtwayland
step blfs.shared-mime-info         b_shared-mime-info        /usr/bin/update-mime-database /usr/share/mime/mime.cache
step blfs.desktop-file-utils       b_desktop-file-utils      /usr/bin/update-desktop-database
step blfs.libexif                  b_libexif                 /usr/lib/libexif.so
step blfs.libfm-qt                 "cm libfm-qt-2.4.0.tar.xz"                /usr/lib/libfm-qt6.so
step blfs.pcmanfm-qt               b_pcmanfm-qt              /usr/bin/pcmanfm-qt
step blfs.qtermwidget              "cm qtermwidget-2.4.0.tar.xz"
step blfs.qterminal                "cm qterminal-2.4.0.tar.xz"               /usr/bin/qterminal
step blfs.lxqt-qtplugin            "cm lxqt-qtplugin-2.4.0.tar.xz"
step blfs.lxqt-notificationd       "cm lxqt-notificationd-2.4.0.tar.xz"      /usr/bin/lxqt-notificationd
step blfs.lxqt-kconfig             "cm kconfig-6.29.0.tar.xz ${KF6_OPTS[*]}" /usr/lib/libKF6ConfigCore.so
step blfs.lxqt-kwayland            "cm kwayland-6.7.4.tar.xz ${KF6_OPTS[*]}"
step blfs.lxqt-libkscreen          "cm libkscreen-6.7.4.tar.xz ${KF6_OPTS[*]}"
# Deviation: no X11 touchpad page (it needs the Xorg server's libinput driver;
# on Wayland the compositor configures touchpads).
step blfs.lxqt-config              b_lxqt-config             /usr/bin/lxqt-config
step blfs.muparser                 "cm muparser-2.3.5.tar.gz"                /usr/lib/libmuparser.so
step blfs.lxqt-runner              "cm lxqt-runner-2.4.0.tar.xz"             /usr/bin/lxqt-runner
step blfs.lxqt-policykit           "cm lxqt-policykit-2.4.0.tar.xz"          /usr/bin/lxqt-policykit-agent
step blfs.lxqt-themes              "cm lxqt-themes-2.4.0.tar.xz"             /usr/share/lxqt/themes
step blfs.breeze-icons             "cm breeze-icons-6.29.0.tar.xz -D BUILD_TESTING=OFF -D WITH_ICON_GENERATION=OFF -W no-author" /usr/share/icons/breeze/index.theme
step blfs.lxqt-kidletime           "cm kidletime-6.29.0.tar.xz ${KF6_OPTS[*]}" /usr/lib/libKF6IdleTime.so
step blfs.libgudev                 b_libgudev                /usr/lib/libgudev-1.0.so
step blfs.libusb                   b_libusb                  /usr/lib/libusb-1.0.so
step blfs.upower                   b_upower                  /usr/lib/libupower-glib.so
step blfs.lxqt-powermanagement     "cm lxqt-powermanagement-2.4.0.tar.xz"    /usr/bin/lxqt-powermanagement
step blfs.lxqt-about               "cm lxqt-about-2.4.0.tar.xz"              /usr/bin/lxqt-about
log "batch 70 (LXQt) complete"
