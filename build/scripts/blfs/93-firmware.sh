#!/bin/bash
# Desktop stage, batch 93 — device firmware: linux-firmware 20261124 from
# kernel.org, Intel CPU microcode and Intel Sound Open Firmware (not BLFS
# packages; BLFS's "About Firmware" describes fetching them by hand).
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
  ckpt_clear blfs.intel-microcode; ckpt_clear blfs.sof-firmware   # removed above: reinstall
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

# Intel CPU microcode (BLFS "About Firmware"; Intel's latest release). AMD's is
# part of linux-firmware (amd-ucode/). Both are loaded early, before the kernel
# starts other CPUs, from /boot/microcode.img (nuke-mkmicrocode): many CPU
# errata, stability and security fixes only take effect that way.
b_intel-microcode() {
  unpack intel-microcode-20261110.tar.gz
  rm -rf /usr/lib/firmware/intel-ucode
  install -v -dm755 /usr/lib/firmware/intel-ucode
  install -v -m644 intel-ucode/* /usr/lib/firmware/intel-ucode/
  install -v -Dm644 license /usr/share/licenses/intel-microcode/license
}

# Sound Open Firmware: the audio DSP firmware of most Intel laptops since about
# 2019 (no sound without it). Installed uncompressed, as upstream lays it out
# (sof-ace-tplg is a link), next to linux-firmware's intel/ files.
b_sof-firmware() {
  unpack sof-bin-2026.09.2.tar.gz
  local d
  for d in sof sof-tplg sof-ipc4 sof-ipc4-lib sof-ipc4-tplg sof-ace-tplg; do
    rm -rf "/usr/lib/firmware/intel/$d"
    [[ -e $d || -L $d ]] && cp -a "$d" /usr/lib/firmware/intel/
    [[ -d /usr/lib/firmware/intel/$d && ! -L /usr/lib/firmware/intel/$d ]] &&
      chmod -R u=rwX,go=rX "/usr/lib/firmware/intel/$d"      # the tarball has 775 dirs
  done
  install -v -Dm644 -t /usr/share/licenses/sof-firmware LICENCE.* Notice.*
  ls -la /usr/lib/firmware/intel | grep sof
}

step blfs.linux-firmware b_linux-firmware /usr/lib/firmware/i915/adlp_dmc.bin.zst /usr/share/licenses/linux-firmware/WHENCE
step blfs.intel-microcode b_intel-microcode /usr/lib/firmware/intel-ucode/06-8e-0a
step blfs.sof-firmware    b_sof-firmware    /usr/lib/firmware/intel/sof-ipc4-tplg
log "batch 93 (firmware) complete"
