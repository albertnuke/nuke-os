#!/bin/bash
# Desktop stage, batch 80 — graphical login: SDDM 0.21 (BLFS 13.1). Runs in the
# chroot. Nuke OS has no Xorg server, so SDDM runs its greeter on Wayland, inside
# labwc (configuration/rootfs/etc/sddm.conf.d/ and /usr/share/nukeos/sddm-labwc/).
source "$(dirname "$0")/../lib/common.sh"
source "$NUKE_SCRIPTS/lib/blfs.sh"

b_sddm() {
  unpack sddm-0.21.0.tar.gz
  getent group sddm >/dev/null || groupadd -g 64 sddm
  id sddm >/dev/null 2>&1 || useradd -c "sddm Daemon" -d /var/lib/sddm -u 64 -g sddm -s /bin/false sddm
  # Deviation: no man pages (rst2man/docutils is not in the system).
  cmake_build -D CMAKE_POLICY_VERSION_MINIMUM=3.5 -D RUNTIME_DIR=/run/sddm \
    -D BUILD_MAN_PAGES=OFF -D BUILD_WITH_QT6=ON -D DATA_INSTALL_DIR=/usr/share/sddm \
    -D DBUS_CONFIG_FILENAME=sddm_org.freedesktop.DisplayManager.conf
  ninja install
  install -v -dm755 -o sddm -g sddm /var/lib/sddm
  # PAM configuration exactly as BLFS 13.1.
  cat > /etc/pam.d/sddm <<'EOF'
# Begin /etc/pam.d/sddm
auth     requisite      pam_nologin.so
auth     required       pam_env.so
auth     required       pam_succeed_if.so uid >= 1000 quiet
auth     include        system-auth
account  include        system-account
password include        system-password
session  required       pam_limits.so
session  include        system-session
# End /etc/pam.d/sddm
EOF
  cat > /etc/pam.d/sddm-autologin <<'EOF'
# Begin /etc/pam.d/sddm-autologin
auth     requisite      pam_nologin.so
auth     required       pam_env.so
auth     required       pam_succeed_if.so uid >= 1000 quiet
auth     required       pam_permit.so
account  include        system-account
password required       pam_deny.so
session  required       pam_limits.so
session  include        system-session
# End /etc/pam.d/sddm-autologin
EOF
  cat > /etc/pam.d/sddm-greeter <<'EOF'
# Begin /etc/pam.d/sddm-greeter
auth     required       pam_env.so
auth     required       pam_permit.so
account  required       pam_permit.so
password required       pam_deny.so
session  required       pam_unix.so
-session optional       pam_systemd.so
# End /etc/pam.d/sddm-greeter
EOF
  ls /usr/share/sddm/themes/
}

step blfs.sddm b_sddm /usr/bin/sddm /usr/bin/sddm-greeter-qt6 /usr/lib/systemd/system/sddm.service
log "batch 80 (login) complete"
