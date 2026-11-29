#!/bin/bash
# Desktop stage, batch 93 — device firmware: linux-firmware 20261124 from
# kernel.org (not a BLFS package; BLFS describes fetching firmware by hand).
# Runs in the chroot.
#
# Every file in linux-firmware is redistributable under the terms listed in its
# WHENCE file (installed to /usr/share/licenses/linux-firmware/). Files are
# installed zstd-compressed, which the kernel loads directly
# (CONFIG_FW_LOADER_COMPRESS_ZSTD, required by kernel/config/required.list).
source "$(dirname "$0")/../lib/common.sh"
source "$NUKE_SCRIPTS/lib/blfs.sh"

b_linux-firmware() {
  unpack linux-firmware-20261124.tar.xz
  # (Without GNU parallel the files are compressed one at a time; "make dedup"
  # needs rdfind, which is not installed: duplicates stay as separate files.)
  # copy-firmware.sh cannot install over its own earlier output (it nests the
  # symlinks), so a re-run starts from an empty tree. regulatory.db* belongs to
  # wireless-regdb (batch 91) and stays.
  find /usr/lib/firmware -mindepth 1 -maxdepth 1 ! -name 'regulatory.db*' -exec rm -rf {} +
  make DESTDIR= FIRMWAREDIR=/usr/lib/firmware install-zst
  install -v -Dm644 -t /usr/share/licenses/linux-firmware WHENCE LICENSES/*
  # Not installed: firmware for hardware that never appears in an x86_64 PC
  # (about 460 MB): Qualcomm SoC/Adreno/DSP blobs for ARM phones and laptops
  # (qcom/; PC Qualcomm Wi-Fi and Bluetooth use ath1xk/ and qca/, which stay),
  # datacenter switches and NICs (mellanox/, mrvl/prestera/, netronome/),
  # Marvell Octeon crypto (mrvl/cpt0*), NXP ARM networking (dpaa2/).
  rm -rf /usr/lib/firmware/{qcom,mellanox,netronome,dpaa2} /usr/lib/firmware/mrvl/{prestera,cpt0*}
  find /usr/lib/firmware -xtype l -print -delete      # links into the removed trees (a300_*)
  [[ -z $(find /usr/lib/firmware -xtype l) ]]
  du -sh /usr/lib/firmware
  find /usr/lib/firmware -name '*.zst' | wc -l
}

step blfs.linux-firmware b_linux-firmware /usr/lib/firmware/i915/adlp_dmc.bin.zst /usr/share/licenses/linux-firmware/WHENCE
log "batch 93 (firmware) complete"
