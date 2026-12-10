#!/bin/bash
# Desktop stage, batch 90 — sound: ALSA, PipeWire + WirePlumber (with PulseAudio
# and Bluetooth audio support), the LXQt mixer (BLFS 13.1). Runs in the chroot.
source "$(dirname "$0")/../lib/common.sh"
source "$NUKE_SCRIPTS/lib/blfs.sh"

b_alsa-lib() {
  unpack alsa-lib-1.2.16.1.tar.bz2
  autobuild                    # (the doxygen API documentation is not built)
  make install
  # UCM profiles: needed by modern laptop sound hardware (SOF, USB headsets).
  tar -C /usr/share/alsa --strip-components=1 --no-same-owner -xf "$(src alsa-ucm-conf-1.2.16.1.tar.bz2)"
}

b_alsa-utils() {
  unpack alsa-utils-1.2.16.tar.bz2
  ./configure --disable-alsaconf --disable-bat --disable-xmlto --with-curses=ncursesw
  make
  make install
  # (The book's "alsactl init/store" needs sound hardware; the system has none here.)
}

b_lua() {
  unpack lua-5.4.8.tar.gz
  cat > lua.pc <<'EOF'
V=5.4
R=5.4.8
prefix=/usr
INSTALL_BIN=${prefix}/bin
INSTALL_INC=${prefix}/include
INSTALL_LIB=${prefix}/lib
INSTALL_MAN=${prefix}/share/man/man1
INSTALL_LMOD=${prefix}/share/lua/${V}
INSTALL_CMOD=${prefix}/lib/lua/${V}
exec_prefix=${prefix}
libdir=${exec_prefix}/lib
includedir=${prefix}/include

Name: Lua
Description: An Extensible Extension Language
Version: ${R}
Requires:
Libs: -L${libdir} -llua -lm -ldl
Cflags: -I${includedir}
EOF
  patch -Np1 -i "$(src lua-5.4.8-shared_library-1.patch)"
  make linux MYCFLAGS="$CFLAGS" MYLDFLAGS="$LDFLAGS"
  make INSTALL_TOP=/usr INSTALL_DATA="cp -d" INSTALL_MAN=/usr/share/man/man1 \
       TO_LIB="liblua.so liblua.so.5.4 liblua.so.5.4.8" install
  install -v -m644 -D lua.pc /usr/lib/pkgconfig/lua.pc
}

b_sbc() {
  unpack sbc-2.2.tar.xz
  ./configure --prefix=/usr --disable-static --disable-tester
  make
  make install
}

b_libsndfile() {
  unpack libsndfile-1.2.2.tar.xz
  sed -i '/typedef enum/,/bool ;/d' src/ALAC/alac_{en,de}coder.c    # (BLFS: C23 bool)
  autobuild --docdir=/usr/share/doc/libsndfile-1.2.2
  make install
}

b_pulseaudio() {
  unpack pulseaudio-17.0.tar.xz
  # Deviation: client library and tools only. PipeWire is the sound server
  # (pipewire-pulse speaks the PulseAudio protocol), so no PulseAudio daemon.
  meson_build -D daemon=false -D database=gdbm -D doxygen=false -D bluez5=disabled \
    -D tests=false -D man=false
  ninja install
  [[ -f /etc/pulse/client.conf ]] && sed -e '$a autospawn = no' -i /etc/pulse/client.conf
  rm -f /etc/xdg/autostart/pulseaudio.desktop /usr/share/dbus-1/system.d/pulseaudio-system.conf
}

b_pipewire() {
  unpack pipewire-1.6.8.tar.bz2
  # Bluetooth audio, the ALSA plugin and the systemd user units are required.
  meson_build -D session-managers="[]" -D bluez5=enabled -D pipewire-alsa=enabled \
    -D systemd-user-service=enabled -D man=disabled
  ninja install
}

b_wireplumber() {
  unpack wireplumber-0.5.15.tar.bz2
  meson_build -D system-lua=true -D introspection=disabled -D doc=disabled
  ninja install
  mv -v /usr/share/doc/wireplumber{,-0.5.15} 2>/dev/null || true
  # Every user's session starts the sound server (socket-activated).
  systemctl enable --global pipewire.socket pipewire-pulse.socket wireplumber.service
}

step blfs.alsa-lib       b_alsa-lib       /usr/lib/libasound.so /usr/share/alsa/ucm2
step blfs.alsa-utils     b_alsa-utils     /usr/bin/alsamixer
step blfs.lua            b_lua            /usr/lib/liblua.so /usr/bin/lua
step blfs.sbc            b_sbc            /usr/lib/libsbc.so
step blfs.libsndfile     b_libsndfile     /usr/lib/libsndfile.so
step blfs.pulseaudio     b_pulseaudio     /usr/lib/libpulse.so /usr/bin/pactl
step blfs.pipewire       b_pipewire       /usr/bin/pipewire /usr/bin/pipewire-pulse /usr/lib/spa-0.2/bluez5
step blfs.wireplumber    b_wireplumber    /usr/bin/wireplumber
step blfs.pavucontrol-qt "cm pavucontrol-qt-2.4.0.tar.xz" /usr/bin/pavucontrol-qt
log "batch 90 (audio) complete"
