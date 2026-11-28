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

    def key(self, qcode):
        for down in (True, False):
            self.cmd('input-send-event', events=[{'type': 'key', 'data': {'down': down, 'key': {'type': 'qcode', 'data': qcode}}}])
            time.sleep(0.05)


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
            out = probe('session_tty1', 'loginctl list-sessions --no-legend | grep -E "\\bnuke\\b.*seat0" | wc -l')
            ok('session_on_seat0', re.search(r'^[1-9]', out, re.M))
            # With SDDM installed the session comes from the login manager
            # (autologin in the live system), otherwise from the tty1 launcher.
            sddm = 'YES' in probe('sddm_installed', 'test -f /usr/lib/systemd/system/sddm.service && echo YES || echo NO')
            res['login_manager'] = 'sddm' if sddm else 'tty1 launcher'
            if sddm:
                ok('sddm_active', 'active' == probe('sddm_active', 'systemctl is-active sddm').strip())
            # Under emulation labwc needs a few seconds (renderer probing) before
            # it creates its socket: wait for it, up to 2 minutes.
            out = probe('wayland_socket', 'for i in $(seq 60); do ls /run/user/1000/ | grep -q "^wayland-[0-9]$" && break; sleep 2; done; '
                        'ls /run/user/1000/ | grep -c "^wayland-[0-9]$"', 180)
            ok('wayland_socket', re.search(r'^[1-9]', out, re.M))
            res['t_wayland_socket'] = round(time.time() - t0, 1)
            probe('drm_driver', 'for c in /sys/class/drm/card?; do [ -e $c/device/driver ] && basename $(readlink -f $c/device/driver); done | sort -u | tr "\\n" " "; echo')
            probe('session_log', '{ journalctl -b -t nuke-session --no-pager -o cat; cat /home/nuke/.local/share/sddm/wayland-session.log 2>/dev/null; } '
                  '| grep -iE "renderer|backend|error|fail|warn" | head -15; journalctl -b -u sddm --no-pager -o cat | tail -5')
            # LXQt (when installed the launcher starts startlxqtwayland on labwc).
            lxqt = 'YES' in probe('lxqt_installed', 'command -v startlxqtwayland >/dev/null && echo YES || echo NO')
            res['lxqt'] = lxqt
            if lxqt:
                out = probe('lxqt_panel', 'for i in $(seq 90); do pgrep -u nuke -x lxqt-panel >/dev/null && break; sleep 2; done; '
                            'pgrep -u nuke -x lxqt-panel >/dev/null && echo RUNNING || echo MISSING', 240)
                ok('lxqt_panel', 'RUNNING' in out)
                res['t_panel'] = round(time.time() - t0, 1)
                out = probe('lxqt_processes', 'sleep 15; pgrep -a -u nuke | grep -E "lxqt|pcmanfm|labwc" | sed "s/^[0-9]* //"')
                ok('lxqt_session', re.search(r'^lxqt-session', out, re.M))
                ok('desktop_pcmanfm', re.search(r'pcmanfm-qt.*--desktop', out))
            out = probe('xwayland_client', 'DISPLAY=:0 timeout 90 xkbcomp :0 /tmp/k.xkb 2>&1 | tail -2; '
                        'test -s /tmp/k.xkb && echo XKBCOMP-OK; pgrep -x Xwayland >/dev/null && echo XWAYLAND-UP', 180)
            ok('xwayland_x11_client', 'XKBCOMP-OK' in out and 'XWAYLAND-UP' in out)
            out = probe('failed_units', 'systemctl --failed --no-legend --plain | cut -d" " -f1 | tr "\\n" " "; echo')
            mem = probe('mem_used_mib', 'free -m | awk "/^Mem:/{print \\$3}"')

            # Screenshots: 1 the desktop; 2 a context menu while the right button
            # is held (labwc and Qt open menus on press; a late release over an
            # item would activate it); 3 (LXQt) a QTerminal window.
            shots = {}

            def shot(n, label):
                ppm = os.path.join(tmp, f'{n}.ppm')
                q.cmd('screendump', filename=ppm)
                w, h, rgb = read_ppm(ppm)
                png = os.path.join(RESULTS, f'desktop-{tag}-{n}-{label}.png')
                write_png(png, w, h, rgb)
                shots[label] = {'file': os.path.relpath(png, bt.ROOT), 'size': f'{w}x{h}', **image_stats(rgb), '_rgb': rgb}

            shot(1, 'idle')
            q.move(8000, 8000); q.button('right', True); time.sleep(8)
            shot(2, 'menu')
            q.move(30000, 30000); q.button('right', False); time.sleep(1); q.key('esc'); time.sleep(2)
            ok('screen_mode_set', shots['idle']['size'] not in ('640x480', '720x400'))
            ok('menu_drawn', shots['menu']['_rgb'] != shots['idle']['_rgb'] and shots['menu']['sampled_colours'] >= 3)
            if lxqt:
                ok('desktop_drawn', shots['idle']['sampled_colours'] >= 8)       # wallpaper + panel, not a blank screen
                out = probe('terminal', 'WAYLAND_DISPLAY=wayland-0 XDG_RUNTIME_DIR=/run/user/1000 setsid qterminal >/tmp/qterminal.log 2>&1 & '
                            'for i in $(seq 30); do pgrep -u nuke -x qterminal >/dev/null && break; sleep 2; done; sleep 15; '
                            'pgrep -u nuke -x qterminal >/dev/null && echo RUNNING || { echo MISSING; tail -5 /tmp/qterminal.log; }', 120)
                shot(3, 'terminal')
                ok('terminal_window', 'RUNNING' in out and shots['terminal']['_rgb'] != shots['idle']['_rgb'])
            if sddm:
                # The login screen itself (the live system skips it with
                # autologin): drop the live autologin and restart SDDM.
                out = probe('greeter', 'sudo rm -f /etc/sddm.conf.d/20-nukeos-live.conf; sudo systemctl restart sddm; '
                            'for i in $(seq 60); do pgrep -u sddm -f sddm-greeter >/dev/null && break; sleep 2; done; sleep 15; '
                            'pgrep -a -u sddm | sed "s/^[0-9]* //"', 240)
                ok('greeter_running', re.search(r'sddm-greeter', out))
                ok('greeter_compositor_locked', re.search(r'labwc -C /usr/share/nukeos/sddm-labwc', out))
                shot(4, 'greeter')
                ok('greeter_drawn', shots['greeter']['sampled_colours'] >= 8 and shots['greeter']['_rgb'] != shots['idle']['_rgb'])
            res['screenshots'] = {k: {kk: vv for kk, vv in v.items() if kk != '_rgb'} for k, v in shots.items()}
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
    for k in ('drm_driver', 'session_log', 'failed_units', 'mem_used_mib'):
        print(f'  {k}: {res["output"].get(k)}')
    if res.get('error'):
        print('  error:', res['error'])
    print('RESULT:', 'PASS' if res['passed'] else 'FAIL')
    sys.exit(0 if res['passed'] else 1)


if __name__ == '__main__':
    main()
