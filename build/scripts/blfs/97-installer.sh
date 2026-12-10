#!/bin/bash
# Desktop stage, batch 97 — the installer ("Nuke Installer": Calamares 3.4)
# and the disk tools it drives. Runs in the chroot.
#   * BLFS 13.1 (popt is built with nmtui in batch 91): rsync (copies the system), dosfstools (EFI system
#     partition), efivar + efibootmgr (UEFI boot entries), ntfs-3g (resizing
#     Windows partitions to install alongside), the KF6 parts kpmcore needs;
#   * upstream releases (signatures checked, packages/sources/sources.list):
#     yaml-cpp, kpmcore (KDE's partitioning library), Calamares, os-prober
#     (lets GRUB offer Windows and other systems), brightnessctl (laptop
#     brightness keys through logind, no setuid helper);
#   * nuke-installer: the Nuke OS configuration and branding, the launcher.
source "$(dirname "$0")/../lib/common.sh"
source "$NUKE_SCRIPTS/lib/blfs.sh"

b_rsync() {
  unpack rsync-3.5.2.tar.gz
  # (No rsync daemon account or configuration: only the client is used.)
  # --disable-idn: rsync 3.5.2 added IDN support that needs libidn2, which
  # Nuke OS does not ship; configure aborts without it.
  ./configure --prefix=/usr --disable-xxhash --disable-idn --without-included-zlib
  make
  make install
}

b_dosfstools() {
  unpack dosfstools-4.2.tar.gz
  ./configure --prefix=/usr --enable-compat-symlinks --mandir=/usr/share/man \
    --docdir=/usr/share/doc/dosfstools-4.2
  make
  make install
}

b_efivar() {
  unpack efivar-39.tar.gz
  patch -Np1 -i "$(src efivar-39-upstream_fixes-1.patch)"
  # HOST_MARCH: efivar builds its code generator with -march=native, which
  # the native-speed cross compiler (xcc) rejects; the generator only runs
  # during the build, so the generic target is enough.
  make ENABLE_DOCS=0 HOST_MARCH=
  make install ENABLE_DOCS=0 HOST_MARCH= LIBDIR=/usr/lib
}

b_efibootmgr() {
  unpack efibootmgr-18.tar.gz
  # EFIDIR: the directory name under EFI/ on the system partition.
  make EFIDIR=nukeos EFI_LOADER=grubx64.efi
  make install EFIDIR=nukeos
}

b_ntfs-3g() {
  unpack ntfs-3g-2026.7.7.tar.gz
  # libgcrypt is not installed: its autoconf macro is missing, and the only
  # user (ntfsdecrypt) is not built. A stub takes the "not found" branch.
  mkdir -p m4
  printf 'dnl Nuke OS: libgcrypt not installed (ntfsdecrypt not built).\nAC_DEFUN([AM_PATH_LIBGCRYPT], [$3])\n' > m4/nuke-libgcrypt.m4
  ./autogen.sh
  ./configure --prefix=/usr --disable-static --with-fuse=internal --disable-crypto \
    --docdir=/usr/share/doc/ntfs-3g-2026.7.7
  make
  make install
  ln -svf ../bin/ntfs-3g /usr/sbin/mount.ntfs
  # ntfs-3g installs itself setuid root for unprivileged mounts; nothing in
  # Nuke OS needs that (udisks/root mounts), so it ships without (SECURITY.md).
  chmod -v u-s /usr/bin/ntfs-3g
}

b_os-prober() {
  unpack os-prober_1.85.tar.xz
  make CC=gcc CFLAGS="$CFLAGS" LDFLAGS="$LDFLAGS"
  install -v -m755 os-prober linux-boot-prober /usr/bin/
  install -v -Dm755 newns /usr/lib/os-prober/newns
  install -v -Dm644 common.sh /usr/share/os-prober/common.sh
  local p
  for p in os-probes os-probes/mounted os-probes/init linux-boot-probes linux-boot-probes/mounted; do
    install -v -d /usr/lib/$p
    cp -rv $p/common/. /usr/lib/$p/
    [[ -d $p/x86 ]] && cp -rv $p/x86/. /usr/lib/$p/     # includes efi/ (Windows Boot Manager)
  done
  chmod -R u=rwX,go=rX /usr/lib/os-probes /usr/lib/linux-boot-probes
  find /usr/lib/os-probes /usr/lib/linux-boot-probes -type f -exec chmod 755 {} +
  [[ -x /usr/lib/os-probes/mounted/efi/20microsoft ]]
  install -v -m755 os-probes/mounted/powerpc/20macosx /usr/lib/os-probes/mounted/
}

b_brightnessctl() {
  unpack brightnessctl-0.5.1.tar.gz
  # (Flags from the environment: on the command line they would replace the
  # Makefile's own CFLAGS += lines.)
  make ENABLE_SYSTEMD=1
  make install ENABLE_SYSTEMD=1 PREFIX=/usr
  [[ ! -u /usr/bin/brightnessctl ]]
}

b_yaml-cpp() {
  # (This release tarball has no top-level directory: extract into one.)
  local d=$NUKE_STEP_SRC/yaml-cpp-0.9.0
  rm -rf "$d"; mkdir -p "$d"
  tar -xf "$(src yaml-cpp-yaml-cpp-0.9.0.tar.gz)" -C "$d" --no-same-owner
  cd "$d"
  cmake_build -D YAML_BUILD_SHARED_LIBS=ON -D YAML_CPP_BUILD_TESTS=OFF -D YAML_CPP_BUILD_TOOLS=OFF
  ninja install
}

b_kpmcore() {
  unpack kpmcore-26.08.3.tar.xz
  cmake_build "${KF6_OPTS[@]}"
  ninja install
}

b_calamares() {
  unpack calamares-3.4.3.tar.gz
  patch -Np1 -i "$NUKE_ROOT/packages/patches/calamares-3.4.3-dark-partition-labels.patch"
  # Widgets interface (no QML pages), no crash reporter. Modules for other
  # distributions' tools and the telemetry module ("tracking") are not built.
  cmake_build -D WITH_QT6=ON -D WITH_QML=OFF -D WITH_PYTHON=ON -D WITH_PYBIND11=ON \
    -D BUILD_CRASH_REPORTING=OFF -D BUILD_SCHEMA_TESTING=OFF -D BUILD_TESTING=OFF \
    -D INSTALL_CONFIG=OFF -D INSTALL_POLKIT=ON -D CMAKE_INSTALL_LIBDIR=lib \
    -D SKIP_MODULES="tracking dracut dracutlukscfg initcpio initcpiocfg initramfs initramfscfg mkinitfs \
openrcdmcryptcfg services-openrc zfs zfshostid plasmalnf netinstall packages packagechooser \
packagechooserq dummycpp dummyprocess dummypython oemid license interactiveterminal notesqml \
finishedq keyboardq localeq summaryq usersq welcomeq"
  ninja install
  ls /usr/lib/calamares/modules/
}

b_nuke-installer() {
  local I=$NUKE_ROOT/branding/installer
  rm -rf /etc/calamares
  install -v -d /etc/calamares/modules /etc/calamares/branding/nuke
  install -v -m644 "$I/settings.conf" /etc/calamares/
  install -v -m644 "$I"/modules/*.conf /etc/calamares/modules/
  install -v -m644 "$I/branding/stylesheet.qss" /etc/calamares/branding/nuke/
  sed -e "s/@VERSION@/$NUKE_VERSION/g" -e "s/@VERSION_ID@/$NUKE_VERSION_ID/g" \
      "$I/branding/branding.desc" > /etc/calamares/branding/nuke/branding.desc
  # Images: the Nuke OS logo and icon, a welcome banner and the slides shown
  # while the system is copied (rendered from branding/installer/*.svg).
  local R=/usr/lib/nukeos/nuke-svg2png s slides
  install -v -m644 /usr/share/icons/hicolor/256x256/apps/nukeos.png /etc/calamares/branding/nuke/logo.png
  install -v -m644 /usr/share/icons/hicolor/64x64/apps/nukeos.png /etc/calamares/branding/nuke/icon.png
  $R /usr/share/nukeos/artwork/nukeos-logo.svg /etc/calamares/branding/nuke/welcome.png 800 194
  for s in "$I"/branding/slide-*.svg; do
    $R "$s" "/etc/calamares/branding/nuke/$(basename "${s%.svg}").png" 960 540
  done
  # Calamares refuses to start when a slide named in branding.desc is missing.
  slides=$(require_matches /etc/calamares/branding/nuke/branding.desc 'slide-[0-9]+\.png')
  for s in $slides; do
    [[ -f /etc/calamares/branding/nuke/$s ]] || die "branding.desc names $s, which was not rendered"
  done
  # Launcher (menu and the live user's desktop), and the post-install steps.
  install -v -m755 "$I/nuke-installer" /usr/bin/nuke-installer
  install -v -m755 "$I/nuke-install-finish" /usr/lib/nukeos/nuke-install-finish
  install -v -m755 "$I/nuke-install-verify" /usr/lib/nukeos/nuke-install-verify
  install -v -m644 "$I/nuke-installer.desktop" /usr/share/applications/
  install -v -m755 "$I/nuke-installer-autostart" /usr/lib/nukeos/nuke-installer-autostart
  install -v -m644 "$I/nuke-installer-autostart.desktop" /etc/xdg/autostart/
  grep -qx 'Exec=/usr/lib/nukeos/nuke-installer-autostart' /etc/xdg/autostart/nuke-installer-autostart.desktop
  ls -la /etc/calamares/branding/nuke/
  QT_QPA_PLATFORM=offscreen calamares --version
}

step blfs.rsync           b_rsync           /usr/bin/rsync
step blfs.dosfstools      b_dosfstools      /usr/sbin/mkfs.fat
step blfs.efivar          b_efivar          /usr/lib/libefivar.so
step blfs.efibootmgr      b_efibootmgr      /usr/sbin/efibootmgr
step blfs.ntfs-3g         b_ntfs-3g         /usr/bin/ntfs-3g /usr/sbin/ntfsresize
step blfs.os-prober       b_os-prober       /usr/bin/os-prober
step blfs.brightnessctl   b_brightnessctl   /usr/bin/brightnessctl
step blfs.yaml-cpp        b_yaml-cpp        /usr/lib/libyaml-cpp.so
step blfs.kcoreaddons     "cm kcoreaddons-6.29.0.tar.xz ${KF6_OPTS[*]}"    /usr/lib/libKF6CoreAddons.so
step blfs.ki18n           "cm ki18n-6.29.0.tar.xz ${KF6_OPTS[*]}"          /usr/lib/libKF6I18n.so
step blfs.kwidgetsaddons  "cm kwidgetsaddons-6.29.0.tar.xz ${KF6_OPTS[*]}" /usr/lib/libKF6WidgetsAddons.so
step blfs.kpmcore         b_kpmcore         /usr/lib/libkpmcore.so
step blfs.calamares       b_calamares       /usr/bin/calamares
step blfs.nuke-installer  b_nuke-installer  /etc/calamares/settings.conf /usr/bin/nuke-installer
log "batch 97 (installer) complete"
