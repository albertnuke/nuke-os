#!/bin/bash
# Desktop stage, batch 91 — networking: NetworkManager with Wi-Fi (wpa_supplicant),
# GnuTLS, the wireless regulatory database and the LXQt tray applet (BLFS 13.1,
# plus nm-tray and wireless-regdb from upstream). Runs in the chroot.
# NetworkManager replaces 0.1's systemd-networkd when installed (finalize.sh).
source "$(dirname "$0")/../lib/common.sh"
source "$NUKE_SCRIPTS/lib/blfs.sh"

b_libndp()       { unpack libndp-1.9.tar.gz; autobuild; make install; }
b_libnl()        { unpack libnl-3.12.0.tar.gz; autobuild; make install; }   # (no separate doc tarball)
b_libunistring() { unpack libunistring-1.4.2.tar.xz; autobuild --docdir=/usr/share/doc/libunistring-1.4.2; make install; }

b_nettle() {
  unpack nettle-4.0.tar.gz
  ./configure --prefix=/usr --disable-static
  make
  t critical make check
  make install
  chmod -v 755 /usr/lib/lib{hogweed,nettle}.so
}

b_gnutls() {
  unpack gnutls-3.8.13.tar.xz
  ./configure --prefix=/usr --docdir=/usr/share/doc/gnutls-3.8.13 \
    --with-default-trust-store-pkcs11="pkcs11:" --disable-doc
  make
  make install
}

b_wpa_supplicant() {
  unpack wpa_supplicant-2.12.tar.gz
  cat > wpa_supplicant/.config <<'EOF'
CONFIG_BACKEND=file
CONFIG_CTRL_IFACE=y
CONFIG_DEBUG_FILE=y
CONFIG_DEBUG_SYSLOG=y
CONFIG_DEBUG_SYSLOG_FACILITY=LOG_DAEMON
CONFIG_DRIVER_NL80211=y
CONFIG_DRIVER_WEXT=y
CONFIG_DRIVER_WIRED=y
CONFIG_EAP_GTC=y
CONFIG_EAP_LEAP=y
CONFIG_EAP_MD5=y
CONFIG_EAP_MSCHAPV2=y
CONFIG_EAP_OTP=y
CONFIG_EAP_PEAP=y
CONFIG_EAP_TLS=y
CONFIG_EAP_TTLS=y
CONFIG_IEEE8021X_EAPOL=y
CONFIG_IPV6=y
CONFIG_LIBNL32=y
CONFIG_PEERKEY=y
CONFIG_PKCS12=y
CONFIG_READLINE=y
CONFIG_SMARTCARD=y
CONFIG_WPS=y
CFLAGS += -I/usr/include/libnl3
CONFIG_CTRL_IFACE_DBUS=y
CONFIG_CTRL_IFACE_DBUS_NEW=y
CONFIG_CTRL_IFACE_DBUS_INTRO=y
EOF
  cd wpa_supplicant
  make BINDIR=/usr/sbin LIBDIR=/usr/lib
  install -v -m755 wpa_{cli,passphrase,supplicant} /usr/sbin/
  install -v -m644 systemd/*.service /usr/lib/systemd/system/
  install -v -m644 dbus/fi.w1.wpa_supplicant1.service /usr/share/dbus-1/system-services/
  install -v -d -m755 /etc/dbus-1/system.d
  install -v -m644 dbus/dbus-wpa_supplicant.conf /etc/dbus-1/system.d/wpa_supplicant.conf
}

b_iw() {
  unpack iw-6.17.tar.xz
  sed -i "/INSTALL.*gz/s/.gz//" Makefile
  make
  make install
}

b_wireless-regdb() {
  # Wi-Fi regulatory database (not in BLFS): the kernel loads regulatory.db
  # through the firmware loader and checks its signature (.p7s).
  unpack wireless-regdb-2026.09.03.tar.xz
  install -v -Dm644 -t /usr/lib/firmware regulatory.db regulatory.db.p7s
  install -v -Dm644 LICENSE /usr/share/licenses/wireless-regdb/LICENSE
}

b_networkmanager() {
  unpack NetworkManager-1.58.1.tar.xz
  grep -rl '^#!.*python$' | xargs sed -i '1s/python/&3/'
  # Deviations: GnuTLS for crypto (no NSS), no nmtui (needs newt; nmcli is
  # installed), no GObject introspection/Vala, no libpsl, no teamd.
  meson_build -D libaudit=no -D nmtui=false -D ovs=false -D ppp=false -D nbft=false \
    -D selinux=false -D qt=false -D session_tracking=systemd -D nm_cloud_setup=false \
    -D clat=false -D modem_manager=false -D crypto=gnutls -D introspection=false \
    -D vapi=false -D libpsl=false -D teamdctl=false -D nft=/usr/sbin/nft
  ninja install
  rm -rf /usr/share/doc/NetworkManager-1.58.1
  mv -v /usr/share/doc/NetworkManager{,-1.58.1} 2>/dev/null || true
  # BLFS base configuration; Nuke OS policy lives in conf.d/50-nukeos.conf
  # (configuration overlay).
  install -vdm755 /etc/NetworkManager/conf.d
  printf '[main]\nplugins=keyfile\n' > /etc/NetworkManager/NetworkManager.conf
  printf '[main]\nauth-polkit=true\n' > /etc/NetworkManager/conf.d/polkit.conf
}

b_nm-tray() {
  # Not in BLFS: the network applet LXQt recommends (Qt 6, NetworkManagerQt).
  cm nm-tray-0.5.1.tar.gz -D WITH_MODEMMANAGER_SUPPORT=OFF
}

step blfs.libndp            b_libndp            /usr/lib/libndp.so
step blfs.libnl             b_libnl             /usr/lib/libnl-3.so
step blfs.nettle            b_nettle            /usr/lib/libnettle.so
step blfs.libunistring      b_libunistring      /usr/lib/libunistring.so
step blfs.gnutls            b_gnutls            /usr/lib/libgnutls.so
step blfs.wpa_supplicant    b_wpa_supplicant    /usr/sbin/wpa_supplicant
step blfs.iw                b_iw                /usr/sbin/iw
step blfs.wireless-regdb    b_wireless-regdb    /usr/lib/firmware/regulatory.db
step blfs.networkmanager    b_networkmanager    /usr/sbin/NetworkManager /usr/bin/nmcli
step blfs.networkmanager-qt "cm networkmanager-qt-6.29.0.tar.xz ${KF6_OPTS[*]}" /usr/lib/libKF6NetworkManagerQt.so
step blfs.nm-tray           b_nm-tray           /usr/bin/nm-tray
log "batch 91 (network) complete"
