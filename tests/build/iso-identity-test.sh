#!/bin/bash
# The live medium's ISO 9660 volume label and the ISO's file name are written
# in several places; the initramfs finds the medium by the label, so a
# mismatch boots to a "medium not found" shell. This static test checks that
# every place agrees and that the label is a valid ISO 9660 volume id.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."

fail() { printf 'FAIL %s\n' "$*" >&2; exit 1; }

# 1. Volume label: mkiso.sh is the source.
label=$(sed -n 's/^LABEL=\([A-Za-z0-9_]*\)$/\1/p' build/scripts/nuke/mkiso.sh)
[[ -n $label ]] || fail 'no LABEL= line in build/scripts/nuke/mkiso.sh'
# ISO 9660 volume id: at most 32 d-characters (A-Z, 0-9, _).
[[ $label =~ ^[A-Z0-9_]{1,32}$ ]] || fail "label '$label' is not 1-32 ISO 9660 d-characters"
grep -q -- '-volid "$LABEL"' build/scripts/nuke/mkiso.sh || fail 'mkiso.sh does not pass -volid "$LABEL"'
grep -q 's/@LABEL@/$LABEL/g' build/scripts/nuke/mkiso.sh || fail 'mkiso.sh does not substitute @LABEL@ in grub.cfg'

# GRUB passes it to the kernel through the @LABEL@ placeholder only.
n=$(grep -c 'nuke.label=@LABEL@' branding/boot/grub.cfg || true)
(( n >= 1 )) || fail 'branding/boot/grub.cfg never passes nuke.label=@LABEL@'
if grep -n 'nuke.label=' branding/boot/grub.cfg | grep -v 'nuke.label=@LABEL@'; then
  fail 'branding/boot/grub.cfg hardcodes a label'
fi

# The initramfs default (used when nuke.label= is absent) and the smoke tests.
init=configuration/rootfs/usr/lib/nukeos/initramfs/init
grep -qE "^live=0 label=$label " $init || fail "$init default label is not $label"
grep -q "(default $label)" $init || fail "$init usage comment does not name $label"
grep -q -- "-V $label " tests/boot/early-smoke.sh || fail "tests/boot/early-smoke.sh does not build with -V $label"
grep -q "nuke.label=$label " tests/boot/early-smoke-qemu.py || fail "tests/boot/early-smoke-qemu.py does not boot nuke.label=$label"
printf 'PASS volume label %s (%d chars) matches mkiso, grub.cfg, the initramfs and the smoke tests\n' "$label" "${#label}"

# 2. ISO file name: mkiso.sh is the source.
iso=$(sed -n 's|^ISO=\$NUKE_BUILD/output/\(.*\.iso\)$|\1|p' build/scripts/nuke/mkiso.sh)
[[ -n $iso ]] || fail 'no ISO=$NUKE_BUILD/output/<name>.iso line in mkiso.sh'
grep -qx "ISO       := build/output/$iso" Makefile || fail "Makefile ISO is not build/output/$iso"
grep -q "rm -f build/output/$iso build/output/$iso.sha256 " Makefile || fail "make clean-output does not remove $iso and $iso.sha256"
grep -q "ISO = os.path.join(OUT, '$iso')" tools/release-files.py || fail "tools/release-files.py does not use $iso"
grep -q "for f in ('$iso', " tools/release-files.py || fail "tools/release-files.py SHA256SUMS does not list $iso"
for doc in README.md docs/INSTALL.md docs/RELEASE.md; do
  if grep -oE '[A-Za-z0-9_.-]+-x86_64\.iso' "$doc" | grep -vqx "$iso"; then
    fail "$doc names an ISO other than $iso"
  fi
done
printf 'PASS ISO file name %s matches the Makefile, release-files.py and the docs\n' "$iso"
