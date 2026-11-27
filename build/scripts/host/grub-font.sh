#!/bin/bash
# Install GRUB's unicode.pf2 into the target (root, build VM).
# grub-mkrescue needs it (it renders the Apple EFI boot-picker label). The font
# data is GNU Unifont 18.0.01 (GPG-verified, sources.list). The conversion to
# GRUB's PF2 format uses the build VM's grub-mkfont, because Nuke OS 0.1 does
# not have FreeType yet; from 0.2 GRUB is built with FreeType and the font is
# made natively (KNOWN_ISSUES NUKE-016).
source "$(dirname "$0")/../lib/common.sh"
[[ $EUID -eq 0 ]] || die "run as root on the build VM"
out=$LFS/usr/share/grub/unicode.pf2
src=$NUKE_SOURCES/unifont-18.0.01.pcf.gz
[[ -f $src ]] || die "missing $src (run: make download)"
command -v grub-mkfont >/dev/null || die "grub-mkfont not found on the build VM"
mkdir -p "$(dirname "$out")"
grub-mkfont -o "$out" "$src"
log "installed $(basename "$out") ($(du -h "$out" | cut -f1)) from $(basename "$src")"
