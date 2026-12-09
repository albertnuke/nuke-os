#!/bin/bash
# Stage "configure" — LFS 13.1 §8.84-8.85 (strip, clean up) and chapter 9
# (system configuration), plus the Nuke OS identity and security baseline.
# Runs inside the chroot. The config step always re-applies (it is idempotent),
# so edits under configuration/ and security/ take effect on the next build.
source "$(dirname "$0")/../lib/common.sh"
[[ -f /.nukeos-chroot ]] || die "must run inside the chroot"

b_strip() {
  # Strip every ELF object. Each file is rewritten via 'install' (a new inode),
  # which is safe even for binaries in use by this script.
  local f dir tmp
  dir=$(mktemp -d); tmp=$dir/obj      # private scratch dir (not a fixed /tmp path)
  find /usr/lib /usr/libexec /usr/bin /usr/sbin -type f \
       ! -path '/usr/lib/grub/*' ! -path '/usr/lib/modules/*' ! -name '*.dbg' -print0 |
  while IFS= read -r -d '' f; do
    [[ $(head -c4 "$f" 2>/dev/null | od -An -c | tr -d ' ') == 177ELF ]] || continue
    cp -p "$f" "$tmp"
    case $f in *.a) strip --strip-debug "$tmp" 2>/dev/null ;; *) strip --strip-unneeded "$tmp" 2>/dev/null ;; esac \
      && install -o "$(stat -c %u "$f")" -g "$(stat -c %g "$f")" -m "$(stat -c %a "$f")" "$tmp" "$f"
    rm -f "$tmp"
  done
  rm -rf "$dir"
}

b_cleanup() {
  find /tmp -mindepth 1 -delete
  find /usr/lib /usr/libexec -name \*.la -delete
  find /usr -depth -name "$LFS_TGT*" -print0 | xargs -0r rm -rf
  if id tester >/dev/null 2>&1; then userdel -r tester 2>/dev/null || userdel tester; rm -rf /home/tester; fi
  rm -rf /tools
  true
}

b_config() {
  local ver=$NUKE_VERSION_ID codename=$NUKE_VERSION_STAGE today; today=$(date -u +%Y%m%d)   # VERSION
  # 1. Configuration overlay from the project (configuration/rootfs -> /)
  cp -a --no-preserve=ownership "$NUKE_ROOT/configuration/rootfs/." /
  chmod 755 /usr/lib/nukeos/live-setup.sh /usr/lib/systemd/system-generators/nukeos-live-generator
  chmod 755 /usr/sbin/nuke-mkinitramfs /usr/sbin/nuke-mkmicrocode /usr/lib/nukeos/initramfs/init /usr/lib/nukeos/nuke-zram \
    /usr/lib/nukeos/nm-tray-start

  # 2. Identity (os-release(5)); no URLs are claimed for infrastructure that does not exist.
  cat > /usr/lib/os-release << EOF
NAME="Nuke OS"
PRETTY_NAME="Nuke OS $ver $codename"
ID=nukeos
VERSION="$ver $codename"
VERSION_ID=$ver
VERSION_CODENAME=alpha
BUILD_ID=$today
ANSI_COLOR="1;36"
LOGO=nukeos
DOCUMENTATION_URL="file:///usr/share/doc/nukeos/"
EOF
  ln -sf ../usr/lib/os-release /etc/os-release
  cat > /etc/lsb-release << EOF
DISTRIB_ID="Nuke OS"
DISTRIB_RELEASE="$ver"
DISTRIB_CODENAME="alpha"
DISTRIB_DESCRIPTION="Nuke OS $ver $codename"
EOF
  sed "s/@VERSION@/$ver $codename/" "$NUKE_ROOT/branding/boot/issue" > /etc/issue
  chmod 644 /etc/issue
  mkdir -p /usr/share/doc/nukeos
  cp "$NUKE_ROOT"/docs/LIVE.md "$NUKE_ROOT"/docs/GETTING-STARTED.md "$NUKE_ROOT"/SECURITY.md "$NUKE_ROOT"/KNOWN_ISSUES.md /usr/share/doc/nukeos/ 2>/dev/null || true

  # 3. Security baseline (see SECURITY.md)
  install -m644 "$NUKE_ROOT/security/hardening/50-nukeos-hardening.conf" /etc/sysctl.d/50-nukeos-hardening.conf
  install -m600 "$NUKE_ROOT/security/firewall/nftables.conf" /etc/nftables.conf
  sed -i -e 's/^#\?UMASK.*/UMASK\t\t022/' -e 's/^#\?HOME_MODE.*/HOME_MODE\t0700/' /etc/login.defs
  grep -q '^HOME_MODE' /etc/login.defs || echo -e 'HOME_MODE\t0700' >> /etc/login.defs
  sed -i -e 's|^#\?ENV_PATH.*|ENV_PATH\tPATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin|' \
         -e 's|^#\?ENV_SUPATH.*|ENV_SUPATH\tPATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin|' /etc/login.defs
  chmod 0700 /root
  usermod -p '!' root                     # root login stays locked
  : > /etc/securetty                      # no direct root logins on any terminal

  # 3b. Least privilege for network diagnostics: inetutils installs ping, ping6
  #     and traceroute setuid root; they only need raw sockets (CAP_NET_RAW).
  local b
  for b in /usr/bin/ping /usr/bin/ping6 /usr/bin/traceroute; do
    [[ -f $b ]] || continue
    chmod u-s "$b"
    setcap cap_net_raw+ep "$b"
  done
  # 3c. Test suites are not part of the OS (Python's includes throw-away private
  #     keys used as test fixtures).
  rm -rf /usr/lib/python3.*/test /usr/lib/python3.*/idlelib/idle_test

  # 4. Networking and services. DNS: systemd-resolved. Network configuration:
  # NetworkManager when the desktop stage installed it (Wi-Fi, desktop applet),
  # otherwise systemd-networkd (0.1 base).
  ln -sf ../run/systemd/resolve/stub-resolv.conf /etc/resolv.conf
  systemctl enable systemd-resolved systemd-timesyncd nftables nuke-live-setup
  if [[ -f /usr/lib/systemd/system/NetworkManager.service ]]; then
    systemctl disable systemd-networkd.service systemd-networkd.socket systemd-networkd-wait-online.service || true
    systemctl enable NetworkManager
    systemctl disable NetworkManager-wait-online.service || true
  else
    systemctl enable systemd-networkd
    systemctl disable systemd-networkd-wait-online || true
  fi
  # Memory: compressed swap in RAM, and systemd-oomd ending runaway processes
  # under memory pressure before the whole system stalls.
  systemctl enable nuke-zram
  [[ -f /usr/lib/systemd/system/systemd-oomd.service ]] && systemctl enable systemd-oomd
  # pkexec ships without setuid (minimal setuid policy, SECURITY.md): nothing in
  # Nuke OS needs it, administration uses sudo. polkit authentication dialogs
  # use polkit-agent-helper-1, which keeps its setuid bit.
  [[ -f /usr/bin/pkexec ]] && chmod u-s /usr/bin/pkexec
  # Login sessions: LXQt on Wayland only. Plain labwc is a bare compositor (no
  # panel, desktop or menus) and sorted first, so a fresh install's login
  # screen preselected it; LXQt's X11 session needs an X server Nuke OS does
  # not ship.
  rm -f /usr/share/wayland-sessions/labwc.desktop /usr/share/xsessions/lxqt.desktop
  # Monitor settings: LXQt's (libkscreen) cannot drive labwc and only says
  # "use kanshi"; Nuke Displays (batch 92) replaces it in the menu and the
  # configuration center.
  if [[ -f /usr/bin/nuke-displays && -f /usr/share/applications/lxqt-config-monitor.desktop ]]; then
    grep -q '^NoDisplay=true' /usr/share/applications/lxqt-config-monitor.desktop ||
      sed -i '/^\[Desktop Entry\]/a NoDisplay=true' /usr/share/applications/lxqt-config-monitor.desktop
  fi
  rmdir /usr/share/xsessions 2>/dev/null || true
  # Every panel launcher and menu favorite (95-branding's panel.conf) points
  # at an installed application: the panel silently shows nothing for a
  # missing one.
  if [[ -f /etc/xdg/lxqt/panel.conf ]]; then
    local launchers launcher
    launchers=$(require_matches /etc/xdg/lxqt/panel.conf '^(apps\\[0-9]+\\desktop|favorites\\[0-9]+\\desktopFile)=.*')
    for launcher in $launchers; do
      launcher=${launcher#*=}
      [[ -f $launcher ]] || die "panel launcher $launcher missing"
    done
  fi
  # Graphical login when the desktop stage installed SDDM, text console otherwise.
  if [[ -f /usr/lib/systemd/system/sddm.service ]]; then
    systemctl enable sddm
    systemctl set-default graphical.target
  else
    systemctl set-default multi-user.target
  fi

  # Shared caches, regenerated from everything installed. Packages built after
  # the tool that maintains a cache (libfm-qt and kcoreaddons after
  # shared-mime-info, applications after desktop-file-utils) only drop their
  # files in place; without this the image's contents depended on build order.
  command -v update-mime-database >/dev/null && update-mime-database /usr/share/mime
  command -v update-desktop-database >/dev/null && update-desktop-database -q /usr/share/applications
  command -v glib-compile-schemas >/dev/null && glib-compile-schemas /usr/share/glib-2.0/schemas

  # The toolchain stage's autoconf defaults for cross builds: autoconf reads
  # /usr/share/config.site by default, so it would affect software compiled on
  # Nuke OS.
  rm -f /usr/share/config.site

  # 5. Image hygiene: a fresh machine-id is generated on every boot of the image.
  rm -f /etc/machine-id /var/lib/dbus/machine-id
  : > /etc/machine-id
  ln -sf /etc/machine-id /var/lib/dbus/machine-id
  rm -f /root/.bash_history /etc/ssh/ssh_host_* 2>/dev/null || true
  # alsa-ucm-conf used to be unpacked with the tarball's owner (uid/gid 50501,
  # a build-host uid; SENTINEL F14): system data belongs to root.
  [[ ! -d /usr/share/alsa ]] || chown -R root:root /usr/share/alsa
  ldconfig
  echo "nukeos $ver $(date -u +%FT%TZ)" > /etc/nukeos-build
}

step finalize.strip   b_strip
step finalize.cleanup b_cleanup
ckpt_clear finalize.config
step finalize.config  b_config /etc/os-release /etc/nftables.conf /etc/sysctl.d/50-nukeos-hardening.conf
log "system configured"
