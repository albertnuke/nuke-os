#!/usr/bin/env python3
"""Boot build/output/smoke/ (see early-smoke.sh) in QEMU and verify the live path.

Direct kernel boot (no GRUB): -kernel/-initrd with the smoke ISO as CD-ROM.
Pass criteria: the initramfs finds the medium, mounts SquashFS + overlay and
switches root to the snapshot's /bin/bash, where root is an overlay mount.
"""
import os, re, select, subprocess, sys, time
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
S = os.path.join(ROOT, 'build', 'output', 'smoke')
mode = sys.argv[1] if len(sys.argv) > 1 else 'pc'
cmd = ['qemu-system-x86_64', '-machine', mode, '-cpu', 'max', '-smp', '2', '-m', '1536',
       '-display', 'none', '-monitor', 'none', '-serial', 'stdio', '-no-reboot',
       '-kernel', f'{S}/vmlinuz', '-initrd', f'{S}/initrd.img',
       '-append', 'nuke.live nuke.label=NUKEOS_01 console=ttyS0,115200 init=/bin/bash',
       '-drive', f'file={S}/smoke.iso,media=cdrom,readonly=on']
p = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
log = open(os.path.join(ROOT, 'tests', 'results', f'early-smoke-{mode}.log'), 'w')
buf, t0 = '', time.time()
def wait(rx, t):
    global buf
    end = time.time() + t
    while time.time() < end and p.poll() is None:
        if select.select([p.stdout], [], [], 1)[0]:
            d = os.read(p.stdout.fileno(), 65536).decode('utf-8', 'replace'); log.write(d); log.flush(); buf += d
        m = re.search(rx, buf)
        if m:
            buf = buf[m.end():]; return m
    return None
ok = {}
ok['kernel_started'] = bool(wait(r'Linux version 6\.18\.65-nukeos', 120))
ok['medium_found'] = bool(wait(r'switching to the system|nuke-initramfs: switching', 600))
ok['bash_prompt'] = bool(wait(r'bash-[0-9.]+#', 180))
if ok['bash_prompt']:
    p.stdin.write(b'echo R""OOT=$(findmnt -no FSTYPE /) LOWER=$(findmnt -no FSTYPE /run/nukeos/rootfs)\n'); p.stdin.flush()
    m = wait(r'ROOT=(\S+) LOWER=(\S+)', 60)
    ok['root_is_overlay'] = bool(m and m.group(1) == 'overlay')
    ok['lower_is_squashfs'] = bool(m and m.group(2) == 'squashfs')
p.kill()
for k, v in ok.items():
    print(f'  {k:<18} {"PASS" if v else "FAIL"}')
print(f'({time.time() - t0:.0f}s) RESULT:', 'PASS' if all(ok.values()) else 'FAIL')
sys.exit(0 if all(ok.values()) else 1)
