# Nuke OS — top-level build entry point (run on the macOS host).
#
# Every build stage runs inside the isolated Lima VM "nukeos-builder"; the
# target root filesystem lives on that VM's own virtual disk (/mnt/lfs).
# Nothing here partitions, formats or writes to physical host storage.
#
#   make all        vm → check → download → toolchain → base → desktop → kernel → configure → iso → test
#   make status     show checkpoint state
# Stages are resumable: completed steps are skipped while their checkpoint is valid.
# toolchain, base, desktop and kernel first re-verify every source against its
# SHA-256 pin (make verify), and unpack() checks each tarball again before use.

# NUKE_HOST=lima (default): the Lima VM on macOS, as above.
# NUKE_HOST=native: a native x86_64 Linux host (Debian 13). No VM is created;
#   LIMA="<runner> --" must be given: a runner that executes its command as
#   root in a Debian 13 build root where this checkout is at /nukeos (see
#   docs/BUILDING.md). Use NUKE_XCC=0 there: the chroot compiler is native.
NUKE_HOST ?= lima
VM        ?= nukeos-builder
VMCONF    := tools/lima/nukeos-builder.yaml
LIMA      := limactl shell $(VM) --
# Keeps a Mac awake during the long QEMU tests; not needed (or present) elsewhere.
CAFFEINATE := $(shell command -v caffeinate >/dev/null 2>&1 && echo caffeinate -i)
ROOT_VM   := /nukeos
SCRIPTS   := $(ROOT_VM)/build/scripts
CHROOT    := $(LIMA) sudo bash $(SCRIPTS)/host/chroot.sh
ISO       := build/output/NukeOS-x86_64.iso
NUKE_TESTS ?= critical
export NUKE_TESTS

.PHONY: all vm check download verify toolchain base configure kernel iso test test-bios test-uefi \
        test-usb test-bios-usb test-uefi-usb test-recovery test-desktop test-install packages status shell chroot release-files clean-output xcc xcc-check \
        firmware graphics network desktop packages flatpak applications installer security release

all: vm check download toolchain base desktop kernel configure packages iso test

ifeq ($(NUKE_HOST),native)
vm:
	@case '$(LIMA)' in limactl*) echo 'NUKE_HOST=native needs LIMA="<runner> --" (see docs/BUILDING.md)' >&2; exit 2;; esac
	@$(LIMA) sudo bash $(SCRIPTS)/host/vm-provision.sh
else ifeq ($(NUKE_HOST),lima)
vm:
	@mkdir -p build/cache/lima
	@sed 's|@PROJECT_DIR@|$(CURDIR)|' $(VMCONF) > build/cache/lima/$(VM).yaml
	@limactl list -q 2>/dev/null | grep -qx $(VM) || limactl create --name=$(VM) --tty=false build/cache/lima/$(VM).yaml
	@limactl list --format '{{.Status}}' $(VM) | grep -q Running || limactl start $(VM)
	@$(LIMA) sudo bash $(SCRIPTS)/host/vm-provision.sh
else
$(error NUKE_HOST must be lima or native, not '$(NUKE_HOST)')
endif

check: vm
	@$(LIMA) bash $(SCRIPTS)/host/check.sh

download: vm
	@$(LIMA) bash $(SCRIPTS)/host/download.sh

verify: vm
	@$(LIMA) bash $(SCRIPTS)/host/download.sh --verify

toolchain: vm verify
	@$(LIMA) sudo NUKE_TESTS=$(NUKE_TESTS) bash $(SCRIPTS)/host/toolchain.sh

base: vm verify
	@$(LIMA) sudo NUKE_TESTS=$(NUKE_TESTS) bash $(SCRIPTS)/host/base.sh

configure: vm
	@$(CHROOT) $(SCRIPTS)/nuke/finalize.sh

# Milestone 0.4: pacman packages, repository (build/output/repo/) and the
# image's package database, from the file manifests.
packages: vm
	@$(LIMA) sudo bash $(SCRIPTS)/host/grub-font.sh
	@$(CHROOT) $(SCRIPTS)/nuke/packages.sh

# Cross-compile natively on the VM with the project's own chapter-5 cross GCC,
# then install into the system from inside the chroot (records the manifest).
kernel: vm verify
	@$(LIMA) sudo bash $(SCRIPTS)/nuke/kernel.sh
	@$(CHROOT) $(SCRIPTS)/nuke/kernel.sh
	@cp build/output/kernel/config-*-nukeos kernel/config/ 2>/dev/null || true

# Milestone 0.2 desktop stage (BLFS packages). BATCH="10 20" runs only those
# batches; NUKE_XCC=0 builds with the chroot's own compiler.
NUKE_XCC ?= 1
desktop: vm verify
	@$(LIMA) sudo env NUKE_XCC=$(NUKE_XCC) NUKE_TESTS=$(NUKE_TESTS) bash $(SCRIPTS)/host/desktop.sh $(BATCH)

# Native-speed compiler for the chroot (build acceleration for the desktop stages).
xcc: vm
	@$(LIMA) sudo bash $(SCRIPTS)/host/xcc.sh

xcc-check: xcc
	@$(LIMA) sudo env NUKE_XCC=1 bash $(SCRIPTS)/host/chroot.sh /nukeos/tests/xcc/compare.sh; \
	  rc=$$?; cp build/logs/xcc-compare.txt tests/results/ 2>/dev/null; exit $$rc

iso: vm
	@$(CHROOT) $(SCRIPTS)/nuke/mkiso.sh
	@$(MAKE) --no-print-directory release-files

release-files:
	@NUKE_HOST=$(NUKE_HOST) python3 -I tools/release-files.py

test:
	-@$(MAKE) --no-print-directory -k test-bios test-uefi test-usb test-recovery
	@python3 -I tools/test-report.py

test-bios:
	$(CAFFEINATE) python3 -I tests/boot/qemu-boot-test.py $(ISO) bios-cd
test-uefi:
	$(CAFFEINATE) python3 -I tests/boot/qemu-boot-test.py $(ISO) uefi-cd
test-usb: test-bios-usb test-uefi-usb
test-bios-usb:
	$(CAFFEINATE) python3 -I tests/boot/qemu-boot-test.py $(ISO) bios-usb
test-uefi-usb:
	$(CAFFEINATE) python3 -I tests/boot/qemu-boot-test.py $(ISO) uefi-usb
test-recovery:
	$(CAFFEINATE) python3 -I tests/boot/qemu-boot-test.py $(ISO) uefi-cd --entry 3
# Graphical session (0.2): standard VGA (BIOS) and virtio-gpu (UEFI), plus Safe
# Graphics Mode under both firmware types.
DESKTOP_TEST := $(CAFFEINATE) python3 -I tests/boot/qemu-desktop-test.py $(ISO)
# Installs the ISO with the real installer onto a blank virtual disk (a file
# in a temporary directory), then boots and checks the installed system.
INSTALL_TEST := $(CAFFEINATE) python3 -I tests/install/qemu-install-test.py $(ISO)
test-install:
	-@$(INSTALL_TEST)
	-@$(INSTALL_TEST) --bios
	@python3 -I tools/test-report.py

test-desktop:
	-@$(DESKTOP_TEST) --gpu std
	-@$(DESKTOP_TEST) --gpu virtio --uefi
	-@$(DESKTOP_TEST) --gpu std --entry 2
	-@$(DESKTOP_TEST) --gpu std --entry 2 --uefi
	-@$(DESKTOP_TEST) --gpu virtio --uefi --heads 2
	@python3 -I tools/test-report.py

status:
	@python3 -I tools/build-status.py

# Static validation of the security configuration inside the built system.
security: vm
	@$(CHROOT) $(ROOT_VM)/tests/security/check-config.sh

ifeq ($(NUKE_HOST),native)
shell: vm
	$(LIMA) bash -l
else
shell: vm
	limactl shell $(VM)
endif

chroot: vm
	$(LIMA) sudo bash $(SCRIPTS)/host/chroot.sh /bin/bash -l

clean-output:
	rm -f build/output/NukeOS-x86_64.iso build/output/NukeOS-x86_64.iso.sha256 build/output/SHA256SUMS

# Stages from the master specification that do not exist yet. They fail loudly
# instead of pretending to work; see ROADMAP.md for when each one lands.
firmware graphics network flatpak applications installer release:
	@echo "make $@: not implemented yet — see ROADMAP.md" >&2; exit 2
