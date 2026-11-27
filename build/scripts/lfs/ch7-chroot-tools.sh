#!/bin/bash
# Stage "base" part 1 — LFS 13.1 chapter 7 (inside the chroot): directories,
# essential files and the last temporary tools. x86_64 code runs via Rosetta.
source "$(dirname "$0")/../lib/common.sh"
[[ -f /.nukeos-chroot ]] || die "must run inside the chroot (use: make base)"
[[ $(uname -m) == x86_64 ]] || die "chroot reports $(uname -m); x86_64 emulation is not active"

b_dirs() {
  mkdir -pv /{boot,home,mnt,opt,srv}
  mkdir -pv /etc/{opt,sysconfig}
  mkdir -pv /lib/firmware
  mkdir -pv /media/{floppy,cdrom}
  mkdir -pv /usr/{,local/}{include,src}
  mkdir -pv /usr/lib/locale
  mkdir -pv /usr/local/{bin,lib,sbin}
  mkdir -pv /usr/{,local/}share/{color,dict,doc,info,locale,man}
  mkdir -pv /usr/{,local/}share/{misc,terminfo,zoneinfo}
  mkdir -pv /usr/{,local/}share/man/man{1..8}
  mkdir -pv /var/{cache,local,log,mail,opt,spool}
  mkdir -pv /var/lib/{color,misc,locate}
  ln -sfv /run /var/run
  ln -sfv /run/lock /var/lock
  install -dv -m 0750 /root
  install -dv -m 1777 /tmp /var/tmp
}

b_files() {
  ln -sfv /proc/self/mounts /etc/mtab
  cat > /etc/hosts << EOF
127.0.0.1  localhost nukeos
::1        localhost
EOF
  cat > /etc/passwd << "EOF"
root:x:0:0:root:/root:/bin/bash
bin:x:1:1:bin:/dev/null:/usr/bin/false
daemon:x:6:6:Daemon User:/dev/null:/usr/bin/false
messagebus:x:18:18:D-Bus Message Daemon User:/run/dbus:/usr/bin/false
systemd-journal-gateway:x:73:73:systemd Journal Gateway:/:/usr/bin/false
systemd-journal-remote:x:74:74:systemd Journal Remote:/:/usr/bin/false
systemd-journal-upload:x:75:75:systemd Journal Upload:/:/usr/bin/false
systemd-network:x:76:76:systemd Network Management:/:/usr/bin/false
systemd-resolve:x:77:77:systemd Resolver:/:/usr/bin/false
systemd-timesync:x:78:78:systemd Time Synchronization:/:/usr/bin/false
systemd-coredump:x:79:79:systemd Core Dumper:/:/usr/bin/false
uuidd:x:80:80:UUID Generation Daemon User:/dev/null:/usr/bin/false
systemd-oom:x:81:81:systemd Out Of Memory Daemon:/:/usr/bin/false
nobody:x:65534:65534:Unprivileged User:/dev/null:/usr/bin/false
EOF
  cat > /etc/group << "EOF"
root:x:0:
bin:x:1:daemon
sys:x:2:
kmem:x:3:
tape:x:4:
tty:x:5:
daemon:x:6:
floppy:x:7:
disk:x:8:
lp:x:9:
dialout:x:10:
audio:x:11:
video:x:12:
utmp:x:13:
clock:x:14:
cdrom:x:15:
adm:x:16:
messagebus:x:18:
systemd-journal:x:23:
input:x:24:
mail:x:34:
kvm:x:61:
systemd-journal-gateway:x:73:
systemd-journal-remote:x:74:
systemd-journal-upload:x:75:
systemd-network:x:76:
systemd-resolve:x:77:
systemd-timesync:x:78:
systemd-coredump:x:79:
uuidd:x:80:
systemd-oom:x:81:
wheel:x:97:
users:x:999:
nogroup:x:65534:
EOF
  echo "tester:x:101:101::/home/tester:/bin/bash" >> /etc/passwd
  echo "tester:x:101:" >> /etc/group
  install -o tester -d /home/tester
  touch /var/log/{btmp,lastlog,faillog,wtmp}
  chgrp -v utmp /var/log/lastlog
  chmod -v 664  /var/log/lastlog
  chmod -v 600  /var/log/btmp
}

b_gettext() {
  unpack gettext-1.0.tar.xz
  ./configure --disable-shared
  make
  cp -v gettext-tools/src/{msgfmt,msgmerge,xgettext} /usr/bin
}

b_bison() {
  unpack bison-3.8.2.tar.xz
  ./configure --prefix=/usr --docdir=/usr/share/doc/bison-3.8.2
  make; make install
}

b_perl() {
  unpack perl-5.44.0.tar.xz
  sh Configure -des -D prefix=/usr -D vendorprefix=/usr -D useshrplib \
    -D privlib=/usr/lib/perl5/5.44/core_perl -D archlib=/usr/lib/perl5/5.44/core_perl \
    -D sitelib=/usr/lib/perl5/5.44/site_perl -D sitearch=/usr/lib/perl5/5.44/site_perl \
    -D vendorlib=/usr/lib/perl5/5.44/vendor_perl -D vendorarch=/usr/lib/perl5/5.44/vendor_perl
  make; make install
}

b_zlib() {
  unpack zlib-1.3.2.tar.gz
  ./configure --prefix=/usr
  make; make install
  rm -fv /usr/lib/libz.a
}

b_mpdecimal() {
  unpack mpdecimal-4.0.1.tar.gz
  ./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/mpdecimal-4.0.1
  make; make install
}

b_python() {
  unpack Python-3.14.7.tar.xz
  ./configure --prefix=/usr --enable-shared --without-ensurepip --without-static-libpython
  make; make install
}

b_texinfo() {
  unpack texinfo-7.3.tar.xz
  ./configure --prefix=/usr
  make; make install
}

b_util_linux() {
  unpack util-linux-2.42.2.tar.xz
  mkdir -pv /var/lib/hwclock
  ./configure --libdir=/usr/lib --runstatedir=/run --disable-chfn-chsh --disable-login \
    --disable-nologin --disable-su --disable-setpriv --disable-runuser \
    --disable-pylibmount --disable-static --disable-liblastlog2 --without-python \
    ADJTIME_PATH=/var/lib/hwclock/adjtime --docdir=/usr/share/doc/util-linux-2.42.2
  make; make install
}

b_cleanup() {
  rm -rf /usr/share/{info,man,doc}/*
  find /usr/{lib,libexec} -name \*.la -delete
  rm -rf /tools/*          # /tools itself stays as an empty mountpoint-free dir
}

step ch7.dirs       b_dirs       /root /var/tmp
step ch7.files      b_files      /etc/passwd /etc/group
step ch7.gettext    b_gettext    /usr/bin/msgfmt
step ch7.bison      b_bison      /usr/bin/bison
step ch7.perl       b_perl       /usr/bin/perl
step ch7.zlib       b_zlib       /usr/lib/libz.so
step ch7.mpdecimal  b_mpdecimal  /usr/lib/libmpdec.so
step ch7.python     b_python     /usr/bin/python3
step ch7.texinfo    b_texinfo    /usr/bin/makeinfo
step ch7.util-linux b_util_linux /usr/bin/mount
step ch7.cleanup    b_cleanup
log "chapter 7 complete"
