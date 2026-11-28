#!/bin/bash
# tests/xcc/compare.sh — prove that the native-speed compiler (/tools/xcc, see
# build/scripts/host/xcc.sh) produces exactly what the chroot's own GCC produces.
# Runs inside the chroot with NUKE_XCC=1 (make xcc-check). Exit 0 only if every
# check passes. Results: build/logs/xcc-compare.txt (make xcc-check copies it
# to tests/results/).
set -uo pipefail
N=/usr/bin              # the chroot's GCC 16.2 / binutils 2.47 (x86_64, under Rosetta)
X=/tools/xcc/wrap       # the same versions, running natively (aarch64)
W=/work/xcc-compare
OUT=/nukeos/build/logs/xcc-compare.txt
SRC=/nukeos/build/cache/sources
[[ -x $X/gcc ]] || { echo "xcc not mounted (run: make xcc-check)"; exit 2; }
rm -rf $W; mkdir -p $W; cd $W
exec > >(tee "$OUT") 2>&1
pass=0 fail=0
ok()  { echo "  PASS $1"; pass=$((pass+1)); }
bad() { echo "  FAIL $1"; fail=$((fail+1)); }
same() { # same NAME CMD... — run CMD with each compiler first in PATH; both must
  # succeed and print exactly the same output.
  local name=$1 rn rx; shift
  PATH=$N:/usr/sbin bash -c "$*" > n.out 2>&1; rn=$?
  PATH=$X:$N:/usr/sbin bash -c "$*" > x.out 2>&1; rx=$?
  if (( rn != 0 || rx != 0 )); then
    bad "$name (exit status: native $rn, xcc $rx)"; tail -5 n.out x.out
  elif cmp -s n.out x.out; then ok "$name"
  else bad "$name"; diff n.out x.out | head -20; fi
}
# Differences that are inherent to any cross compiler, removed before comparing:
#  * the "*cross_compile:" spec value (0 vs 1): only changes where the driver
#    looks for start files; the runtime-files check shows both find the same files;
#  * -march=native / -mtune=native: a cross compiler cannot probe its target CPU.
#    (Under Rosetta "native" would describe the emulated CPU, so builds must not
#    use it anyway; with xcc it fails loudly.)
#  * xcc's driver self-spec (configure --with-specs) adds -ffile-prefix-map so
#    header paths are recorded as the chroot GCC records them; printed below.
inherent() { awk 'p {p=0; next} /^\*cross_compile:/ {print; p=1; next}
                  /local_cpu_detect/ {print ""; next}
                  {gsub(/ *-ffile-prefix-map=\/tools\/xcc\/[^ ]*/, ""); sub(/^ +$/, ""); print}' |
             sed -e 's/ generic native$/ generic/'; }
echo "Nuke OS xcc comparison — $(date -u +%FT%TZ)"
echo "native: $($N/gcc --version | head -1) / $($N/ld --version | head -1)"
echo "xcc:    $($X/gcc --version | head -1) / $($X/ld --version | head -1)"
echo "xcc host: $(file -b "$(readlink -f $X/gcc)" | cut -d, -f1-2)"
export -f inherent
echo

echo "Configuration"
same version         'gcc --version | head -1; g++ --version | head -1; ld --version | head -1; as --version | head -1'
same dumpmachine     'gcc -dumpmachine; gcc -dumpversion'
same specs           'gcc -dumpspecs | inherent'
same macros-c        'gcc -dM -E -x c /dev/null | sort; gcc -O2 -dM -E -x c /dev/null | sort'
same macros-c++      'g++ -dM -E -x c++ /dev/null | sort; g++ -O2 -dM -E -x c++ /dev/null | sort'
same target-opts     'gcc -O2 -Q --help=target | inherent'
same optimizer-opts  'gcc -O2 -Q --help=optimizers; gcc -O3 -Q --help=optimizers'
same multilib        'gcc -print-multi-lib; gcc -print-multi-os-directory'
same runtime-files   'for f in crt1.o crti.o crtbeginS.o crtendS.o libgcc.a libgcc_s.so libstdc++.so libc.so; do readlink -f $(gcc -print-file-name=$f); done'
# Header search lists, with every directory resolved to its real path.
# Empty /usr/local/include (native only) and xcc's tool include dir, which holds
# nothing but the link to the chroot's libstdc++ headers, are left out.
same include-dirs    'for l in c c++; do echo | gcc -x $l -E -Wp,-v - 2>&1 | sed -n "/<...> search starts/,/End of/p" | grep "^ " | while read -r d; do [[ $d == /usr/local/include && -z $(ls -A $d 2>/dev/null) ]] && continue; r=$(readlink -f $d); [[ $r == /tools/xcc/x86_64-pc-linux-gnu/include && $(ls -A $r) == c++ ]] && continue; echo $r; done; done'
echo "  (xcc adds: $($X/gcc -### -c -x c /dev/null 2>&1 | grep -m1 cc1 | grep -o -- '-ffile-prefix-map=[^"]*' | tr '\n' ' '))"

echo; echo "Object files (byte for byte)"
tar -xf $SRC/zlib-1.3.2.tar.gz
ZF="-DHAVE_UNISTD_H -DHAVE_STDARG_H -D_LARGEFILE64_SOURCE=1"    # what zlib's configure sets on Linux
cat > t.cc <<'CC'
#include <algorithm>
#include <format>
#include <iostream>
#include <map>
#include <memory>
#include <regex>
#include <stdexcept>
#include <string>
#include <thread>
#include <vector>
struct Shape { virtual ~Shape() = default; virtual double area() const = 0; };
struct Sq : Shape { double s; explicit Sq(double v) : s(v) {} double area() const override { return s * s; } };
int main() {
  std::vector<std::unique_ptr<Shape>> v;
  for (int i = 1; i <= 5; ++i) v.push_back(std::make_unique<Sq>(i));
  std::map<std::string, double> m;
  for (auto &p : v) m[std::format("sq{}", m.size())] = p->area();
  std::regex re("sq([0-9])");
  int hits = 0;
  for (auto &[k, a] : m) if (std::regex_match(k, re)) hits += static_cast<int>(a);
  std::thread t([&] { hits *= 2; }); t.join();
  try { throw std::runtime_error("ok"); } catch (const std::exception &e) { std::cout << e.what() << ' '; }
  std::cout << hits << '\n';
}
CC
for cc in n x; do
  [[ $cc == n ]] && P=$N:/usr/sbin || P=$X:$N:/usr/sbin
  mkdir -p o-$cc
  for f in zlib-1.3.2/*.c; do
    PATH=$P gcc $ZF -O2 -fPIC -c "$f" -o o-$cc/$(basename "$f" .c).o
    PATH=$P gcc $ZF -O2 -g -fPIC -c "$f" -o o-$cc/$(basename "$f" .c).g.o
  done
  PATH=$P g++ -O2 -c t.cc -o o-$cc/t.o
  PATH=$P g++ -O0 -g -c t.cc -o o-$cc/t.g.o
done
n=0 d=0 dg=0
for f in o-n/*.o; do
  b=${f#o-n/}; n=$((n+1))
  cmp -s "$f" "o-x/$b" || { d=$((d+1)); echo "    differs: $b"; }
done
(( d == 0 )) && ok "objects: $n compared (zlib C at -O2 and -O2 -g, C++ at -O2 and -O0 -g), all identical incl. debug info" \
             || bad "objects: $d of $n differ"

echo; echo "Linked output (byte for byte)"
export ZF
same shared-lib  'cd zlib-1.3.2 && gcc $ZF -O2 -fPIC -shared -Wl,-soname,libz.so.1 -o ../libz.so *.c && cd .. && sha256sum libz.so'
same cxx-exe     'g++ -O2 -o t t.cc -pthread && sha256sum t && ./t'
same lto-exe     'g++ -O2 -flto=auto -o tl t.cc && sha256sum tl && ./tl'
same static-exe  'gcc $ZF -O2 -static -o hs zlib-1.3.2/test/example.c -Izlib-1.3.2 zlib-1.3.2/*.c && sha256sum hs && ./hs | tail -1'

echo; echo "A real package (expat: autotools + libtool), installed files compared"
# Built twice in the same directory (paths land in debug info): once with the
# BLFS default CFLAGS (-g -O2), once with the desktop-stage hardening flags.
for flags in default desktop; do
  for cc in n x; do
    [[ $cc == n ]] && P=$N:/usr/sbin || P=$X:$N:/usr/sbin
    rm -rf e; mkdir e; tar -xf $SRC/expat-*.tar.xz -C e
    ( cd e/expat-* &&
      if [[ $flags == desktop ]]; then source /nukeos/build/scripts/lib/blfs-flags.sh; fi &&
      PATH=$P ./configure --prefix=/usr --disable-static > ../cfg.log 2>&1 &&
      PATH=$P make > ../make.log 2>&1 && PATH=$P make DESTDIR=$W/e-$flags-$cc install > ../inst.log 2>&1 ) \
      || { echo "    expat build failed ($flags, $cc)"; tail -5 e/*.log; }
    ( cd e-$flags-$cc 2>/dev/null && find . -type f | sort | xargs sha256sum ) > e-$flags-$cc.sum
  done
  if [[ -s e-$flags-n.sum ]] && cmp -s e-$flags-n.sum e-$flags-x.sum; then
    ok "expat ($flags flags): $(wc -l < e-$flags-n.sum) installed files identical"
  else
    bad "expat ($flags flags): installed files differ"; diff e-$flags-n.sum e-$flags-x.sum | head
    for f in $(diff e-$flags-n.sum e-$flags-x.sum | awk '/^</ {print $3}'); do
      echo "    $f:"; for sec in $(readelf -SW e-$flags-n/$f | sed -n 's/^ *\[ *[0-9]*\] \([^ ]*\).*/\1/p'); do
        objcopy --dump-section $sec=sa e-$flags-n/$f /dev/null 2>/dev/null; objcopy --dump-section $sec=sb e-$flags-x/$f /dev/null 2>/dev/null
        cmp -s sa sb || echo "      section $sec differs"; rm -f sa sb
      done
    done
  fi
done

echo; echo "Speed (zlib, 15 C files at -O2, one at a time; C++ test at -O2)"
for cc in n x; do
  [[ $cc == n ]] && P=$N:/usr/sbin || P=$X:$N:/usr/sbin
  s=$(date +%s.%N)
  for f in zlib-1.3.2/*.c; do PATH=$P gcc $ZF -O2 -fPIC -c "$f" -o /dev/null; done
  m=$(date +%s.%N)
  PATH=$P g++ -O2 -c t.cc -o /dev/null
  e=$(date +%s.%N)
  printf '  %-7s C %6.2fs   C++ %6.2fs\n' $([[ $cc == n ]] && echo native || echo xcc) \
    "$(echo "$m - $s" | bc)" "$(echo "$e - $m" | bc)"
done

echo; echo "RESULT: $pass passed, $fail failed"
cd /; (( fail == 0 )) && rm -rf $W || echo "work tree kept for inspection: $W"
(( fail == 0 ))
