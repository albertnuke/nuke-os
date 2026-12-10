# Nuke OS — Security

Security is part of the base design, not a later add-on. This file lists every
protection Nuke OS claims, why it exists, where it is implemented, how to
validate it, and its **real** status. A protection is only "tested" once a
recorded test run checked it (see `tests/results/` and
`build/output/TEST_REPORT.md`). Nothing here is a security score or a
guarantee.

Status words: *implemented* (in the source/config), *compiled* (in a built
image), *tested* (checked by an automated test against a booted image),
*planned*.

## Reporting a vulnerability

Please do not report security vulnerabilities in public issues. Use
GitHub's private vulnerability reporting on the project's repository: the
**Security** tab, **Report a vulnerability** (the repository's maintainers
turn this on in its settings). Include the Nuke OS version, what is
affected and how to reproduce it. There is no other advisory channel yet
(no website or mailing list).

## 1. Kernel (Linux 6.18 LTS) — `kernel/config/nukeos.fragment`

| Protection | Purpose | Validation | Status |
|---|---|---|---|
| KASLR (`RANDOMIZE_BASE`, `RANDOMIZE_MEMORY`) | randomise kernel/memory layout | `required.list` check at build; `/proc/kallsyms` addresses differ per boot (as root) | implemented |
| `STACKPROTECTOR_STRONG`, `VMAP_STACK`, `SCHED_STACK_END_CHECK` | detect stack smashing/overflow | build-time `required.list` | implemented |
| `STRICT_KERNEL_RWX`, `STRICT_MODULE_RWX` | W^X for kernel and module memory | `required.list` | implemented |
| `HARDENED_USERCOPY`, `FORTIFY_SOURCE` | bounds-check copies to/from user space | `required.list` | implemented |
| `INIT_ON_ALLOC_DEFAULT_ON`, `INIT_STACK_ALL_ZERO`, `ZERO_CALL_USED_REGS` | remove uninitialised-memory info leaks | `required.list` (first) / resolved config | implemented |
| `SLAB_FREELIST_RANDOM/HARDENED`, `RANDOM_KMALLOC_CACHES`, `SHUFFLE_PAGE_ALLOCATOR`, `LIST_HARDENED`, `BUG_ON_DATA_CORRUPTION` | make heap exploitation harder | resolved config | implemented |
| `LEGACY_VSYSCALL_NONE`, no `X86_IOPL_IOPERM`, `STRICT_DEVMEM` | remove legacy attack surface | resolved config | implemented |
| `BPF_UNPRIV_DEFAULT_OFF` + sysctl | no unprivileged eBPF | boot test reads sysctl | implemented |
| LSMs: Landlock, lockdown, Yama, integrity, AppArmor, BPF (`CONFIG_LSM`) | sandboxing APIs and MAC framework | boot test reads `/sys/kernel/security/lsm` | implemented |
| Signed modules (`MODULE_SIG_ALL`, SHA-512, ephemeral per-build key) | only modules from this build carry a valid signature; private key destroyed with the build tree | `kernel.sh` checks a module's `sig_id`; boot test checks `modinfo -F sig_id zram` | implemented |
| Module signature **enforcement** | refuse unsigned modules | boot with `module.sig_enforce=1` | **not default** — kept off until out-of-tree drivers (NVIDIA) have a MOK/DKMS signing workflow (0.4) |
| Kernel lockdown mode | block runtime kernel modification by root | boot with `lockdown=integrity` | compiled in, **not active by default** (same reason; also blocks hibernation) |

## 2. Runtime hardening — `security/hardening/50-nukeos-hardening.conf`

Installed as `/etc/sysctl.d/50-nukeos-hardening.conf`. Each line is
commented with its purpose. Highlights: `kernel.kptr_restrict=2`,
`kernel.dmesg_restrict=1`, `kernel.yama.ptrace_scope=1`,
`kernel.unprivileged_bpf_disabled=1`, `net.core.bpf_jit_harden=2`,
`kernel.kexec_load_disabled=1`, `fs.protected_*`, `fs.suid_dumpable=0`,
reverse-path filtering, no ICMP redirects or source routing, SYN cookies.
**Validation:** `sysctl kernel.kptr_restrict` (boot test checks it), or
`sysctl -a | grep -F -f <(cut -d= -f1 …)` against the file. Unprivileged user
namespaces stay **enabled**: Flatpak/bubblewrap sandboxes need them.
**Status:** implemented.

## 3. Firewall — `security/firewall/nftables.conf`

nftables, loaded by `nftables.service` before the network comes up
(`network-pre.target`). Policy: **drop all unsolicited inbound traffic**
(IPv4 + IPv6, one `inet` table), accept established/related, loopback, the
ICMP/ICMPv6 types needed for path-MTU discovery and IPv6 neighbour
discovery, and DHCP client replies. Echo requests (ping) are dropped. No
forwarding. Outbound is allowed. Users add rules as `/etc/nftables.d/*.nft`.
Packets arriving on a non-loopback interface with a loopback *source*
(`127.0.0.0/8`, `::1`) are dropped before conntrack is consulted. Loading or
reloading replaces only `table inet nuke_filter` (no `flush ruleset`), and
stopping the service deletes only that table, so tables created by other
tools (Flatpak, libvirt, Docker) are left alone (0.3.1, SENTINEL F10).
**Validation:** the boot test checks the `inet nuke_filter input` chain has
`policy drop`; manual check `sudo nft list ruleset`. **Status:** implemented.

## 4. Services and network exposure

- No SSH server is installed. No service listens on a network port by default
  (systemd-resolved listens on 127.0.0.53 only). Verify: `ss -tulpn`.
- DHCP: the hostname is **not** sent to the DHCP server; IPv6 privacy
  addresses are on.
- DNS: no compiled-in fallback resolvers; only DNS servers supplied by the
  network or configured by the user are used.
- Time: systemd-timesyncd uses `pool.ntp.org` (documented network request;
  needed for TLS certificate validation). It can be disabled with
  `systemctl disable --now systemd-timesyncd`.

## 5. Accounts and authentication

| Protection | Implementation | Status |
|---|---|---|
| root account locked (no password login) | `usermod -p '!' root`; empty `/etc/securetty` | implemented |
| Administrative access only via `sudo` for group `wheel` | `/etc/sudoers.d/00-sudo` (`use_pty`, log file) | implemented |
| `su` limited to `wheel` | `pam_wheel.so use_uid` in `/etc/pam.d/su` | implemented |
| yescrypt password hashes | `pam_unix.so yescrypt` | implemented |
| Brute-force lockout | `pam_faillock` (5 failures → 10 min) in `system-auth` | implemented |
| Private home directories | `HOME_MODE 0700` in `login.defs` | implemented |
| Minimal setuid set, enforced by `make security` (allowlist) | ping/traceroute use `cap_net_raw`; polkit's `pkexec` ships without setuid (administration uses `sudo`; pkexec was CVE-2021-4034); `polkit-agent-helper-1` keeps it (it verifies passwords for authentication dialogs) | implemented, tested |
| Network changes without a password for administrators | `wheel` members in their own active, local session may join Wi-Fi and edit network connections without typing a password (`/usr/share/polkit-1/rules.d/50-nukeos-networkmanager.rules`, seven NetworkManager actions only); other users, remote and inactive sessions keep NetworkManager's defaults | implemented, tested |
| Login screen cannot start programs | SDDM's greeter runs in labwc with only harmless bindings: no desktop menu, no terminal shortcut (`/usr/share/nukeos/sddm-labwc/rc.xml`) | implemented, tested (greeter runs with that configuration) |
| Live session: passwordless `nuke` user with sudo | created at boot only when booted with `nuke.live`; exists only in RAM | implemented — this is a deliberate live-media convenience, never part of an installed system |

## 6. Privacy defaults

No telemetry, no advertising, no online account, no background "phone home".
Core dumps are not stored (`Storage=none`), because they can contain secrets.
Machine-id is regenerated on every live boot. See [docs/PRIVACY.md](docs/PRIVACY.md).

## 7. Supply chain

- Every source file is checked against its upstream integrity data in
  `packages/sources/sources.list`: the MD5 from the LFS/BLFS 13.1 books, a
  SHA-256 published upstream, or the upstream detached signature (`gpg:`,
  signing key pinned by fingerprint in `packages/keys/`), and against its
  SHA-256 pin in the committed `packages/manifests/sources.sha256`. `tofu`
  entries have no upstream integrity data and are verified only against the
  pin. A missing pin fails the download.
- `build/output/SBOM.json` (CycloneDX) lists every source package with its
  version, URL, SHA-256 and declared license.
- Notes on individual CVEs are in `security/advisories/`.
- Signing keys: no production signing key exists yet. Private keys must never
  be committed (`.gitignore` blocks `*.key`, `*.pem`, `signing_key*`). The
  kernel module key is ephemeral and never leaves the build tree.

## 8. Not yet provided (planned, with milestone)

- Userspace hardening flags for every package (`_FORTIFY_SOURCE=3`,
  `-fstack-clash-protection`, `-fcf-protection`, full RELRO/`-z now`): the LFS
  base gets PIE + SSP by default from GCC; the full flag set arrives with the
  package-recipe rebuild in **0.4** (NUKE-005).
- AppArmor userspace and profiles — **0.5**.
- Secure Boot (shim + signed GRUB/kernel) — **evaluated for 1.0**; not
  supported now. Boot with Secure Boot disabled (NUKE-007).
- Signed package repositories (pacman + GPG) — **0.4**. Since 0.3.1 the
  build signs its packages and repository database with an ephemeral
  per-build key and registers the image's package database only with valid
  signatures (`SigLevel = Required`); a persistent repository key for
  updates is still 0.4 work.
- LUKS2 full-disk encryption in the installer — **0.3**.
- Nuke Security dashboard — **0.5**.
