#!/usr/bin/env python3
"""Nuke OS boot smoke test — boots the ISO in QEMU and checks the live system.

Usage: qemu-boot-test.py ISO MODE [--timeout SECONDS] [--entry N]
  MODE: bios-cd | uefi-cd | bios-usb | uefi-usb
  --entry N  GRUB menu entry to boot (0 = Try Nuke OS, 3 = Recovery Mode)

Runs entirely on the host with QEMU (TCG on non-x86 hosts). Everything happens on
throw-away virtual hardware: the ISO is attached read-only and no disk image is
written. The serial console is driven like a terminal: wait for the GRUB menu,
boot, wait for the live user's autologin shell, run checks, power off.
Writes tests/results/boot-<MODE>.json and tests/results/boot-<MODE>.log.
No result is ever assumed: every check is parsed from real console output.
"""
import json, os, re, select, shutil, subprocess, sys, tempfile, time

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
RESULTS = os.path.join(ROOT, 'tests', 'results')


def public_cmd(cmd):
    """The command line as recorded in tests/results (published with the
    project): paths relative to the project, the temporary and home folders
    instead of this machine's absolute paths."""
    text = ' '.join(cmd)
    for path, name in ((ROOT, '.'), (os.path.realpath(tempfile.gettempdir()), '$TMPDIR'),
                       (tempfile.gettempdir(), '$TMPDIR'), (os.path.expanduser('~'), '~')):
        text = text.replace(path.rstrip('/'), name)
    return text


def qemu_share():
    for p in ('/opt/homebrew/share/qemu', '/usr/local/share/qemu', '/usr/share/qemu', '/usr/share/OVMF'):
        if os.path.exists(os.path.join(p, 'edk2-x86_64-code.fd')):
            return p
    sys.exit('edk2-x86_64-code.fd (UEFI firmware) not found')


def qemu_cmd(iso, mode, tmp):
    machine = 'q35' if mode.startswith('uefi') else 'pc'
    cmd = ['qemu-system-x86_64', '-machine', machine, '-cpu', 'max', '-smp', '2', '-m', '2048',
           '-display', 'none', '-monitor', 'none', '-serial', 'stdio', '-no-reboot',
           '-nic', 'user,model=e1000']
    if mode.startswith('uefi'):
        share = qemu_share()
        vars_fd = os.path.join(tmp, 'vars.fd')
        shutil.copy(os.path.join(share, 'edk2-i386-vars.fd'), vars_fd)
        cmd += ['-drive', f'if=pflash,format=raw,unit=0,readonly=on,file={share}/edk2-x86_64-code.fd',
                '-drive', f'if=pflash,format=raw,unit=1,file={vars_fd}']
    if mode.endswith('-cd'):
        cmd += ['-drive', f'file={iso},media=cdrom,readonly=on', '-boot', 'd']
    else:  # hybrid ISO written to a USB stick
        cmd += ['-device', 'qemu-xhci', '-drive', f'if=none,id=stick,format=raw,readonly=on,file={iso}',
                '-device', 'usb-storage,drive=stick,bootindex=0']
    return cmd


class Console:
    def __init__(self, proc, logf):
        self.p, self.log, self.buf = proc, logf, ''

    def read(self, timeout):
        r, _, _ = select.select([self.p.stdout], [], [], timeout)
        if r:
            data = os.read(self.p.stdout.fileno(), 65536).decode('utf-8', 'replace')
            if not data:
                return False
            self.log.write(data); self.log.flush()
            self.buf += data
        return True

    # Terminal control strings (OSC, e.g. systemd's "\e]3008;...\e\\" session
    # markers that sudo emits) can sit between a command's output and the next
    # text on the same line; they carry no text, so they are dropped.
    OSC = re.compile(r'\x1b\][^\x1b\x07]*(?:\x1b\\|\x07)')

    def expect(self, pattern, timeout, flags=0):
        rx, end = re.compile(pattern, flags), time.time() + timeout
        while time.time() < end:
            self.buf = self.OSC.sub('', self.buf)
            m = rx.search(self.buf)
            if m:
                self.buf = self.buf[m.end():]
                return m
            if self.p.poll() is not None or not self.read(1):
                if self.p.poll() is not None:
                    break
        return None

    def send(self, s):
        self.p.stdin.write(s.encode()); self.p.stdin.flush()


def main():
    args = sys.argv[1:]
    if len(args) < 2:
        sys.exit(__doc__)
    iso, mode = os.path.abspath(args[0]), args[1]
    timeout = int(args[args.index('--timeout') + 1]) if '--timeout' in args else 900
    entry = int(args[args.index('--entry') + 1]) if '--entry' in args else 0
    tag = mode + ('' if entry == 0 else '-recovery' if entry == 3 else f'-entry{entry}')
    os.makedirs(RESULTS, exist_ok=True)
    res = {'mode': mode, 'entry': entry, 'iso': os.path.basename(iso), 'checks': {},
           'started': time.strftime('%Y-%m-%dT%H:%M:%S%z'), 'host': os.uname().machine,
           'accel': 'tcg (software emulation)'}
    t0, m0 = time.time(), time.monotonic()   # monotonic stops while macOS sleeps
    with tempfile.TemporaryDirectory() as tmp, open(os.path.join(RESULTS, f'boot-{tag}.log'), 'w') as logf:
        cmd = qemu_cmd(iso, mode, tmp)
        res['qemu'] = public_cmd(cmd)
        p = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        c = Console(p, logf)
        ok = lambda k, v: res['checks'].__setitem__(k, v)
        try:
            m = c.expect(r'Try Nuke OS', 300)
            ok('grub_menu', bool(m)); res['t_grub'] = round(time.time() - t0, 1)
            if not m:
                raise RuntimeError('GRUB menu never appeared on the serial console')
            time.sleep(1)
            if entry == 3:
                # Recovery shells live on /dev/console (the last console=). The
                # main "Recovery Mode" entry uses the screen; the test boots the
                # identical "Advanced options > Recovery Mode (serial console)".
                c.send('\x1b[B' * 4 + '\r'); time.sleep(2); c.send('\r')
            else:
                c.send('\x1b[B' * entry + '\r')
            if entry == 3:
                m = c.expect(r'Control-D to continue\): ', timeout)   # sulogin is ready
                ok('recovery_shell', bool(m)); res['t_shell'] = round(time.time() - t0, 1)
                if m:
                    time.sleep(2); c.send('\r'); c.expect(r'#\s*$', 120); time.sleep(3)
                    c.send('echo REC""OVERY-$(id -u)-$(systemctl is-system-running)\r')
                    m = c.expect(r'RECOVERY-(\d+)-(\S+)', 60)
                    ok('recovery_root', bool(m and m.group(1) == '0'))
                    res['recovery_state'] = m.group(2) if m else None
                    c.send('systemctl poweroff\r')
            else:
                m = c.expect(r'nuke@nukeos[^\n]*\$ ', timeout)
                ok('autologin_shell', bool(m)); res['t_shell'] = round(time.time() - t0, 1)
                if not m:
                    raise RuntimeError('live user shell never appeared')
                probes = {
                    'os_release': ('. /etc/os-release; echo "$PRETTY_NAME"', r'^Nuke OS [0-9]+\.[0-9]+'),
                    'kernel': ('uname -r', r'-nukeos$'),
                    'root_overlay': ('findmnt -no FSTYPE /', r'^overlay$'),
                    'system_state': ('systemctl is-system-running --wait', r'^(running|degraded)$'),
                    'failed_units': ('systemctl --failed --no-legend --plain | cut -d" " -f1 | tr "\\n" " "; echo', r'.*'),
                    'firewall': ('sudo nft list chain inet nuke_filter input | grep -c "policy drop"', r'^1$'),
                    'sysctl_kptr': ('sysctl -n kernel.kptr_restrict', r'^2$'),
                    'lsm': ('cat /sys/kernel/security/lsm; echo', r'landlock.*yama|yama.*landlock'),
                    'network_dhcp': ('sleep 5; ip -4 -br addr show scope global | grep -c UP', r'^[1-9]'),
                    'dns_resolved': ('resolvectl status 2>/dev/null | grep -c "DNS Servers" ', r'^[1-9]'),
                    'sudo_wheel': ('id -nG | tr " " "\\n" | grep -cx wheel', r'^1$'),
                    'root_locked': ('sudo passwd -S root | cut -d" " -f2', r'^(L|LK)$'),
                    'module_signed': ('modinfo -F sig_id zram 2>/dev/null', r'PKCS'),
                    'idle_mem_used_mib': ('free -m | awk "/^Mem:/{print \\$3}"', r'^\d+$'),
                }
                for name, (shell, want) in probes.items():
                    c.send(f'echo B""EGIN-{name}; {shell}; echo E""ND-{name}\r')
                    m = c.expect(rf'BEGIN-{name}\r?\n(.*?)\r?\nEND-{name}', 240, re.S)
                    out = re.sub(r'\x1b\][^\x1b\x07]*(\x1b\\|\x07)|\x1b\[[0-9;?]*[A-Za-z]', '', m.group(1)).strip() if m else None
                    res.setdefault('output', {})[name] = out
                    if name not in ('failed_units', 'idle_mem_used_mib'):
                        ok(name, bool(out is not None and re.search(want, out, re.M)))
                c.send('sudo systemctl poweroff\r')
            try:
                p.wait(timeout=180)
                ok('clean_poweroff', p.returncode == 0)
            except subprocess.TimeoutExpired:
                ok('clean_poweroff', False)
        except RuntimeError as e:
            res['error'] = str(e)
        finally:
            if p.poll() is None:
                p.kill()
            res['seconds'] = round(time.time() - t0, 1)
    slept = (time.time() - t0) - (time.monotonic() - m0)
    res['host_slept_s'] = round(slept, 1)
    if slept > 5:   # the VM was frozen: timings and timeouts are meaningless
        res['error'] = f'INVALID RUN: host computer slept {slept:.0f}s during the test'
    res['passed'] = bool(res['checks']) and all(res['checks'].values()) and 'error' not in res
    with open(os.path.join(RESULTS, f'boot-{tag}.json'), 'w') as f:
        json.dump(res, f, indent=2)
    width = max(len(k) for k in res['checks']) if res['checks'] else 10
    print(f"== Nuke OS boot test: {tag} ({res['seconds']}s) ==")
    for k, v in res['checks'].items():
        print(f"  {k:<{width}}  {'PASS' if v else 'FAIL'}")
    if res.get('error'):
        print('  error:', res['error'])
    print('RESULT:', 'PASS' if res['passed'] else 'FAIL')
    sys.exit(0 if res['passed'] else 1)


if __name__ == '__main__':
    main()
