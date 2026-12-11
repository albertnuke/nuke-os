#!/bin/bash
# Desktop stage, batch 98 — applications: Flatpak with Flathub, and the
# desktop portals Flatpak apps use (file dialogs, opening links). Runs in the
# chroot.
#   * BLFS 13.1: GnuPG libraries (gpgme), libseccomp, FUSE 3, bubblewrap,
#     xdg-dbus-proxy, json-glib, libarchive, libxmlb, libfyaml, AppStream
#     (with its Qt 6 library, used by Nuke Software), gdk-pixbuf, GStreamer
#     and its base plugins, xdg-desktop-portal and its LXQt backend;
#   * upstream releases: OSTree, Flatpak (sha256 published with the release);
#   * nuke-apps: Flathub preconfigured from a pinned copy of its repository
#     file (no download), the Nuke Software store and the `nuke` command;
#   * nuke-ui: the Nuke design kit, QML module Nuke.Ui (branding/design-kit.md);
#   * the apps on the kit (Qt 6 Quick): nuke-welcome, the first-login window,
#     nuke-weather, nuke-system-monitor, nuke-settings,
#     nuke-calendar, nuke-screenshot (with grim, which takes the picture),
#     nuke-clock, nuke-notes, nuke-update-notifier;
#   * FeatherPad, the text editor (with hunspell, which it needs, and the
#     dictionaries en_CA, en_US and fr_CA), LXImage-Qt, the image viewer, and lxqt-archiver with 7-Zip (zip and 7z files),
#     Qalculate! with libqalculate, the calculator;
#   * nuke-layout: the dock and Files as new accounts get them (/etc/skel).
source "$(dirname "$0")/../lib/common.sh"
source "$NUKE_SCRIPTS/lib/blfs.sh"

b_libgpg-error() {
  unpack libgpg-error-1.61.tar.bz2
  ./configure --prefix=/usr --sysconfdir=/etc --disable-static --disable-doc
  make
  make install
}

b_libassuan() {
  unpack libassuan-3.0.2.tar.bz2
  ./configure --prefix=/usr --disable-static --disable-doc
  make
  make install
}

b_gnupg() {
  # GnuPG itself: gpgme (Flatpak, OSTree) verifies repository signatures, such
  # as Flathub's, by running gpg.
  unpack gnupg-2.5.21.tar.bz2
  mkdir -v nuke-build; cd nuke-build
  ../configure --prefix=/usr --localstatedir=/var --sysconfdir=/etc --disable-doc
  make
  make install
}

b_gpgme() {
  unpack gpgme-2.1.2.tar.bz2
  # (No gpg binary is shipped: Flatpak and OSTree use gpgme's verification
  # through their own keyrings.)
  mkdir -v nuke-build; cd nuke-build
  ../configure --prefix=/usr --disable-static --disable-gpg-test --disable-gpgsm-test
  make
  make install
}

b_libseccomp() {
  unpack libseccomp-2.6.1.tar.gz
  autobuild
  make install
}

b_fuse3() {
  unpack fuse-3.18.2.tar.gz
  # (BLFS: no udev rules or init script from FUSE itself.)
  sed -i '/^udev/,$ s/^/#/' util/meson.build
  meson_build -D examples=false -D tests=false
  ninja install
  # fusermount3 is setuid root by design (unprivileged FUSE mounts; it is on
  # the setuid allowlist, SECURITY.md).
  chmod -v u+s /usr/bin/fusermount3
}

b_bubblewrap() {
  unpack bubblewrap-0.11.2.tar.xz
  # Not setuid: it uses unprivileged user namespaces.
  meson_build -D man=disabled -D tests=false
  ninja install
  [[ ! -u /usr/bin/bwrap ]]
}

b_libarchive() {
  unpack libarchive-3.8.9.tar.xz
  autobuild
  make install
  ln -sfv bsdunzip /usr/bin/unzip
}

b_libfyaml() {
  unpack libfyaml-0.9.6.tar.gz
  autobuild --without-libclang
  make install
}

b_libxslt() {
  unpack libxslt-1.1.45.tar.xz
  autobuild --without-python
  make install
}

b_lxml() {
  unpack lxml-6.1.1.tar.gz
  pip_install
}

b_itstool() {
  # (AppStream translates its metadata with it at build time.)
  unpack itstool-2.0.7.tar.gz
  patch -Np1 -i "$(src itstool-2.0.7-lxml-1.patch)"
  PYTHON=/usr/bin/python3 ./autogen.sh --prefix=/usr
  make
  make install
}

b_appstream() {
  unpack AppStream-1.1.6.tar.xz
  # AppStreamQt (Qt 6) is built: Nuke Software reads the Flathub catalogue
  # through it. No API docs, stemming, GObject introspection or Vala.
  meson_build -D apidocs=false -D docs=false -D bash-completion=false -D stemming=false \
    -D gir=false -D vapi=false -D qt=true -D compose=false -D systemd=true -D man=false
  ninja install
}

b_gdk-pixbuf() {
  unpack gdk-pixbuf-2.44.7.tar.xz
  # PNG and JPEG with gdk-pixbuf's own loaders (the newer glycin loaders need
  # Rust, which is not built). Flatpak validates application icons with it.
  meson_build -D png=enabled -D jpeg=enabled -D gif=disabled -D tiff=disabled \
    -D glycin=disabled -D thumbnailer=disabled -D introspection=disabled -D man=false \
    -D tests=false -D installed_tests=false -D documentation=false
  ninja install
}

b_gstreamer() {
  unpack gstreamer-1.28.6.tar.xz
  meson_build -D gst_debug=false -D examples=disabled -D tests=disabled -D doc=disabled \
    -D introspection=disabled -D benchmarks=disabled -D package-origin="Nuke OS"
  ninja install
}

b_gst-plugins-base() {
  unpack gst-plugins-base-1.28.6.tar.xz
  meson_build -D examples=disabled -D tests=disabled -D doc=disabled -D introspection=disabled \
    -D package-origin="Nuke OS" -D gl=disabled
  ninja install
}

b_libostree() {
  unpack libostree-2026.7.tar.xz
  autobuild --with-curl --without-soup --without-soup3 --with-gpgme --with-libarchive \
    --with-openssl --without-selinux --without-smack --without-avahi --with-libsystemd \
    --without-dracut --without-mkinitcpio --disable-man --disable-gtk-doc
  make install
}

b_pyparsing() {
  # (Flatpak's build generates code with it.)
  unpack pyparsing-3.3.2.tar.gz
  pip_install
}

b_flatpak() {
  unpack flatpak-1.18.6.tar.xz
  # The sandbox tools are the system's own (bubblewrap, xdg-dbus-proxy).
  meson_build -D system_bubblewrap=bwrap -D system_dbus_proxy=xdg-dbus-proxy \
    -D dconf=disabled -D docbook_docs=disabled -D man=disabled -D gtkdoc=disabled -D gir=disabled \
    -D tests=false -D malcontent=disabled -D selinux_module=disabled -D systemd=enabled \
    -D wayland_security_context=enabled -D libzstd=enabled -D xauth=enabled
  ninja install
  flatpak --version
}

b_xdg-desktop-portal() {
  unpack xdg-desktop-portal-1.22.1.tar.xz
  # No location portal (geoclue): Nuke OS does not look up locations.
  meson_build -D tests=disabled -D documentation=disabled -D man-pages=disabled -D geoclue=disabled
  ninja install
}

b_pacman() {
  # Not in BLFS: the package manager of milestone 0.4 (system updates).
  # Packages are zstd-compressed (libarchive must have zstd); downloads run as
  # the unprivileged "alpm" user (pacman 7). The repository configuration and
  # keyring come with the packaging stage (ROADMAP 0.4).
  bsdtar --version | grep -q libzstd
  unpack pacman-7.1.0.tar.xz
  meson_build -D doc=disabled -D doxygen=disabled -D pkg-ext=.pkg.tar.zst \
    -D crypto=openssl -D gpgme=enabled -D curl=enabled -D file-seccomp=enabled \
    -D scriptlet-shell=/usr/bin/bash -D ldconfig=/usr/sbin/ldconfig
  ninja install
  getent passwd alpm >/dev/null ||
    useradd --system --user-group --home-dir / --shell /usr/sbin/nologin --comment "pacman download user" alpm
  pacman --version | grep -q 'Pacman v7.1.0'
}

b_nuke-apps() {
  local A=$NUKE_ROOT/applications/software
  # Flathub, from the pinned repository file (its URL and signing key): the
  # system-wide remote here; Nuke Software and `nuke` add the same remote to
  # each user's own installation, where apps install without a password.
  install -v -Dm644 "$(src flathub.flatpakrepo)" /usr/share/nukeos/flathub.flatpakrepo
  flatpak remote-add --system --if-not-exists --from flathub /usr/share/nukeos/flathub.flatpakrepo
  flatpak remotes --system --columns=name,url
  # Portal choice for the LXQt session (file dialogs etc. from LXQt).
  [[ -f /usr/share/xdg-desktop-portal/lxqt-portals.conf ]] ||
    install -v -Dm644 "$A/portals/lxqt-portals.conf" /usr/share/xdg-desktop-portal/lxqt-portals.conf
  # The `nuke` command and the Nuke Software store.
  install -v -m755 "$A/nuke" /usr/bin/nuke
  mkdir -p "$NUKE_STEP_SRC/nuke-software"; cd "$NUKE_STEP_SRC/nuke-software"
  cmake "$A" -G Ninja -D CMAKE_INSTALL_PREFIX=/usr -D CMAKE_BUILD_TYPE=None
  ninja
  ninja install
  [[ -x /usr/bin/nuke-software ]]
}

# nuke_app DIR — build and install applications/DIR, an app on the design kit.
# Its icon is also in the Nuke icon theme (95-branding.sh).
nuke_app() {
  local A=$NUKE_ROOT/applications/$1
  mkdir -p "$NUKE_STEP_SRC/nuke-$1"; cd "$NUKE_STEP_SRC/nuke-$1"
  cmake "$A" -G Ninja -D CMAKE_INSTALL_PREFIX=/usr -D CMAKE_BUILD_TYPE=None
  ninja
  ninja install
  desktop-file-validate "/usr/share/applications/nuke-$1.desktop"
}

b_nuke-ui() {
  # The design kit (applications/nuke-ui): the QML module Nuke.Ui in Qt's own
  # import directory. The gallery (NUKE_UI_GALLERY) is a development tool and
  # is not built.
  local A=$NUKE_ROOT/applications/nuke-ui
  mkdir -p "$NUKE_STEP_SRC/nuke-ui"; cd "$NUKE_STEP_SRC/nuke-ui"
  cmake "$A" -G Ninja -D CMAKE_INSTALL_PREFIX=/usr -D CMAKE_BUILD_TYPE=None \
    -D NUKE_UI_QML_DIR=lib/qt6/qml -D NUKE_UI_GALLERY=OFF
  ninja
  ninja install
  [[ ! -e /usr/bin/nuke-ui-gallery ]]
}

b_nuke-welcome() {
  # The Welcome Center (applications/welcome), started once per user through
  # XDG autostart. Needs Nuke.Ui above at build and run time, like every app
  # below.
  nuke_app welcome
  desktop-file-validate /usr/share/applications/nuke-welcome.desktop /etc/xdg/autostart/nuke-welcome-autostart.desktop
}

b_nuke-weather() { nuke_app weather; }
b_nuke-system-monitor() { nuke_app system-monitor; }
b_nuke-settings() { nuke_app settings; }
b_nuke-calendar() { nuke_app calendar; }
b_nuke-screenshot() { nuke_app screenshot; }
b_nuke-clock() { nuke_app clock; }
b_nuke-notes() { nuke_app notes; }
b_nuke-update-notifier() { nuke_app update-notifier; }

# check_dictionary NAME GOOD BAD — hunspell finds the installed dictionary by its
# name, knows GOOD and reports BAD.
check_dictionary() {
  local out
  out=$(printf '%s\n' "$2" "$3" | hunspell -d "$1" -l)
  [[ $out == "$3" ]] || die "dictionary $1: expected only '$3' as misspelled, got '$out'"
}

b_hunspell-en() {
  # Canadian and American English from SCOWL. The README has the licence.
  local l w=$NUKE_STEP_SRC
  for l in en_CA en_US; do
    rm -rf "$w"; mkdir -p "$w"
    python3 -I -m zipfile -e "$(src hunspell-$l-2026.02.25.zip)" "$w"
    install -vDm644 -t /usr/share/hunspell "$w/$l.aff" "$w/$l.dic"
    install -vDm644 -t /usr/share/licenses/hunspell-en "$w/README_$l.txt"
  done
  check_dictionary en_CA colour color
  check_dictionary en_US color colour
}

b_hunspell-fr() {
  # There is no Canadian French dictionary upstream: fr_CA is the French one
  # ("classique", the variant its authors recommend), as in other distributions.
  unpack hunspell-fr-7.0.tar.gz
  install -vDm644 fr-classique.aff /usr/share/hunspell/fr_CA.aff
  install -vDm644 fr-classique.dic /usr/share/hunspell/fr_CA.dic
  install -vDm644 -t /usr/share/licenses/hunspell-fr README_dict_fr.txt
  check_dictionary fr_CA orthographe ortographe
}

b_featherpad() {
  # The text editor: Nuke OS's colours (patch) and defaults, "Text Editor" in
  # the menu. WITHOUT_X11: the session is Wayland.
  unpack FeatherPad-1.6.4.tar.xz
  patch -Np1 -i "$NUKE_ROOT/packages/patches/FeatherPad-1.6.4-nuke-colours.patch"
  cmake_build -D WITHOUT_X11=ON
  ninja install
  install -vDm644 "$NUKE_ROOT/branding/featherpad/fp.conf" /etc/xdg/featherpad/fp.conf
  [[ -f $(sed -n 's/^dictionaryPath=//p' /etc/xdg/featherpad/fp.conf) ]]
  sed -i -f "$NUKE_ROOT/branding/featherpad/text-editor.sed" /usr/share/applications/featherpad.desktop
  grep -qx 'Name=Text Editor' /usr/share/applications/featherpad.desktop
  desktop-file-validate /usr/share/applications/featherpad.desktop
}

b_lximage-qt() {
  # The image viewer, dark behind the picture. Its "Upload" (Ctrl+U) sends the
  # picture to imgbb.com: taken out of the menu, which also ends the shortcut.
  unpack lximage-qt-2.4.0.tar.xz
  sed -i '/<addaction name="actionUpload"\/>/d' src/mainwindow.ui
  if grep -q 'addaction name="actionUpload"' src/mainwindow.ui; then die "lximage-qt: Upload is still in the menu"; fi
  cmake_build
  ninja install
  install -vDm644 "$NUKE_ROOT/branding/lximage-qt/settings.conf" /etc/xdg/lximage-qt/settings.conf
  sed -i -f "$NUKE_ROOT/branding/lximage-qt/image-viewer.sed" /usr/share/applications/lximage-qt.desktop
  grep -qx 'Name=Image Viewer' /usr/share/applications/lximage-qt.desktop
  desktop-file-validate /usr/share/applications/lximage-qt.desktop
}

b_7zip() {
  # BLFS's recipe, but only the program with every format built in (7zz), and
  # without the RAR code, whose licence restricts use.
  unpack 7zip-26.06.tar.gz
  sed -i 's/-Werror//' CPP/7zip/7zip_gcc.mak
  make -C CPP/7zip/Bundles/Alone2 -f ../../cmpl_gcc.mak DISABLE_RAR=1
  install -vm755 CPP/7zip/Bundles/Alone2/b/g/7zz /usr/bin/7zz
  ln -sfv 7zz /usr/bin/7z   # the name lxqt-archiver looks for
  rm -rf /usr/share/doc/7zip-26.02   # left by 0.3.2 builds before SENTINEL N1
  install -vDm644 DOC/License.txt /usr/share/doc/7zip-26.06/License.txt
  # Read the output once: with pipefail, `7z i | grep -q` can fail on SIGPIPE.
  # The banner, in the first lines, is "7-Zip (z) 26.06 (x64) : Copyright ...".
  local info; info=$(7z i)
  if grep -q ' Rar' <<< "$info"; then die "7-Zip was built with its RAR code"; fi
  head -n 3 <<< "$info" | grep -q '7-Zip.* 26\.06 ' || die "7z i does not report 7-Zip 26.06"
}

b_lxqt-archiver() {
  unpack lxqt-archiver-1.4.0.tar.xz
  cmake_build
  ninja install
  sed -i -f "$NUKE_ROOT/branding/lxqt-archiver/archives.sed" /usr/share/applications/lxqt-archiver.desktop
  grep -qx 'Name=Archives' /usr/share/applications/lxqt-archiver.desktop
  desktop-file-validate /usr/share/applications/lxqt-archiver.desktop
}

b_qalculate-qt() {
  # The calculator. Upstream downloads exchange rates on its own once they are a
  # week old and a currency is used: here it asks first (-1).
  unpack qalculate-qt-5.13.0.tar.gz
  sed -i 's/^\tauto_update_exchange_rates = 7;/\tauto_update_exchange_rates = -1;/' src/qalculateqtsettings.cpp
  grep -q '^.auto_update_exchange_rates = -1;' src/qalculateqtsettings.cpp
  qmake6 PREFIX=/usr qalculate-qt.pro
  make
  make install
  local d=/usr/share/applications/io.github.Qalculate.qalculate-qt.desktop
  sed -i -f "$NUKE_ROOT/branding/qalculate/calculator.sed" $d
  grep -qx 'Name=Calculator' $d
  desktop-file-validate $d
}

b_nuke-layout() {
  # The dock and Files for accounts made from now on; useradd -m (the installer,
  # the live session) copies /etc/skel. Existing accounts keep theirs, unless
  # their user chooses "Reset desktop layout" in Nuke Settings, which copies these
  # files. labwc's files need no copy here: startlxqtwayland makes one at the
  # first login. Last in this batch, so that every app in the dock is installed.
  local K=/etc/skel/.config S=/usr/bin/startlxqtwayland f
  install -vDm644 "$NUKE_ROOT/branding/lxqt/panel-new-accounts.conf" $K/lxqt/panel.conf
  install -vd $K/pcmanfm-qt/lxqt
  sed -f "$NUKE_ROOT/branding/pcmanfm-qt/new-accounts.sed" /etc/xdg/pcmanfm-qt/lxqt/settings.conf > $K/pcmanfm-qt/lxqt/settings.conf
  [[ $(grep -cE '^(BigIconSize=64|SplitterPos=210|FolderViewCellMargins=@Size\(8 6\))$' $K/pcmanfm-qt/lxqt/settings.conf) == 3 ]]
  for f in $(grep -oE '^(apps|favorites)\\[0-9]+\\desktop(File)?=.*' $K/lxqt/panel.conf | cut -d= -f2-); do
    [[ -f $f ]] || die "dock launcher $f missing"
  done
  # The end of a layout reset, before Files starts (see the script).
  [[ -x /usr/lib/nukeos/finish-layout-reset ]]
  grep -q finish-layout-reset $S || sed -i -f "$NUKE_ROOT/branding/lxqt/startlxqtwayland.sed" $S
  [[ $(grep -c '/usr/lib/nukeos/finish-layout-reset' $S) == 1 ]]
  sh -n $S
}

step blfs.libgpg-error          b_libgpg-error          /usr/lib/libgpg-error.so
step blfs.libassuan             b_libassuan             /usr/lib/libassuan.so
step blfs.libgcrypt             "eval unpack libgcrypt-1.12.2.tar.bz2 && autobuild && make install" /usr/lib/libgcrypt.so
step blfs.libksba               "eval unpack libksba-1.8.0.tar.bz2 && autobuild && make install" /usr/lib/libksba.so
step blfs.npth                  "eval unpack npth-1.8.tar.bz2 && autobuild && make install" /usr/lib/libnpth.so
step blfs.gnupg                 b_gnupg                 /usr/bin/gpg
step blfs.gpgme                 b_gpgme                 /usr/lib/libgpgme.so
step blfs.libseccomp            b_libseccomp            /usr/lib/libseccomp.so
step blfs.fuse3                 b_fuse3                 /usr/lib/libfuse3.so /usr/bin/fusermount3
step blfs.bubblewrap            b_bubblewrap            /usr/bin/bwrap
step blfs.xdg-dbus-proxy        "mb xdg-dbus-proxy-0.1.8.tar.xz -D man=disabled" /usr/bin/xdg-dbus-proxy
step blfs.json-glib             "mb json-glib-1.10.8.tar.xz -D introspection=disabled -D documentation=disabled -D man=false -D tests=false" /usr/lib/libjson-glib-1.0.so
step blfs.libarchive            b_libarchive            /usr/lib/libarchive.so
step blfs.libxmlb               "mb libxmlb-0.3.29.tar.xz -D gtkdoc=false -D introspection=false -D tests=false" /usr/lib/libxmlb.so
step blfs.libfyaml              b_libfyaml              /usr/lib/libfyaml.so
step blfs.libxslt               b_libxslt               /usr/lib/libxslt.so
step blfs.lxml                  b_lxml
step blfs.itstool               b_itstool               /usr/bin/itstool
step blfs.appstream             b_appstream             /usr/lib/libappstream.so /usr/lib/libAppStreamQt.so
step blfs.gdk-pixbuf            b_gdk-pixbuf            /usr/lib/libgdk_pixbuf-2.0.so
step blfs.gstreamer             b_gstreamer             /usr/lib/libgstreamer-1.0.so
step blfs.gst-plugins-base      b_gst-plugins-base      /usr/lib/libgstpbutils-1.0.so
step blfs.libostree             b_libostree             /usr/lib/libostree-1.so
step blfs.pyparsing             b_pyparsing
step blfs.flatpak               b_flatpak               /usr/bin/flatpak
step blfs.xdg-desktop-portal    b_xdg-desktop-portal    /usr/libexec/xdg-desktop-portal
step blfs.xdg-desktop-portal-lxqt "cm xdg-desktop-portal-lxqt-1.4.0.tar.xz" /usr/libexec/xdg-desktop-portal-lxqt
step blfs.pacman                b_pacman                /usr/bin/pacman /usr/bin/repo-add /usr/bin/pacman-key /etc/pacman.conf
step blfs.nuke-apps             b_nuke-apps             /usr/bin/nuke /usr/bin/nuke-software
step blfs.nuke-ui               b_nuke-ui               /usr/lib/qt6/qml/Nuke/Ui/qmldir /usr/lib/qt6/qml/Nuke/Ui/libnukeui.so
step blfs.nuke-welcome          b_nuke-welcome          /usr/bin/nuke-welcome /etc/xdg/autostart/nuke-welcome-autostart.desktop
step blfs.nuke-weather          b_nuke-weather          /usr/bin/nuke-weather /usr/share/applications/nuke-weather.desktop /usr/share/icons/hicolor/scalable/apps/nuke-weather.svg
step blfs.nuke-system-monitor  b_nuke-system-monitor   /usr/bin/nuke-system-monitor /usr/share/applications/nuke-system-monitor.desktop
step blfs.nuke-settings        b_nuke-settings         /usr/bin/nuke-settings /usr/share/applications/nuke-settings.desktop /usr/lib/nukeos/finish-layout-reset
step blfs.nuke-calendar        b_nuke-calendar         /usr/bin/nuke-calendar /usr/share/applications/nuke-calendar.desktop
step blfs.grim                  "mb grim-1.5.0.tar.gz -D jpeg=disabled -D man-pages=disabled -D werror=false" /usr/bin/grim
step blfs.nuke-screenshot      b_nuke-screenshot       /usr/bin/nuke-screenshot /usr/share/applications/nuke-screenshot.desktop /usr/share/licenses/nuke-screenshot/LICENSE.ext-foreign-toplevel-list-v1
step blfs.hunspell              "eval unpack hunspell-1.7.6.tar.gz && autobuild && make install" /usr/lib/libhunspell-1.7.so
step blfs.hunspell-en           b_hunspell-en           /usr/share/hunspell/en_CA.aff /usr/share/hunspell/en_CA.dic /usr/share/hunspell/en_US.aff /usr/share/hunspell/en_US.dic /usr/share/licenses/hunspell-en/README_en_CA.txt
step blfs.hunspell-fr           b_hunspell-fr           /usr/share/hunspell/fr_CA.aff /usr/share/hunspell/fr_CA.dic /usr/share/licenses/hunspell-fr/README_dict_fr.txt
step blfs.featherpad            b_featherpad            /usr/bin/featherpad /usr/share/applications/featherpad.desktop /etc/xdg/featherpad/fp.conf
step blfs.lximage-qt            b_lximage-qt            /usr/bin/lximage-qt /usr/share/applications/lximage-qt.desktop /etc/xdg/lximage-qt/settings.conf
step blfs.7zip                  b_7zip                  /usr/bin/7zz /usr/bin/7z
step blfs.lxqt-archiver         b_lxqt-archiver         /usr/bin/lxqt-archiver /usr/share/applications/lxqt-archiver.desktop
step blfs.libqalculate          "eval unpack libqalculate-5.13.2.tar.gz && autobuild && make install" /usr/lib/libqalculate.so
step blfs.qalculate-qt          b_qalculate-qt          /usr/bin/qalculate-qt /usr/share/applications/io.github.Qalculate.qalculate-qt.desktop
step blfs.nuke-clock            b_nuke-clock            /usr/bin/nuke-clock /usr/share/applications/nuke-clock.desktop /usr/share/nukeos/sounds/timer.wav
step blfs.nuke-notes            b_nuke-notes            /usr/bin/nuke-notes /usr/share/applications/nuke-notes.desktop
step blfs.nuke-update-notifier  b_nuke-update-notifier  /usr/bin/nuke-update-notifier /usr/share/applications/nuke-update-notifier.desktop
step blfs.nuke-layout           b_nuke-layout           /etc/skel/.config/lxqt/panel.conf /etc/skel/.config/pcmanfm-qt/lxqt/settings.conf
log "batch 98 (applications) complete"
