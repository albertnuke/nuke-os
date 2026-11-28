#!/usr/bin/env python3
"""Nuke OS desktop boot test — boots the ISO in QEMU with a display and checks
the graphical session (milestone 0.2).

Usage: qemu-desktop-test.py ISO [--gpu std|virtio] [--uefi] [--entry N] [--timeout SECONDS]
  --gpu   std    = QEMU standard VGA (kernel driver bochs, the default)
          virtio = virtio-gpu (kernel driver virtio_gpu)
  --entry N  GRUB entry (0 = Try Nuke OS, 2 = Safe Graphics Mode)

Same rules as qemu-boot-test.py: throw-away virtual hardware, ISO read-only, no
disk written, every result parsed from real output. The serial console (ttyS0)
is used for probes while the graphical session runs on tty1. Screenshots are
taken through QMP and saved as PNG:
  (tag = bios|uefi-<gpu>[-safe])
  tests/results/desktop-<tag>-1-idle.png     after the session has started
  tests/results/desktop-<tag>-2-menu.png     after a right click on the desktop
Writes tests/results/desktop-<tag>.json and .log.
"""
import json, os, re, select, shutil, socket, struct, subprocess, sys, tempfile, time, zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import importlib.util
_spec = importlib.util.spec_from_file_location('bt', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'qemu-boot-test.py'))
bt = importlib.util.module_from_spec(_spec); sys.dont_write_bytecode = True; _spec.loader.exec_module(bt)

RESULTS = bt.RESULTS


class QMP:
    def __init__(self, path, timeout=60):
        end = time.time() + timeout
        while True:
            try:
                self.s = socket.socket(socket.AF_UNIX); self.s.connect(path); break
            except OSError:
                if time.time() > end:
                    raise
                time.sleep(0.5)
        self.f = self.s.makefile('rwb')
        json.loads(self.f.readline())                       # greeting
        self.cmd('qmp_capabilities')

    def cmd(self, name, **args):
        self.f.write(json.dumps({'execute': name, 'arguments': args}).encode() + b'\n'); self.f.flush()
        while True:
            r = json.loads(self.f.readline())
            if 'return' in r or 'error' in r:
                if 'error' in r:
                    raise RuntimeError(f'QMP {name}: {r["error"]}')
                return r['return']

    def move(self, x, y):                                   # x, y in 0..32767 (usb-tablet)
        self.cmd('input-send-event', events=[{'type': 'abs', 'data': {'axis': 'x', 'value': x}},
                                             {'type': 'abs', 'data': {'axis': 'y', 'value': y}}])
        time.sleep(0.5)

    def button(self, button, down):
        self.cmd('input-send-event', events=[{'type': 'btn', 'data': {'down': down, 'button': button}}])


def read_ppm(path):
    data = open(path, 'rb').read()
    m = re.match(rb'P6\s+(\d+)\s+(\d+)\s+(\d+)\s', data)
    w, h = int(m.group(1)), int(m.group(2))
    return w, h, data[m.end():m.end() + w * h * 3]


def write_png(path, w, h, rgb):
    raw = b''.join(b'\x00' + rgb[y * w * 3:(y + 1) * w * 3] for y in range(h))
    chunk = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff)
    with open(path, 'wb') as f:
        f.write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0))
                + chunk(b'IDAT', zlib.compress(raw, 6)) + chunk(b'IEND', b''))


def image_stats(rgb):
    px = len(rgb) // 3
    colours = {rgb[i:i + 3] for i in range(0, len(rgb), 3 * 97)}   # sampled
    nonblack = sum(1 for i in range(0, len(rgb), 3 * 97) if rgb[i] | rgb[i + 1] | rgb[i + 2])
    return {'pixels': px, 'sampled_colours': len(colours), 'nonblack_fraction': round(nonblack / (px / 97), 4)}


def main():
    args = sys.argv[1:]
    if not args:
        sys.exit(__doc__)
    iso = os.path.abspath(args[0])
    gpu = args[args.index('--gpu') + 1] if '--gpu' in args else 'std'
    entry = int(args[args.index('--entry') + 1]) if '--entry' in args else 0
    timeout = int(args[args.index('--timeout') + 1]) if '--timeout' in args else 900
    uefi = '--uefi' in args
    tag = ('uefi-' if uefi else 'bios-') + gpu + ('' if entry == 0 else '-safe' if entry == 2 else f'-entry{entry}')
    os.makedirs(RESULTS, exist_ok=True)
    res = {'gpu': gpu, 'entry': entry, 'iso': os.path.basename(iso), 'checks': {}, 'output': {},
           'started': time.strftime('%Y-%m-%dT%H:%M:%S%z'), 'host': os.uname().machine,
           'accel': 'tcg (software emulation)'}
    ok = lambda k, v: res['checks'].__setitem__(k, bool(v))
    t0, m0 = time.time(), time.monotonic()
    with tempfile.TemporaryDirectory() as tmp, open(os.path.join(RESULTS, f'desktop-{tag}.log'), 'w') as logf:
        sock = os.path.join(tmp, 'qmp.sock')
        cmd = ['qemu-system-x86_64', '-machine', 'q35', '-cpu', 'max', '-smp', '4', '-m', '4096',
               '-display', 'none', '-monitor', 'none', '-serial', 'stdio', '-no-reboot',
               '-nic', 'user,model=e1000', '-qmp', f'unix:{sock},server=on,wait=off',
               '-device', 'qemu-xhci', '-device', 'usb-tablet', '-device', 'usb-kbd',
               '-drive', f'file={iso},media=cdrom,readonly=on', '-boot', 'd']
        cmd += ['-vga', 'std'] if gpu == 'std' else ['-vga', 'none', '-device', 'virtio-vga']
        if uefi:
            share = bt.qemu_share(); vars_fd = os.path.join(tmp, 'vars.fd')
            shutil.copy(os.path.join(share, 'edk2-i386-vars.fd'), vars_fd)
            cmd += ['-drive', f'if=pflash,format=raw,unit=0,readonly=on,file={share}/edk2-x86_64-code.fd',
                    '-drive', f'if=pflash,format=raw,unit=1,file={vars_fd}']
        res['qemu'] = ' '.join(cmd)
        p = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        c = bt.Console(p, logf)
        try:
            q = QMP(sock)
            m = c.expect(r'Try Nuke OS', 300)
            ok('grub_menu', m)
            if not m:
                raise RuntimeError('GRUB menu never appeared on the serial console')
            time.sleep(1); c.send('\x1b[B' * entry + '\r')
            m = c.expect(r'nuke@nukeos[^\n]*\$ ', timeout)
            ok('serial_shell', m); res['t_shell'] = round(time.time() - t0, 1)
            if not m:
                raise RuntimeError('live user shell never appeared on ttyS0')

            def probe(name, shell, timeout=240):
                c.send(f'echo B""EGIN-{name}; {shell}; echo E""ND-{name}\r')
                m = c.expect(rf'BEGIN-{name}\r?\n(.*?)\r?\nEND-{name}', timeout, re.S)
                out = re.sub(r'\x1b\][^\x1b\x07]*(\x1b\\|\x07)|\x1b\[[0-9;?]*[A-Za-z]', '', m.group(1)).strip() if m else None
                res['output'][name] = out
                return out or ''

            # Wait for the compositor on tty1 (started by the tty1 autologin shell).
            out = probe('labwc_running', 'for i in $(seq 120); do pgrep -u nuke -x labwc >/dev/null && break; sleep 2; done; '
                        'pgrep -u nuke -x labwc >/dev/null && echo RUNNING || echo MISSING', 300)
            ok('labwc_running', 'RUNNING' in out)
            res['t_compositor'] = round(time.time() - t0, 1)
            out = probe('session_tty1', 'loginctl list-sessions --no-legend | grep -E "\\bnuke\\b.*seat0.*tty1" | wc -l')
            ok('session_on_seat0', re.search(r'^[1-9]', out, re.M))
            # Under emulation labwc needs a few seconds (renderer probing) before
            # it creates its socket: wait for it, up to 2 minutes.
            out = probe('wayland_socket', 'for i in $(seq 60); do ls /run/user/1000/ | grep -q "^wayland-[0-9]$" && break; sleep 2; done; '
                        'ls /run/user/1000/ | grep -c "^wayland-[0-9]$"', 180)
            ok('wayland_socket', re.search(r'^[1-9]', out, re.M))
            res['t_wayland_socket'] = round(time.time() - t0, 1)
            probe('drm_driver', 'for c in /sys/class/drm/card?; do [ -e $c/device/driver ] && basename $(readlink -f $c/device/driver); done | sort -u | tr "\\n" " "; echo')
            probe('labwc_log', 'journalctl -b -t labwc --no-pager -o cat | grep -iE "renderer|backend|xwayland|error|fail" | head -12')
            # Diagnostics (recorded, not pass/fail): where the session lives and what it sees.
            probe('runtime_dir', 'sudo ls -la /run/user/1000/ 2>&1 | head -20')
            probe('labwc_env', 'sudo cat /proc/$(pgrep -u nuke -x labwc | head -1)/environ | tr "\\0" "\\n" | grep -E "^(XDG_|WAYLAND|DISPLAY|LIBSEAT)" | sort')
            probe('input_devices', 'ls -l /dev/input/ | tail -n +2; journalctl -b -t labwc -o cat | grep -iE "libinput|input device|seat|tablet|keyboard|pointer" | head -15')
            probe('labwc_log_head', 'journalctl -b -t labwc -o cat | head -40')
            probe('runtime_mounts', 'findmnt --list -n -o TARGET,SOURCE,FSTYPE | grep "/run/user"; '
                  'sudo journalctl -b -o short-monotonic --no-pager | grep -E "Runtime Directory|session|Session|labwc|nuke-session|getty@tty1" | grep -v "systemd\\[3[0-9][0-9]\\]" | head -60')
            probe('labwc_sockets', 'P=$(pgrep -u nuke -x labwc | head -1); sudo ss -xlp 2>/dev/null | grep -E "pid=$P[,)]" | head; '
                  'echo "state: $(sudo awk \'/^State/{print $2,$3}\' /proc/$P/status) wchan: $(sudo cat /proc/$P/wchan)"; '
                  'sudo ls -l /proc/$P/fd | grep -c socket; pgrep -a -u nuke | head -20')
            out = probe('xwayland_client', 'DISPLAY=:0 timeout 90 xkbcomp :0 /tmp/k.xkb 2>&1 | tail -2; '
                        'test -s /tmp/k.xkb && echo XKBCOMP-OK; pgrep -x Xwayland >/dev/null && echo XWAYLAND-UP', 180)
            ok('xwayland_x11_client', 'XKBCOMP-OK' in out and 'XWAYLAND-UP' in out)
            out = probe('failed_units', 'systemctl --failed --no-legend --plain | cut -d" " -f1 | tr "\\n" " "; echo')
            mem = probe('mem_used_mib', 'free -m | awk "/^Mem:/{print \\$3}"')

            # Input trace (diagnostic): record raw kernel events on every input
            # device while the right click is sent, to tell "QEMU input never
            # reached the guest" apart from "the compositor ignored it".
            probe('input_names', 'for e in /sys/class/input/event*; do echo "${e##*/}: $(cat $e/device/name)"; done')
            probe('input_trace_start', 'sudo rm -f /tmp/ev.*; for d in /dev/input/event*; do '
                  '(sudo timeout 20 cat $d > /tmp/ev.${d##*/} &) ; done; echo started')

            # Screenshots: idle desktop, then the root menu while the right button
            # is held. (labwc opens the menu on press; a release more than ~250 ms
            # later activates the item under the pointer and closes the menu.)
            shots = {}
            for n, label in ((1, 'idle'), (2, 'menu')):
                if n == 2:
                    q.move(8000, 8000); q.button('right', True); time.sleep(8)
                ppm = os.path.join(tmp, f'{n}.ppm')
                q.cmd('screendump', filename=ppm)
                w, h, rgb = read_ppm(ppm)
                png = os.path.join(RESULTS, f'desktop-{tag}-{n}-{label}.png')
                write_png(png, w, h, rgb)
                shots[label] = {'file': os.path.relpath(png, bt.ROOT), 'size': f'{w}x{h}', **image_stats(rgb)}
                shots[label]['_rgb'] = rgb
            q.move(30000, 30000); q.button('right', False)          # release away from the menu
            probe('input_trace', 'sleep 10; for f in /tmp/ev.*; do echo "${f#/tmp/ev.}: $(stat -c %s $f) bytes"; done')
            res['screenshots'] = {k: {kk: vv for kk, vv in v.items() if kk != '_rgb'} for k, v in shots.items()}
            ok('screen_mode_set', shots['idle']['size'] not in ('640x480', '720x400'))
            ok('menu_drawn', shots['menu']['_rgb'] != shots['idle']['_rgb'] and shots['menu']['sampled_colours'] >= 3)
            c.send('sudo systemctl poweroff\r')
            try:
                p.wait(timeout=180); ok('clean_poweroff', p.returncode == 0)
            except subprocess.TimeoutExpired:
                ok('clean_poweroff', False)
        except (RuntimeError, OSError) as e:
            res['error'] = str(e)
        finally:
            if p.poll() is None:
                p.kill()
            res['seconds'] = round(time.time() - t0, 1)
    slept = (time.time() - t0) - (time.monotonic() - m0)
    res['host_slept_s'] = round(slept, 1)
    if slept > 5:
        res['error'] = f'INVALID RUN: host computer slept {slept:.0f}s during the test'
    res['passed'] = bool(res['checks']) and all(res['checks'].values()) and 'error' not in res
    with open(os.path.join(RESULTS, f'desktop-{tag}.json'), 'w') as f:
        json.dump(res, f, indent=2)
    width = max(len(k) for k in res['checks']) if res['checks'] else 10
    print(f"== Nuke OS desktop test: {tag} ({res['seconds']}s) ==")
    for k, v in res['checks'].items():
        print(f"  {k:<{width}}  {'PASS' if v else 'FAIL'}")
    for k in ('drm_driver', 'labwc_log', 'failed_units', 'mem_used_mib'):
        print(f'  {k}: {res["output"].get(k)}')
    if res.get('error'):
        print('  error:', res['error'])
    print('RESULT:', 'PASS' if res['passed'] else 'FAIL')
    sys.exit(0 if res['passed'] else 1)


if __name__ == '__main__':
    main()
