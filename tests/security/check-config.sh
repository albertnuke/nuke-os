#!/bin/bash
# Static security validation of the built system (runs inside the chroot as root).
# Every check inspects the real files; results go to tests/results/security-static.json.
# Runtime checks (firewall active, sysctls applied, LSMs) are in the boot test.
set -u
R=/nukeos/build/output/security-static.json
pass=0 fail=0; json=()
chk() { # chk NAME DESCRIPTION CMD...
  local n=$1 d=$2; shift 2
  if out=$("$@" 2>&1); then pass=$((pass+1)); st=PASS; else fail=$((fail+1)); st=FAIL; fi
  printf '  %-4s %-28s %s\n' "$st" "$n" "$d"
  [[ $st == FAIL && -n $out ]] && printf '         %s\n' "${out//$'\n'/$'\n'         }" | head -8
  json+=("{\"check\":\"$n\",\"result\":\"$st\"}")
}
echo "Nuke OS static security checks"
chk firewall-syntax  "nftables.conf parses and validates"       nft -c -f /etc/nftables.conf
chk firewall-policy  "input chain policy is drop"               grep -qE 'hook input .*policy drop' /etc/nftables.conf
chk firewall-own-table "reload replaces only inet nuke_filter"  bash -c '! grep -qE "^[[:space:]]*flush ruleset" /etc/nftables.conf && grep -qx "delete table inet nuke_filter" /etc/nftables.conf && ! grep -q "flush ruleset" /usr/lib/systemd/system/nftables.service'
chk firewall-antispoof "loopback anti-spoof matches the source, before conntrack" bash -c 'f=/etc/nftables.conf; a=$(grep -n "iif != \"lo\" ip saddr 127.0.0.0/8 drop" $f | cut -d: -f1); b=$(grep -n "iif != \"lo\" ip6 saddr ::1 drop" $f | cut -d: -f1); c=$(grep -n "ct state established,related accept" $f | head -1 | cut -d: -f1); [[ -n $a && -n $b && -n $c ]] && (( a < c && b < c )) && ! grep -qE "daddr (127\.0\.0\.0/8|::1) drop" $f'
chk firewall-enabled "nftables.service enabled at boot"         test -L /etc/systemd/system/sysinit.target.wants/nftables.service
chk sysctl-file      "hardening sysctl file installed"          test -s /etc/sysctl.d/50-nukeos-hardening.conf
chk sysctl-keys      "every hardening key exists in the kernel" bash -c 'for k in $(grep -oE "^[a-z][a-z0-9_.]+" /etc/sysctl.d/50-nukeos-hardening.conf); do [[ -e /proc/sys/${k//.//} ]] || { echo "unknown: $k"; bad=1; }; done; exit ${bad:-0}'
chk root-locked      "root password is locked"                  bash -c '[[ $(getent shadow root | cut -d: -f2) == !* ]]'
chk no-empty-pw      "no account has an empty password"         bash -c '! getent shadow | awk -F: "\$2==\"\"{print \$1; f=1} END{exit !f}"'
chk uid0-only-root   "root is the only UID 0 account"           bash -c '[[ $(awk -F: "\$3==0" /etc/passwd | cut -d: -f1) == root ]]'
chk shadow-perms     "/etc/shadow is not world/group readable"  bash -c '[[ $(stat -c %a /etc/shadow) =~ ^(600|400|0)$ ]]'
chk sudoers-valid    "sudoers syntax is valid"                  visudo -c -q
chk sudoers-perms    "sudoers.d files are 0440"                 bash -c '! find /etc/sudoers.d -type f ! -perm 0440 | grep .'
chk su-wheel         "su restricted to wheel (pam_wheel)"       grep -q '^auth.*pam_wheel.so' /etc/pam.d/su
chk faillock         "pam_faillock active in system-auth"       grep -q 'pam_faillock.so.*preauth' /etc/pam.d/system-auth
chk pam-other-deny   "unknown PAM services are denied"          grep -q '^auth.*pam_deny.so' /etc/pam.d/other
chk no-sshd          "no SSH server installed"                  bash -c '! command -v sshd'
chk no-listen-units  "no socket units listening on network ports" bash -c '! grep -rlE "^Listen(Stream|Datagram)=[0-9]" /etc/systemd/system /usr/lib/systemd/system 2>/dev/null | xargs -r grep -L "^#" | grep .'
chk home-mode        "new home directories are private (0700)"  grep -qE '^HOME_MODE\s+0700' /etc/login.defs
chk coredump-off     "core dumps are not stored"                grep -q '^Storage=none' /etc/systemd/coredump.conf.d/50-nukeos.conf
chk world-writable   "no world-writable files outside tmp dirs" bash -c '! find / -xdev \( -path /tmp -o -path /var/tmp -o -path /work -o -path /nukeos -o -path /proc -o -path /sys -o -path /dev -o -path /run -o -path /var/cache/rosettad \) -prune -o -type f -perm -0002 -print | grep .'
chk suid-inventory   "setuid/setgid files match the allowlist"  bash -c 'allow="/usr/bin/sudo /usr/bin/su /usr/bin/passwd /usr/bin/chsh /usr/bin/chfn /usr/bin/chage /usr/bin/gpasswd /usr/bin/newgrp /usr/bin/expiry /usr/bin/newuidmap /usr/bin/newgidmap /usr/bin/mount /usr/bin/umount /usr/sbin/unix_chkpwd /usr/libexec/dbus-daemon-launch-helper /usr/lib/polkit-1/polkit-agent-helper-1 /usr/bin/fusermount /usr/bin/fusermount3 /usr/bin/wall /usr/bin/write"; for f in $(find / -xdev \( -path /nukeos -o -path /work -o -path /proc -o -path /sys \) -prune -o -type f \( -perm -4000 -o -perm -2000 \) -print); do [[ " $allow " == *" $f "* ]] || { echo "unexpected: $f"; bad=1; }; done; exit ${bad:-0}'
chk ping-caps        "ping uses CAP_NET_RAW, not setuid"        bash -c 'getcap /usr/bin/ping | grep -q cap_net_raw && [[ ! -u /usr/bin/ping ]]'
chk machine-id-blank "image carries no machine-id"              bash -c '[[ ! -s /etc/machine-id ]]'
chk no-private-keys  "no private keys in the image"             bash -c '! find / -xdev \( -path /nukeos -o -path /work -o -path /proc -o -path /sys \) -prune -o -type f \( -name "*.pem" -o -name "*.key" \) -print 2>/dev/null | xargs -r grep -l "PRIVATE KEY" 2>/dev/null | grep .'
chk no-usr-etc       "no configuration under /usr/etc (unread)"  bash -c '! find /usr/etc -mindepth 1 2>/dev/null | grep .'
echo "  ----"
echo "  $pass passed, $fail failed"
printf '{"suite":"security-static","passed":%d,"failed":%d,"checks":[%s]}\n' $pass $fail "$(IFS=,; echo "${json[*]}")" > "$R"
(( fail == 0 ))
