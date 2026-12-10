#!/bin/bash
# Nuke OS desktop-stage library (BLFS packages). Sourced after lib/common.sh by the
# scripts in build/scripts/blfs/, inside the chroot.
#
# * Compiler: with NUKE_XCC=1 (the default for `make desktop`) /tools/xcc/wrap is
#   first in PATH, so gcc/g++/as/ld run natively instead of under Rosetta. The
#   output is the same as the chroot's own GCC (tests/xcc/compare.sh). NUKE_XCC=0
#   builds with the chroot compiler.
# * Flags: every desktop package gets the hardening set used by major
#   distributions (NUKE-005 covers the LFS base, which does not have it yet).
# * No network: meson never downloads subprojects; every source is in
#   packages/sources/sources.list with a checksum.
[[ -z ${ROOTFS:-} ]] || die "lib/blfs.sh is for the chroot"

if [[ ${NUKE_XCC:-0} == 1 ]]; then
  [[ -x /tools/xcc/wrap/gcc ]] || die "NUKE_XCC=1 but /tools/xcc is not mounted"
  export PATH=/tools/xcc/wrap:$PATH
fi
NUKE_CC_DESC="$(gcc --version | head -1) [$(file -b "$(readlink -f "$(command -v gcc)")" | cut -d, -f2 | xargs)]"

source "$NUKE_SCRIPTS/lib/blfs-flags.sh"
export XORG_PREFIX=/usr
export XORG_CONFIG="--prefix=/usr --sysconfdir=/etc --localstatedir=/var --disable-static"
export PKG_CONFIG_PATH=/usr/lib/pkgconfig:/usr/share/pkgconfig
export LC_ALL=C.UTF-8 PYTHONDONTWRITEBYTECODE=1

# t LEVEL CMD... — run a test suite if NUKE_TESTS wants it (critical = quick
# suites, all = every suite). Failures are recorded in the log, not fatal: some
# fail only under Rosetta (NUKE-002).
t() {
  local lvl=$1; shift
  if tests_wanted "$lvl"; then
    echo "=== NUKE TEST: $*"
    if "$@"; then echo "=== NUKE TEST RESULT: PASS"; else echo "=== NUKE TEST RESULT: FAILURES (see above)"; fi
  fi
  return 0
}

# meson_build [OPTIONS...] — BLFS meson recipe with the distribution flags above.
meson_build() {
  mkdir -v nuke-build; cd nuke-build
  meson setup .. --prefix=/usr --buildtype=plain --wrap-mode=nodownload -D b_pie=true "$@"
  ninja
}
# cmake_build [OPTIONS...] — installs without RPATH, unless the caller passes
# its own -D CMAKE_SKIP_INSTALL_RPATH=... (a package whose binaries link a
# private library directory, e.g. lxqt-config).
cmake_build() {
  local rpath=(-D CMAKE_SKIP_INSTALL_RPATH=ON)
  [[ " $* " == *" CMAKE_SKIP_INSTALL_RPATH="* || " $* " == *" -DCMAKE_SKIP_INSTALL_RPATH="* ]] && rpath=()
  mkdir -v nuke-build; cd nuke-build
  cmake .. -G Ninja -D CMAKE_INSTALL_PREFIX=/usr -D CMAKE_BUILD_TYPE=None \
    "${rpath[@]}" "$@"
  ninja
}
# autobuild [CONFIGURE OPTIONS...] — ./configure --prefix=/usr ... && make
autobuild() {
  ./configure --prefix=/usr --sysconfdir=/etc --localstatedir=/var --disable-static "$@"
  make
}
# cm TARBALL [CMAKE OPTIONS...] — the plain "cmake; make; make install" recipe.
cm() { unpack "$1"; shift; cmake_build "$@"; ninja install; }
# mb TARBALL [MESON OPTIONS...] — the plain "meson; ninja; ninja install" recipe.
mb() { unpack "$1"; shift; meson_build "$@"; ninja install; }
# pm TARBALL — the standard Perl module recipe (BLFS "Perl Modules").
pm() { unpack "$1"; perl Makefile.PL; make; t critical make test; make install; }
# BLFS's options for KDE Frameworks 6 packages built for LXQt.
KF6_OPTS=(-D CMAKE_INSTALL_LIBEXECDIR=libexec -D KDE_INSTALL_USE_QT_SYS_PATHS=ON
          -D BUILD_TESTING=OFF -D BUILD_PYTHON_BINDINGS=OFF -W no-author)
# pip_install DIR — BLFS recipe for Python modules (wheel, then install from it).
pip_install() {
  pip3 wheel -w dist --no-build-isolation --no-deps --no-cache-dir "${1:-$PWD}"
  pip3 install --no-index --no-user --find-links dist --no-deps "$(ls dist/*.whl)"
}

# post_install MANIFEST — run by step() after each package: strip its ELF files
# (the base was stripped by finalize.strip, which has already run) and remove
# libtool .la files, as finalize.cleanup does for the base.
post_install() {
  local f dir tmp n=0
  dir=$(mktemp -d); tmp=$dir/obj      # private scratch dir (not a fixed /tmp path)
  while IFS= read -r f; do
    [[ -f $f && ! -L $f ]] || continue
    case $f in
      *.la) rm -f "$f"; continue ;;
      /usr/lib/modules/*|/usr/lib/grub/*) continue ;;
    esac
    [[ $(head -c4 "$f" 2>/dev/null | od -An -c | tr -d ' ') == 177ELF ]] || continue
    cp -p "$f" "$tmp"
    case $f in *.a) strip --strip-debug "$tmp" 2>/dev/null ;; *) strip --strip-unneeded "$tmp" 2>/dev/null ;; esac \
      && install -o "$(stat -c %u "$f")" -g "$(stat -c %g "$f")" -m "$(stat -c %a "$f")" "$tmp" "$f" && n=$((n+1))
    rm -f "$tmp"
  done < "$1"
  rm -rf "$dir"
  sed -i '/\.la$/d' "$1"
  echo "post_install: stripped $n ELF files"
}

log "desktop stage compiler: $NUKE_CC_DESC"
