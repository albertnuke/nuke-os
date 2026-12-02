#!/bin/bash
# Stage "iso" — assemble build/output/NukeOS-x86_64.iso inside the chroot.
#   rootfs.sfs : SquashFS (zstd) of the configured system, read-only lower layer
#   initrd.img : nuke-mkinitramfs output (live boot logic)
#   microcode.img : early CPU microcode (nuke-mkmicrocode), loaded before it
#   GRUB 2.14  : hybrid image — BIOS (El Torito + MBR), UEFI x86_64 and IA32
source "$(dirname "$0")/../lib/common.sh"
source "$(dirname "$0")/../lib/iso-size.sh"
[[ -f /.nukeos-chroot ]] || die "must run inside the chroot"
KVER=6.18.66-nukeos
VERSION="$NUKE_VERSION"           # from the project VERSION file
LABEL=NUKEOS_01
ISO=$NUKE_BUILD/output/NukeOS-x86_64.iso
STAGE=$NUKE_WORK/iso

b_iso() {
  [[ -f /boot/vmlinuz-$KVER ]] || die "kernel missing — run: make kernel"
  rm -rf "$STAGE"; mkdir -p "$STAGE"/{boot/grub,nukeos}
  # The SquashFS image is reused while no build/configure/kernel step has
  # completed since it was made (set NUKE_REBUILD_SFS=1 to force a rebuild).
  local cache=$NUKE_WORK/iso-cache t0=$SECONDS newer
  mkdir -p "$cache"
  newer=""
  # (-print -quit, not "| head -1": with pipefail, head closing the pipe early
  # kills find with SIGPIPE once several checkpoints are newer.)
  [[ -f $cache/rootfs.sfs ]] && newer=$(find "$NUKE_CKPT" -name '*.done' ! -name 'iso.*' -newer "$cache/rootfs.sfs" -print -quit)
  if [[ ! -f $cache/rootfs.sfs || -n $newer || ${NUKE_REBUILD_SFS:-0} == 1 ]]; then
    rm -f "$cache/rootfs.sfs"
    # Everything that belongs to the build environment, not the OS, is excluded.
    mksquashfs / "$cache/rootfs.sfs" -noappend -one-file-system -xattrs \
      -comp zstd -Xcompression-level 19 -b 1M -processors "$NUKE_JOBS" -no-progress \
      -wildcards -e 'work' 'nukeos' 'tools' '.nukeos-*' 'tmp/*' 'var/tmp/*' \
         'var/log/*' 'var/cache/*' 'root/.*' 'proc/*' 'sys/*' 'dev/*' 'run/*'
    echo "squashfs built in $((SECONDS - t0))s"
  else
    echo "reusing $cache/rootfs.sfs (system unchanged since it was built)"
  fi
  ln "$cache/rootfs.sfs" "$STAGE/nukeos/rootfs.sfs" 2>/dev/null || cp "$cache/rootfs.sfs" "$STAGE/nukeos/rootfs.sfs"
  ( cd "$STAGE/nukeos" && sha256sum rootfs.sfs > rootfs.sfs.sha256 )
  printf 'Nuke OS %s\nkernel %s\nbuilt %s\n' "$VERSION" "$KVER" "$(date -u +%FT%TZ)" > "$STAGE/nukeos/VERSION"
  install -m644 /boot/vmlinuz-$KVER "$STAGE/boot/vmlinuz"
  nuke-mkinitramfs "$KVER" "$STAGE/boot/initrd.img"
  # Early CPU microcode (desktop stage: Intel's from batch 93, AMD's from
  # linux-firmware). GRUB loads it in front of the initramfs.
  if [[ -d /usr/lib/firmware/intel-ucode || -d /usr/lib/firmware/amd-ucode ]]; then
    nuke-mkmicrocode "$STAGE/boot/microcode.img"
  fi
  sed -e "s/@VERSION@/$VERSION/g" -e "s/@LABEL@/$LABEL/g" \
    "$NUKE_ROOT/branding/boot/grub.cfg" > "$STAGE/boot/grub/grub.cfg"
  # Graphical menu theme (desktop stage: 95-branding.sh renders it, grub-font.sh
  # converts its fonts). Without it the menu stays in text mode.
  if [[ -f /usr/share/nukeos/grub-theme/theme.txt ]]; then
    mkdir -p "$STAGE/boot/grub/themes"
    cp -a /usr/share/nukeos/grub-theme "$STAGE/boot/grub/themes/nuke"
    sed -i "s/@VERSION@/$VERSION/g" "$STAGE/boot/grub/themes/nuke/theme.txt"
  fi
  mkdir -p "$(dirname "$ISO")"
  rm -f "$ISO"
  # (--fonts=/--themes=: no extra GRUB-provided fonts or themes; the Nuke theme
  # and its fonts are in /boot/grub/themes/nuke.)
  grub-mkrescue --compress=xz --fonts= --themes= --locales= -o "$ISO" "$STAGE" -- -volid "$LABEL" \
    -publisher "Nuke OS project" -application_id "Nuke OS $VERSION live medium"
  if ! iso_size_gate "$ISO"; then
    local rejection="ISO size gate failed for $ISO"
    if [[ -f $ISO ]]; then
      if mv -fT "$ISO" "$ISO.OVERSIZE"; then
        rejection="ISO size gate failed. Rejected image moved to $ISO.OVERSIZE"
      else
        rejection="ISO size gate failed. Could not move rejected image to $ISO.OVERSIZE"
      fi
    fi
    rm -f "$(dirname "$ISO")/SHA256SUMS" || die "$rejection. Could not remove stale SHA256SUMS"
    die "$rejection"
  fi
  ( cd "$(dirname "$ISO")" && sha256sum "$(basename "$ISO")" > SHA256SUMS )
  xorriso -indev "$ISO" -report_el_torito plain 2>&1 | tee "$NUKE_BUILD/output/iso-boot-report.txt"
  ls -l "$ISO"
  rm -rf "$STAGE"
}

ckpt_clear iso.image
step iso.image b_iso
log "ISO ready: ${ISO#$NUKE_ROOT/}"
