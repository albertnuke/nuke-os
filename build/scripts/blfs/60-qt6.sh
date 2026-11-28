#!/bin/bash
# Desktop stage, batch 60 — Qt 6 and the build helpers the LXQt/KDE stack needs
# (BLFS 13.1). Runs in the chroot.
source "$(dirname "$0")/../lib/common.sh"
source "$NUKE_SCRIPTS/lib/blfs.sh"

b_nasm() {
  unpack nasm-3.02.tar.xz
  autobuild            # (the book's separate HTML/PDF documentation is not installed)
  make install
}

b_libjpeg() {
  unpack libjpeg-turbo-3.2.0.tar.gz
  cmake_build -D ENABLE_STATIC=FALSE -D CMAKE_INSTALL_DEFAULT_LIBDIR=lib \
    -D CMAKE_INSTALL_DOCDIR=/usr/share/doc/libjpeg-turbo-3.2.0
  ninja install
}

b_qt6() {
  unpack qt-everywhere-src-6.11.2.tar.xz
  # Deviations from BLFS (which builds every module into /opt/qt6):
  #  * Only the modules the 0.2 desktop uses (and what they depend on):
  #    widgets/GUI/D-Bus/network/SQL (qtbase), QML/Quick (qtdeclarative), the
  #    Wayland platform plugin (qtwayland), SVG, image formats, the linguist
  #    tools and translations, Qt5Compat (qtermwidget, SDDM themes) and
  #    shadertools. Multimedia, WebEngine etc. come with the apps that need them.
  #  * Installed in /usr with a distribution layout (/usr/lib/qt6/...), as Arch
  #    and Fedora do. Libraries in /usr/lib need no ld.so.conf entry, and links
  #    against them resolve the same with the chroot's and the native linker.
  #  * No clang-based qdoc (documentation generator; not needed).
  ./configure -prefix /usr -bindir lib/qt6/bin -libexecdir lib/qt6/libexec \
    -archdatadir lib/qt6 -plugindir lib/qt6/plugins -qmldir lib/qt6/qml \
    -headerdir include/qt6 -datadir share/qt6 -docdir share/doc/qt6 \
    -translationdir share/qt6/translations -examplesdir share/doc/qt6/examples \
    -sysconfdir /etc/xdg -release -dbus-linked -openssl-linked -system-sqlite \
    -nomake examples -nomake tests -no-rpath -no-sbom -journald \
    -submodules qtbase,qtdeclarative,qtwayland,qtsvg,qtimageformats,qttools,qttranslations,qt5compat,qtshadertools \
    -- -D FEATURE_clang=OFF -D FEATURE_qdoc=OFF
  ninja -j 12          # memory: Qt's largest C++ files at 14 jobs approach the VM's 16 GB
  ninja install
  find /usr/lib/qt6 -name \*.prl -exec sed -i -e '/^QMAKE_PRL_BUILD_DIR/d' {} \;
  # Command-line tools under their usual distribution names.
  local t
  for t in qmake qtpaths qmlscene designer linguist lrelease lupdate qdbus qdbusviewer; do
    [[ -x /usr/lib/qt6/bin/$t ]] && ln -sfv ../lib/qt6/bin/$t /usr/bin/$t-qt6
  done
  ln -sfv ../lib/qt6/bin/qmake /usr/bin/qmake6
  ln -sfv ../lib/qt6/bin/qtpaths /usr/bin/qtpaths6
  /usr/lib/qt6/bin/qtpaths --query QT_INSTALL_PLUGINS
  ls /usr/lib/qt6/plugins/platforms/
}

b_extra-cmake-modules() {
  unpack extra-cmake-modules-6.29.0.tar.xz
  sed -i '/"lib64"/s/64//' kde-modules/KDEInstallDirsCommon.cmake
  sed -e '/PACKAGE_INIT/i set(SAVE_PACKAGE_PREFIX_DIR "${PACKAGE_PREFIX_DIR}")' \
      -e '/^include/a set(PACKAGE_PREFIX_DIR "${SAVE_PACKAGE_PREFIX_DIR}")' \
      -i ECMConfig.cmake.in
  cmake_build -D BUILD_WITH_QT6=ON -D DOC_INSTALL_DIR=/usr/share/doc/extra-cmake-modules-6.29.0
  ninja install
}

step blfs.nasm                b_nasm                /usr/bin/nasm
step blfs.libjpeg             b_libjpeg             /usr/lib/libjpeg.so /usr/lib/libturbojpeg.so
step blfs.qt6                 b_qt6                 /usr/lib/libQt6Core.so /usr/lib/libQt6Widgets.so /usr/lib/libQt6Quick.so /usr/lib/libQt6WaylandClient.so /usr/lib/qt6/bin/lrelease
step blfs.extra-cmake-modules b_extra-cmake-modules /usr/share/ECM/cmake/ECMConfig.cmake
log "batch 60 (Qt 6) complete"
