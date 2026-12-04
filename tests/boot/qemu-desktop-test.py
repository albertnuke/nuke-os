#!/usr/bin/env python3
"""Nuke OS desktop boot test — boots the ISO in QEMU with a display and checks
the graphical session (milestone 0.2).

Usage: qemu-desktop-test.py ISO [--gpu std|virtio] [--heads 2] [--uefi] [--entry N] [--timeout SECONDS]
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


# Test password for the lock-screen check: set on the live user inside the
# throw-away test VM only (the live image ships the user without a password).
LOCK_TEST_PASSWORD = 'nukelocktest'
# A minimal DHCP server for the test's virtual Wi-Fi access point (Nuke OS
# ships none; the image is unchanged, the script lives in /tmp of the test VM).
TEST_DHCPD_B64 = 'aW1wb3J0IHNvY2tldCwgc3RydWN0LCBzeXMKIyBUZXN0LW9ubHkgREhDUCBzZXJ2ZXIgZm9yIHRoZSB2aXJ0dWFsIGFjY2VzcyBwb2ludDogb2ZmZXJzIDEwLjQyLjk5LjIuCmlmYWNlID0gc3lzLmFyZ3ZbMV07IHNydiA9IGJ5dGVzKFsxMCwgNDIsIDk5LCAxXSk7IGNsaSA9IGJ5dGVzKFsxMCwgNDIsIDk5LCAyXSkKcyA9IHNvY2tldC5zb2NrZXQoc29ja2V0LkFGX0lORVQsIHNvY2tldC5TT0NLX0RHUkFNKQpzLnNldHNvY2tvcHQoc29ja2V0LlNPTF9TT0NLRVQsIHNvY2tldC5TT19SRVVTRUFERFIsIDEpCnMuc2V0c29ja29wdChzb2NrZXQuU09MX1NPQ0tFVCwgc29ja2V0LlNPX0JST0FEQ0FTVCwgMSkKcy5zZXRzb2Nrb3B0KHNvY2tldC5TT0xfU09DS0VULCAyNSwgaWZhY2UuZW5jb2RlKCkgKyBiJ1wwJykgICAjIFNPX0JJTkRUT0RFVklDRQpzLmJpbmQoKCcnLCA2NykpCndoaWxlIFRydWU6CiAgICBkLCBfID0gcy5yZWN2ZnJvbSgyMDQ4KQogICAgaWYgbGVuKGQpIDwgMjQwIG9yIGRbMF0gIT0gMToKICAgICAgICBjb250aW51ZQogICAgbywgaSwga2luZCA9IGRbMjQwOl0sIDAsIE5vbmUKICAgIHdoaWxlIGkgPCBsZW4obykgYW5kIG9baV0gIT0gMjU1OgogICAgICAgIGlmIG9baV0gPT0gMDoKICAgICAgICAgICAgaSArPSAxOyBjb250aW51ZQogICAgICAgIGlmIG9baV0gPT0gNTM6CiAgICAgICAgICAgIGtpbmQgPSBvW2kgKyAyXQogICAgICAgIGkgKz0gMiArIG9baSArIDFdCiAgICBpZiBraW5kIG5vdCBpbiAoMSwgMyk6CiAgICAgICAgY29udGludWUKICAgIHIgPSBieXRlYXJyYXkoZFs6MjQwXSk7IHJbMF0gPSAyOyByWzEyOjE2XSA9IGJ5dGVzKDQpOyByWzE2OjIwXSA9IGNsaTsgclsyMDoyNF0gPSBzcnYKICAgIHIgKz0gYnl0ZXMoWzUzLCAxLCAyIGlmIGtpbmQgPT0gMSBlbHNlIDUsIDU0LCA0XSkgKyBzcnYgKyBieXRlcyhbNTEsIDRdKSArIHN0cnVjdC5wYWNrKCc+SScsIDM2MDApCiAgICByICs9IGJ5dGVzKFsxLCA0LCAyNTUsIDI1NSwgMjU1LCAwLCAzLCA0XSkgKyBzcnYgKyBieXRlcyhbMjU1XSkKICAgIHMuc2VuZHRvKGJ5dGVzKHIpLCAoJzI1NS4yNTUuMjU1LjI1NScsIDY4KSkK'

# The graphical session's environment (from its panel process), so programs the
# test starts look and behave as when started from the desktop.
SESSION_ENV = ('env $(tr "\\0" "\\n" < /proc/$(pgrep -u nuke -x lxqt-panel | head -1)/environ | '
               'grep -E "^(WAYLAND_DISPLAY|DISPLAY|XDG_[A-Z_]+|DBUS_SESSION_BUS_ADDRESS|QT_[A-Z_]+|XCURSOR_[A-Z]+)=" | tr "\\n" " ")')


def light_fraction(rgb):
    """Fraction of sampled pixels that are near-white (light widgets)."""
    n = light = 0
    for i in range(0, len(rgb) - 2, 3 * 97):
        n += 1
        light += rgb[i] > 200 and rgb[i + 1] > 200 and rgb[i + 2] > 200
    return light / n


def changed_fraction(a, b):
    """Fraction of sampled pixels that differ between two same-size screenshots."""
    if len(a) != len(b):
        return 1.0
    n = diff = 0
    for i in range(0, len(a) - 2, 3 * 97):
        n += 1
        diff += a[i:i + 3] != b[i:i + 3]
    return diff / n


def host_dns():
    """A DNS server of the build machine that answers, or None. QEMU's user
    network forwards the guest's DNS only to the host's *first* resolver; when
    that one is dead (as on the Mac this project is built on), the test points
    the VM at a working one instead (test VM only; the OS is unchanged)."""
    import socket
    q = bytes.fromhex('4e4b01000001000000000000') + b'\x07flathub\x03org\x00\x00\x01\x00\x01'
    try:
        servers = [l.split()[1] for l in open('/etc/resolv.conf') if l.startswith('nameserver')]
    except OSError:
        servers = []
    for ip in servers + ['1.1.1.1', '8.8.8.8']:
        if ':' in ip:
            continue
        try:
            s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.settimeout(2)
            s.sendto(q, (ip, 53))
            if s.recv(512)[:2] == q[:2]:
                return ip
        except OSError:
            pass
    return None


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


def brand_stats(rgb):
    """Fractions of sampled pixels in the brand's dark/blue and its accent.

    "navy" (name kept for the result keys): the dark surfaces (navy before
    NUKE-016, the Ion Graphite/Abyss greys since) or the electric-blue Ion
    wallpaper, plymouth and greeter field. "cyan": the logo's cyan edge, the
    wallpaper orb's light rim, or the Ion Blue accent (#1F6BFF)."""
    navy = cyan = n = 0
    for i in range(0, len(rgb) - 2, 3 * 97):
        r, g, b = rgb[i], rgb[i + 1], rgb[i + 2]
        n += 1
        navy += ((r < 30 and g < 45 and 12 < b < 70 and b > r)
                 or (r < 90 and g < 140 and b > 90 and b > r + 60 and b > g + 40))
        cyan += ((r < 140 and g > 150 and b > 170)
                 or (r < 80 and 90 < g < 140 and b > 230))
    return navy / n, cyan / n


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
    heads = int(args[args.index('--heads') + 1]) if '--heads' in args else 1
    if heads > 1 and gpu != 'virtio':
        sys.exit('--heads needs --gpu virtio (QEMU\'s standard VGA has one output)')
    tag = (('uefi-' if uefi else 'bios-') + gpu + ('' if entry == 0 else '-safe' if entry == 2 else f'-entry{entry}')
           + ('' if heads == 1 else f'-{heads}heads'))
    os.makedirs(RESULTS, exist_ok=True)
    res = {'gpu': gpu, 'heads': heads, 'entry': entry, 'iso': os.path.basename(iso), 'checks': {}, 'output': {},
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
        cmd += ['-vga', 'std'] if gpu == 'std' else ['-vga', 'none', '-device', f'virtio-vga,id=gpu0,max_outputs={heads}']
        # A blank 64 MiB USB stick (a file in the temporary directory).
        usb = os.path.join(tmp, 'usb.img')
        subprocess.run(['qemu-img', 'create', '-q', '-f', 'raw', usb, '64M'], check=True)
        cmd += ['-drive', f'file={usb},if=none,id=usbstick,format=raw', '-device', 'usb-storage,drive=usbstick']
        if uefi:
            share = bt.qemu_share(); vars_fd = os.path.join(tmp, 'vars.fd')
            shutil.copy(os.path.join(share, 'edk2-i386-vars.fd'), vars_fd)
            cmd += ['-drive', f'if=pflash,format=raw,unit=0,readonly=on,file={share}/edk2-x86_64-code.fd',
                    '-drive', f'if=pflash,format=raw,unit=1,file={vars_fd}']
        res['qemu'] = bt.public_cmd(cmd)
        p = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        c = bt.Console(p, logf)
        try:
            q = QMP(sock)
            shots = {}

            def shot(n, label, rgb=None, size=None, head=0):
                if rgb is None:
                    ppm = os.path.join(tmp, f'{n}.ppm')
                    if head:
                        q.cmd('screendump', filename=ppm, device='gpu0', head=head)
                    else:
                        q.cmd('screendump', filename=ppm)
                    w, h, rgb = read_ppm(ppm)
                else:
                    w, h = size
                png = os.path.join(RESULTS, f'desktop-{tag}-{n}-{label}.png')
                write_png(png, w, h, rgb)
                shots[label] = {'file': os.path.relpath(png, bt.ROOT), 'size': f'{w}x{h}', **image_stats(rgb), '_rgb': rgb}

            m = c.expect(r'Try Nuke OS', 300)
            ok('grub_menu', m)
            if not m:
                raise RuntimeError('GRUB menu never appeared on the serial console')
            time.sleep(3)
            shot('0a', 'grub')
            # The themed menu has the wallpaper behind it; the text menu has 3 colours.
            ok('grub_theme', shots['grub']['sampled_colours'] >= 8)
            if heads > 1:
                # A second monitor connected at boot: QEMU reports outputs other
                # than the first as unplugged when no viewer window shows them, so
                # the kernel is told the second connector is plugged in (as a cable
                # would). The entry is "Try Nuke OS", booted from GRUB's command
                # line with that one extra parameter.
                c.send('c')
                if not c.expect(r'grub>', 30):
                    raise RuntimeError('GRUB command line did not open')
                for line in ('linux /boot/vmlinuz $nuke_args $nuke_gui quiet loglevel=3 video=Virtual-2:1024x768@60e',
                             'initrd $nuke_ucode /boot/initrd.img', 'boot'):
                    for i in range(0, len(line), 8):           # GRUB's serial input drops fast typing
                        c.send(line[i:i + 8]); time.sleep(0.06)
                    c.send('\r'); time.sleep(1.5)
            else:
                c.send('\x1b[B' * entry + '\r')
            # While booting, watch the screen for the Plymouth splash (mostly the
            # Nuke navy, with the cyan logo).
            best, end, frames = None, time.time() + timeout, []
            while time.time() < end:
                m = c.expect(r'nuke@nukeos[^\n]*\$ ', 0.5)
                if m:
                    break
                ppm = os.path.join(tmp, 'frame.ppm')
                try:
                    q.cmd('screendump', filename=ppm)
                    w, h, rgb = read_ppm(ppm)
                except (RuntimeError, OSError, AttributeError):
                    continue
                navy, cyan = brand_stats(rgb)
                frames.append((round(time.time() - t0, 1), round(navy, 3), round(cyan, 4)))
                if os.environ.get('NUKE_TEST_FRAMES'):         # debugging: keep every boot frame
                    write_png(os.path.join(os.environ['NUKE_TEST_FRAMES'], f'frame-{len(frames):03d}.png'), w, h, rgb)
                if cyan > 0.001 and (best is None or navy > best[0]):
                    best = (navy, cyan, rgb, (w, h), round(time.time() - t0, 1))
            ok('serial_shell', m); res['t_shell'] = round(time.time() - t0, 1)
            if best:
                shot('0b', 'splash', best[2], best[3])
                res['splash'] = {'navy_fraction': round(best[0], 3), 'cyan_fraction': round(best[1], 4), 't': best[4]}
            res['boot_frames'] = frames            # (seconds, navy fraction, cyan fraction)
            # (Information only: in a VM the splash is up for about 2 s, shorter
            # than the screenshot interval. The splash is checked on demand below.)
            res['splash_seen_during_boot'] = best is not None and best[0] > 0.6
            if not m:
                raise RuntimeError('live user shell never appeared on ttyS0')

            def probe(name, shell, timeout=240):
                c.send(f'echo B""EGIN-{name}; {shell}; echo E""ND-{name}\r')
                # (The output may be empty: then END follows BEGIN directly.)
                m = c.expect(rf'BEGIN-{name}\r?\n(?:(.*?)\r?\n)?END-{name}', timeout, re.S)
                out = re.sub(r'\x1b\][^\x1b\x07]*(\x1b\\|\x07)|\x1b\[[0-9;?]*[A-Za-z]|\r', '', m.group(1) or '').strip() if m else None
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
                # First-login welcome window: installed system only, so the
                # live session must NOT open it (Albert, 2026-12-02).
                out = probe('welcome', 'if ! command -v nuke-welcome >/dev/null; then echo NOT-INSTALLED; else '
                            'sleep 30; pgrep -u nuke -x nuke-welcome >/dev/null && echo WELCOME-RUNNING; '
                            'pkill -u nuke -x nuke-welcome; sleep 2; fi; echo checked', 120)
                if 'NOT-INSTALLED' not in out:
                    ok('welcome_not_in_live', 'WELCOME-RUNNING' not in out)
            out = probe('xwayland_client', 'DISPLAY=:0 timeout 90 xkbcomp :0 /tmp/k.xkb 2>&1 | tail -2; '
                        'test -s /tmp/k.xkb && echo XKBCOMP-OK; pgrep -x Xwayland >/dev/null && echo XWAYLAND-UP', 180)
            ok('xwayland_x11_client', 'XKBCOMP-OK' in out and 'XWAYLAND-UP' in out)
            # Sound, network, Bluetooth (when installed).
            have = probe('installed', 'for c in pipewire NetworkManager bluetoothctl fastfetch plymouthd; do '
                         'command -v $c >/dev/null && echo $c; done')
            if 'pipewire' in have:
                out = probe('audio', 'for i in $(seq 30); do pgrep -u nuke -x wireplumber >/dev/null && break; sleep 2; done; '
                            'pgrep -u nuke -x pipewire >/dev/null && echo PIPEWIRE; pgrep -u nuke -x wireplumber >/dev/null && echo WIREPLUMBER; '
                            'XDG_RUNTIME_DIR=/run/user/1000 pactl info 2>/dev/null | grep -E "^Server Name"', 90)
                ok('audio_pipewire', 'PIPEWIRE' in out and 'WIREPLUMBER' in out and 'PipeWire' in out)
            if 'NetworkManager' in have:
                out = probe('network', 'systemctl is-active NetworkManager; for i in $(seq 30); do '
                            'nmcli -t -f STATE general | grep -qx connected && break; sleep 2; done; nmcli -t -f STATE general; '
                            'nmcli -t -f DEVICE,STATE device | head -3', 90)
                ok('network_manager', re.search(r'^active$', out, re.M) and re.search(r'^connected$', out, re.M))
            if 'bluetoothctl' in have:
                ok('bluetooth_enabled', 'enabled' == probe('bluetooth', 'systemctl is-enabled bluetooth').strip())
            if 'fastfetch' in have:
                out = probe('fastfetch', 'fastfetch --pipe -l none 2>&1 | grep -E "^(OS|Kernel|DE|WM|Theme|Icons|Cursor)\\b"; '
                            'neofetch --pipe -l none 2>&1 | grep -c "^OS "')
                ok('fastfetch', re.search(r'^OS\s+Nuke OS', out, re.M))
            if 'plymouthd' in have:
                probe('plymouth', 'systemctl show -p ActiveState -p Result plymouth-start.service plymouth-quit.service | tr "\\n" " "; echo; '
                      'journalctl -b -o short-monotonic --no-pager | grep -iE "plymouth|splash" | head -15; cat /proc/cmdline')
            if lxqt:
                out = probe('theme', 'grep -h -E "^(theme|icon_theme|style)=" /etc/xdg/lxqt/lxqt.conf; grep -h "^theme" /etc/xdg/Kvantum/kvantum.kvconfig; '
                            'fc-match sans-serif; fc-match monospace; '
                            'grep -h "^cursor_theme" /etc/xdg/lxqt/session.conf; grep -o "<name>[^<]*</name>" /home/nuke/.config/labwc/rc.xml | head -1')
                ok('nuke_theme', 'theme=nuke' in out and 'icon_theme=Nuke' in out and 'style=kvantum' in out
                   and 'theme=KvNuke' in out and 'Adwaita' in out and '<name>Nuke</name>' in out)
                ok('nuke_fonts', re.search(r'^Inter', out, re.M) and re.search(r'^JetBrainsMono', out, re.M))
            # Stability: compressed swap in RAM, the userspace OOM killer.
            out = probe('memory_safety', 'swapon --show=NAME,SIZE --noheadings; systemctl is-active systemd-oomd nuke-zram; '
                        'sudo journalctl -b -u nuke-zram -o cat --no-pager | tail -6 | sed "s/^/zram-log: /"')
            ok('zram_swap', re.search(r'^/dev/zram\d', out, re.M))
            ok('oomd_active', len(re.findall(r'^active$', out, re.M)) == 2)
            # Hardware support: the broad kernel, PCI/USB tools, VA-API drivers,
            # early microcode (information: QEMU's CPU has no update to apply).
            out = probe('hardware_support', 'find /usr/lib/modules/$(uname -r) -name "*.ko*" | wc -l; lspci | head -4; lsusb | head -2; '
                        'ls /usr/lib/dri/ | grep -E "_drv_video.so$" | tr "\\n" " "; echo; sudo dmesg | grep -i microcode | head -3; '
                        # Fans: on laptops that let the OS switch the fan on at
                        # the firmware's temperature thresholds, the ACPI thermal
                        # and fan drivers must be registered (they are built in).
                        'for d in /sys/bus/acpi/drivers/thermal /sys/bus/platform/drivers/acpi-fan; do [ -d $d ] && echo "driver: $d"; done; '
                        'for m in coretemp k10temp thinkpad_acpi dell_smm_hwmon; do modinfo -n $m >/dev/null 2>&1 && echo "module: $m"; done')
            mods = re.search(r'^(\d+)$', out, re.M)
            ok('kernel_modules', mods and int(mods.group(1)) > 5000)
            ok('lspci_lsusb', re.search(r'Host bridge|VGA', out) and re.search(r'^Bus \d+', out, re.M))
            ok('vaapi_drivers', all(d in out for d in ('iHD_drv_video.so', 'i965_drv_video.so', 'radeonsi_drv_video.so')))
            ok('thermal_fan_drivers', out.count('driver: ') == 2 and out.count('module: ') == 4)
            # Errors logged during boot (reviewed; listed in the result file).
            out = probe('journal_errors', 'sudo journalctl -b -p err --no-pager -o cat | sed "s/[0-9]\\{2,\\}/N/g" | sort | uniq -c | sort -rn | head -30')
            ok('journal_probe', out is not None)
            out = probe('failed_units', 'systemctl --failed --no-legend --plain | cut -d" " -f1 | tr "\\n" " "; echo')
            ok('no_failed_units', out.strip() == '')
            mem = probe('mem_used_mib', 'free -m | awk "/^Mem:/{print \\$3}"')

            # Screenshots: 1 the desktop; 2 a context menu while the right button
            # is held (labwc and Qt open menus on press; a late release over an
            # item would activate it); 3 (LXQt) a QTerminal window.
            shot(1, 'idle')
            q.move(8000, 8000); q.button('right', True); time.sleep(8)
            shot(2, 'menu')
            q.move(30000, 30000); q.button('right', False); time.sleep(1); q.key('esc'); time.sleep(2)
            ok('screen_mode_set', shots['idle']['size'] not in ('640x480', '720x400'))
            ok('menu_drawn', shots['menu']['_rgb'] != shots['idle']['_rgb'] and shots['menu']['sampled_colours'] >= 3)
            if lxqt:
                # The Nuke wallpaper (mostly brand navy) and the panel. Colour counts
                # alone also pass a garbled screen (a framebuffer laid out for another
                # mode), so the wallpaper's navy must cover most of it.
                navy, _ = brand_stats(shots['idle']['_rgb'])
                res.setdefault('brand', {})['idle_navy_fraction'] = round(navy, 3)
                ok('desktop_drawn', shots['idle']['sampled_colours'] >= 8 and navy > 0.6)
                out = probe('terminal', f'setsid {SESSION_ENV} qterminal >/tmp/qterminal.log 2>&1 & '
                            'for i in $(seq 30); do pgrep -u nuke -x qterminal >/dev/null && break; sleep 2; done; sleep 15; '
                            'pgrep -u nuke -x qterminal >/dev/null && echo RUNNING || { echo MISSING; tail -5 /tmp/qterminal.log; }', 120)
                shot(3, 'terminal')
                ok('terminal_window', 'RUNNING' in out and shots['terminal']['_rgb'] != shots['idle']['_rgb'])
                # Dark theme applied to a real application: the screen stays
                # navy and nothing large is drawn in light grey or white.
                navy, _ = brand_stats(shots['terminal']['_rgb']); light = light_fraction(shots['terminal']['_rgb'])
                res['brand'].update(terminal_navy_fraction=round(navy, 3), terminal_light_fraction=round(light, 4))
                ok('apps_dark_theme', navy > 0.7 and light < 0.01)

                # Lock screen. 1: the live user has no password, so locking is refused.
                out = probe('lock_without_password', f'{SESSION_ENV} nuke-lock; sleep 5; '
                            'pgrep -u nuke -x swaylock >/dev/null && echo LOCKED || echo NOT-LOCKED', 60)
                ok('lock_refused_without_password', 'NOT-LOCKED' in out)
                # 2: with a password, logind's lock request (as on suspend) locks.
                out = probe('lock', f'echo "nuke:{LOCK_TEST_PASSWORD}" | sudo chpasswd; '
                            'pgrep -u nuke -x swayidle >/dev/null && echo IDLE-WATCHER; sudo loginctl lock-sessions; '
                            'for i in $(seq 30); do pgrep -u nuke -x swaylock >/dev/null && break; sleep 1; done; '
                            'pgrep -u nuke -x swaylock >/dev/null && echo LOCKED || echo NOT-LOCKED', 90)
                ok('idle_locker_running', 'IDLE-WATCHER' in out)
                ok('lock_engaged', re.search(r'^LOCKED$', out, re.M))
                time.sleep(4)
                shot(5, 'lock')
                navy, cyan = brand_stats(shots['lock']['_rgb'])
                res['brand'].update(lock_navy_fraction=round(navy, 3), lock_cyan_fraction=round(cyan, 4))
                ok('lock_drawn', navy > 0.6 and cyan > 0.001 and shots['lock']['_rgb'] != shots['terminal']['_rgb'])
                # 3: a wrong password keeps it locked; the right one unlocks.
                def type_text(text):
                    for ch in text:
                        q.key({'-': 'minus'}.get(ch, ch))
                    q.key('ret')
                type_text('wrongpassword'); time.sleep(8)
                out = probe('lock_wrong', 'pgrep -u nuke -x swaylock >/dev/null && echo LOCKED || echo NOT-LOCKED', 30)
                ok('lock_rejects_wrong_password', re.search(r'^LOCKED$', out, re.M))
                time.sleep(3)
                type_text(LOCK_TEST_PASSWORD)
                out = probe('lock_right', 'for i in $(seq 30); do pgrep -u nuke -x swaylock >/dev/null || break; sleep 1; done; '
                            'pgrep -u nuke -x swaylock >/dev/null && echo LOCKED || echo UNLOCKED', 60)
                ok('unlocked_with_password', re.search(r'^UNLOCKED$', out, re.M))
                time.sleep(3)
                shot(6, 'unlocked')
                ok('desktop_after_unlock', brand_stats(shots['unlocked']['_rgb'])[0] > 0.6)

                # Applications: Flathub preconfigured, the nuke command, the
                # Nuke Software store. (QEMU's user network reaches the internet:
                # the catalogue download and search are recorded, not required.)
                if 'YES' in probe('store_installed', 'command -v nuke-software >/dev/null && echo YES'):
                    dns = host_dns()
                    res['test_dns'] = dns
                    if dns:
                        out = probe('dns', f'sudo resolvectl dns $(ip route | awk "/^default/{{print \\$5; exit}}") {dns}; '
                                    'getent hosts dl.flathub.org | head -1', 60)
                        ok('dns_lookup', re.search(r'^[0-9a-f:.]+\s', out, re.M))
                    out = probe('apps', 'flatpak remotes --system --columns=name; nuke help | head -1; '
                                f'(setsid {SESSION_ENV} nuke-software >/tmp/nuke-software.log 2>&1 &); '
                                'for i in $(seq 30); do pgrep -u nuke -x nuke-software >/dev/null && break; sleep 2; done; sleep 90; '
                                'pgrep -u nuke -x nuke-software >/dev/null && echo STORE-RUNNING || tail -5 /tmp/nuke-software.log; '
                                'flatpak remotes --user --columns=name | sed "s/^/user-remote: /"; '
                                'ls ~/.local/share/flatpak/appstream/flathub/x86_64/active/ 2>/dev/null | grep -c appstream', 240)
                    ok('flathub_configured', re.search(r'^flathub$', out, re.M))
                    ok('nuke_command', 'applications on Nuke OS' in out)
                    ok('store_running', 'STORE-RUNNING' in out)
                    res['apps'] = {'user_remote': 'user-remote: flathub' in out,
                                   'catalogue_downloaded': bool(re.search(r'^[1-9]$', out, re.M))}
                    if dns:      # internet reachable: the catalogue must download
                        ok('store_catalogue', res['apps']['catalogue_downloaded'])
                    shot(7, 'store')
                    navy, cyan = brand_stats(shots['store']['_rgb'])
                    res['brand'].update(store_navy_fraction=round(navy, 3), store_cyan_fraction=round(cyan, 4))
                    ok('store_drawn', navy > 0.5 and shots['store']['_rgb'] != shots['unlocked']['_rgb'])
                    out = probe('nuke_search', 'timeout 120 nuke search firefox 2>&1 | head -3', 180)
                    res['apps']['search_finds_firefox'] = 'org.mozilla.firefox' in out
                    if dns:
                        ok('nuke_search', res['apps']['search_finds_firefox'])
                    probe('store_close', 'pkill -u nuke -x nuke-software; echo closed', 30)

                # The shared MIME database knows every type an installed package
                # defines (file types in the file manager and "Open with").
                out = probe('mime', r"""for f in /usr/share/mime/packages/*.xml; do grep -o '<mime-type type="[^"]*"' "$f" | cut -d'"' -f2; done | sort -u > /tmp/mime-want; """
                            r"""cat /usr/share/mime/types /usr/share/mime/aliases | tr ' ' '\n' | sort -u > /tmp/mime-have; """
                            r"""echo "mime-missing=$(comm -23 /tmp/mime-want /tmp/mime-have | wc -l) of $(wc -l < /tmp/mime-want)"; comm -23 /tmp/mime-want /tmp/mime-have | head -5""", 60)
                ok('mime_database_complete', re.search(r'mime-missing=0 of [1-9]', out))

                # File manager services: trusted installer icon (gvfs metadata),
                # the Trash (gvfs), disks seen by udisks2 (USB drives mount
                # through it).
                if 'YES' in probe('gvfs_installed', 'test -x /usr/libexec/gvfsd && echo YES'):
                    out = probe('files', f'{SESSION_ENV} gio info -a metadata::trust ~/Desktop/nuke-installer.desktop 2>&1 | grep -c "metadata::trust: true"; '
                                f'echo test > ~/trash-test.txt; {SESSION_ENV} gio trash ~/trash-test.txt && ls ~/.local/share/Trash/files/ | grep -c trash-test; '
                                'udisksctl status 2>&1 | tail -n +3 | head -4; systemctl is-active udisks2', 120)
                    lines = out.splitlines()
                    ok('installer_icon_trusted', lines[:1] == ['1'])
                    ok('trash_works', len(lines) > 1 and lines[1] == '1')
                    ok('udisks2_sees_disks', 'QEMU' in out and re.search(r'^active$', out, re.M))
                    # The USB stick: partitioned and formatted (FAT32, like a stick
                    # from a shop) here as root, then mounted, written
                    # and unmounted as the desktop user through udisks2, as the file
                    # manager does (from the user's session manager, so polkit sees
                    # the active graphical session).
                    out = probe('usb_stick', 'd=$(lsblk -dnpo NAME,TRAN | awk \'$2=="usb"{print $1; exit}\'); echo "disk=$d"; '
                                'echo ",,c" | sudo sfdisk -q "$d" && sudo udevadm settle && d=${d}1 && echo "dev=$d" && '
                                'sudo mkfs.fat -F 32 -n NUKEUSB "$d" >/dev/null && sudo udevadm trigger --action=change "$d" && sudo udevadm settle; '
                                'for i in $(seq 40); do udisksctl info -b "$d" | grep -q "IdUsage: *filesystem" && break; sleep 0.5; done; '
                                f'{SESSION_ENV} systemd-run --user --wait --pipe --quiet udisksctl mount -b "$d" 2>&1; '
                                'm=$(findmnt -no TARGET "$d"); echo "mounted=$m"; echo hello > "$m/nuke.txt" && echo WRITE-OK; '
                                f'{SESSION_ENV} systemd-run --user --wait --pipe --quiet udisksctl unmount -b "$d" 2>&1; '
                                'findmnt -no TARGET "$d" >/dev/null || echo UNMOUNTED', 120)
                    ok('usb_stick_mounts_as_user', re.search(r'mounted=/run/media/nuke/NUKEUSB', out) and 'WRITE-OK' in out)
                    ok('usb_stick_unmounts', 'UNMOUNTED' in out)
            if lxqt:
                # Wi-Fi, as a user does it. The network applet (nm-tray) runs with
                # its icon in the panel; mac80211_hwsim gives two virtual radios and
                # NetworkManager runs a WPA2 access point on one. A click on the
                # icon (the panel's StatusNotifierItem Activate call) opens Nuke
                # Wi-Fi, which lists the network; Enter, the password and Enter
                # join it from the desktop session (so through the Nuke OS polkit
                # rule, without an administrator password).
                out = probe('network_applet', 'for i in $(seq 30); do pgrep -u nuke -x nm-tray >/dev/null && break; sleep 2; done; '
                            'P=$(pgrep -u nuke -x nm-tray | head -1); echo "nmtray-pid=$P"; '
                            'for i in $(seq 45); do for it in $(' + SESSION_ENV + ' dbus-send --session --print-reply '
                            '--dest=org.kde.StatusNotifierWatcher /StatusNotifierWatcher org.freedesktop.DBus.Properties.Get '
                            'string:org.kde.StatusNotifierWatcher string:RegisteredStatusNotifierItems | grep -o \'"[^"]*/[^"]*"\' | tr -d \'"\'); do '
                            'n=${it%%/*}; pid=$(' + SESSION_ENV + ' dbus-send --session --print-reply --dest=org.freedesktop.DBus / '
                            'org.freedesktop.DBus.GetConnectionUnixProcessID string:$n | awk \'/uint32/{print $2}\'); '
                            '[ "$pid" = "$P" ] && { echo "nmtray-item=$it"; break 2; }; done; sleep 2; done; '
                            'pkcheck --action-id org.freedesktop.NetworkManager.settings.modify.system --process $P >/dev/null 2>&1; echo "applet-polkit=$?"', 150)
                ok('network_applet_running', re.search(r'nmtray-pid=\d+', out))
                item = re.search(r'nmtray-item=(\S+?)(/\S+)', out)
                ok('network_icon_in_panel', item)
                ok('wifi_no_password_prompt', 'applet-polkit=0' in out)
                if item:
                    # The icon is a Nuke glyph, named: nm-tray publishes an
                    # IconName only when its icon theme resolves one of its names
                    # (src/icons.cpp:114-120); otherwise it sends the pixels of
                    # its bundled default.svg, the grey tile of NUKE-016 pass 8-10.
                    out = probe('network_icon_name', 'for i in $(seq 15); do n=$(' + SESSION_ENV + ' dbus-send --session --print-reply '
                                f'--dest={item.group(1)} {item.group(2)} org.freedesktop.DBus.Properties.Get '
                                'string:org.kde.StatusNotifierItem string:IconName | sed -n \'s/.*string "\\(.*\\)".*/\\1/p\'); '
                                '[ -n "$n" ] && break; sleep 2; done; echo "icon-name=$n"; '
                                '[ -n "$n" ] && [ -e "/usr/share/icons/Nuke/symbolic/status/$n.svg" ] && echo NUKE-GLYPH', 60)
                    ok('network_icon_is_nuke_glyph', 'NUKE-GLYPH' in out)
                if 'NetworkManager' in have and item:
                    out = probe('wifi_ap', 'sudo modprobe mac80211_hwsim radios=2 && for i in $(seq 30); do '
                                '[ $(nmcli -t -f TYPE device | grep -cx wifi) -ge 2 ] && break; sleep 1; done; '
                                'set -- $(nmcli -t -f DEVICE,TYPE device | awk -F: \'$2=="wifi"{print $1}\'); AP=$1; STA=$2; echo "radios=$AP,$STA"; '
                                'sudo nmcli con add type wifi ifname $AP con-name nuke-test-ap autoconnect no ssid NukeTestAP mode ap '
                                '802-11-wireless.band bg 802-11-wireless.channel 6 wifi-sec.key-mgmt wpa-psk wifi-sec.proto rsn '
                                'wifi-sec.pairwise ccmp wifi-sec.group ccmp wifi-sec.psk nuke-wifi-test '
                                'ipv4.method manual ipv4.addresses 10.42.99.1/24 ipv6.method disabled >/dev/null && '
                                'sudo nmcli -w 60 con up nuke-test-ap >/dev/null && echo AP-UP; '
                                f'echo {TEST_DHCPD_B64} | base64 -d > /tmp/nuke-test-dhcpd.py; '
                                # The Nuke OS firewall drops incoming connections; the test's
                                # access point must accept its clients' DHCP requests.
                                'sudo nft insert rule inet nuke_filter input iifname $AP udp dport 67 accept; '
                                '(sudo setsid python3 /tmp/nuke-test-dhcpd.py $AP >/tmp/nuke-test-dhcpd.log 2>&1 &); '
                                'for i in 1 2 3 4 5 6 7 8; do sudo nmcli device wifi rescan ifname $STA 2>/dev/null; sleep 4; '
                                'nmcli -t -f SSID,SECURITY device wifi list ifname $STA | grep -q "^NukeTestAP:" && break; done; '
                                'nmcli -t -f SSID,SECURITY device wifi list ifname $STA | grep "^NukeTestAP:" | sed "s/^/seen: /"', 240)
                    ok('wifi_access_point_up', 'AP-UP' in out)
                    ok('wifi_scan_finds_network', re.search(r'^seen: NukeTestAP:.*WPA2', out, re.M))
                    m = re.search(r'radios=\S+,(\S+)', out)
                    sta = m.group(1) if m else 'wlan1'
                    q.move(3000, 8000); time.sleep(1)     # new windows open on the pointer's screen
                    out = probe('wifi_click', f'{SESSION_ENV} dbus-send --session --type=method_call --dest={item.group(1)} {item.group(2)} '
                                'org.kde.StatusNotifierItem.Activate int32:1100 int32:780; '
                                'for i in $(seq 20); do pgrep -u nuke -x nuke-wifi >/dev/null && break; sleep 1; done; sleep 15; '
                                'pgrep -u nuke -x nuke-wifi >/dev/null && echo WIFI-WINDOW', 90)
                    ok('wifi_click_opens_window', 'WIFI-WINDOW' in out)
                    shot('9a', 'wifi')
                    navy, _ = brand_stats(shots['wifi']['_rgb'])
                    ok('wifi_window_drawn', navy > 0.5 and changed_fraction(shots['wifi']['_rgb'], shots['unlocked']['_rgb']) > 0.03)
                    # Join NukeTestAP with the keyboard: it is the selected network.
                    q.key('ret'); time.sleep(4)
                    shot('9b', 'wifi-password')
                    for ch in 'nuke-wifi-test':
                        q.key({'-': 'minus'}.get(ch, ch))
                    q.key('ret')
                    out = probe('wifi_join', 'for i in $(seq 60); do [ "$(nmcli -g GENERAL.STATE device show ' + str(sta) + ' | cut -d" " -f1)" = 100 ] && break; sleep 1; done; '
                                f'iw dev {sta} link | grep -E "Connected to|SSID" | sed "s/^[[:space:]]*/link: /"; '
                                f'nmcli -g GENERAL.STATE device show {sta} | sed "s/^/state: /"; '
                                f'ip -4 -o addr show {sta} | grep -o "inet [0-9./]*" | sed "s/^/address: /"; '
                                'sudo tail -3 /tmp/nuke-test-dhcpd.log | sed "s/^/dhcpd: /"; '
                                'nmcli -t -f NAME,TYPE con show | grep -c "^NukeTestAP:"', 120)
                    ok('wifi_wpa2_connects', re.search(r'^link: SSID: NukeTestAP$', out, re.M) and re.search(r'^state: 100 ', out, re.M)
                       and 'address: inet 10.42.99.2/24' in out)
                    time.sleep(3)
                    shot('9c', 'wifi-connected')
                    probe('wifi_cleanup', 'pkill -u nuke -x nuke-wifi; sudo pkill -f nuke-test-dhcpd; sudo nmcli con delete NukeTestAP nuke-test-ap >/dev/null 2>&1; '
                          'sudo modprobe -r mac80211_hwsim; echo cleaned', 60)

                # Displays: Nuke Displays replaces LXQt's monitor settings (which
                # cannot drive labwc) in the menu; the window opens and reads the
                # outputs through wlr-randr.
                out = probe('displays_menu', 'grep -c "^NoDisplay=true" /usr/share/applications/lxqt-config-monitor.desktop; '
                            'grep -h "^Exec=" /usr/share/applications/nuke-displays.desktop; '
                            f'{SESSION_ENV} nuke-displays --list | sed "s/^/output: /"', 60)
                outputs = []
                for name, state, rest in re.findall(r'^output: (\S+) (on|off)\b(.*)$', out, re.M):
                    g = re.search(r'(\d+)x(\d+) at (-?\d+),(-?\d+)', rest)
                    outputs.append({'name': name, 'on': state == 'on',
                                    'w': int(g.group(1)) if g else 0, 'h': int(g.group(2)) if g else 0})
                res['displays'] = outputs
                ok('displays_in_menu', re.search(r'^1$', out, re.M) and 'Exec=nuke-displays' in out)
                ok('displays_reads_outputs', any(o['on'] for o in outputs))
                q.move(3000, 8000); time.sleep(1)
                out = probe('displays_window', f'(setsid {SESSION_ENV} nuke-displays >/tmp/nuke-displays.log 2>&1 &); '
                            'for i in $(seq 20); do pgrep -u nuke -x nuke-displays >/dev/null && break; sleep 1; done; sleep 15; '
                            'pgrep -u nuke -x nuke-displays >/dev/null && echo DISPLAYS-RUNNING || tail -5 /tmp/nuke-displays.log', 90)
                shot(10, 'displays')
                navy, _ = brand_stats(shots['displays']['_rgb'])
                ok('displays_window', 'DISPLAYS-RUNNING' in out and navy > 0.5
                   and changed_fraction(shots['displays']['_rgb'], shots['unlocked']['_rgb']) > 0.05)
                probe('displays_close', 'pkill -u nuke -x nuke-displays; echo closed', 30)

                if heads > 1:
                    # Two monitors: both on, the desktop on both, and a layout saved
                    # in Nuke Displays survives being disturbed (kanshi restores it).
                    on = sorted((o for o in outputs if o['on']), key=lambda o: o['name'])
                    ok('two_displays_on', len(on) == 2)
                    time.sleep(2)
                    shot(11, 'second-screen', head=1)
                    navy, _ = brand_stats(shots['second-screen']['_rgb'])
                    res.setdefault('brand', {})['second_screen_navy_fraction'] = round(navy, 3)
                    ok('second_display_drawn', navy > 0.6)
                    if len(on) == 2:
                        a, aw, ah, b = on[0]['name'], on[0]['w'], on[0]['h'], on[1]['name']
                        # Put the second display below the first, save, then move it
                        # away with wlr-randr: kanshi must put it back.
                        out = probe('displays_layout',
                                    f'{SESSION_ENV} nuke-displays --set {a}:pos=0,0 --set {b}:pos=0,{ah} --save; '
                                    f'{SESSION_ENV} nuke-displays --list | sed "s/^/saved: /"; '
                                    'grep -c "nuke-displays begin" ~/.config/kanshi/config; '
                                    'sleep 2; pgrep -u nuke -x kanshi >/dev/null && echo KANSHI-RUNNING; '
                                    f'{SESSION_ENV} wlr-randr --output {b} --pos {aw},0; sleep 1; '
                                    f'{SESSION_ENV} nuke-displays --list | sed "s/^/moved: /"; '
                                    'pkill -HUP -u nuke -x kanshi; sleep 4; '
                                    f'{SESSION_ENV} nuke-displays --list | sed "s/^/restored: /"; '
                                    '/usr/lib/nukeos/nuke-kanshi; echo "launcher-rc=$?"', 120)
                        ok('displays_layout_applied', re.search(rf'^saved: {re.escape(b)} on .* at 0,{ah} ', out, re.M))
                        ok('displays_layout_saved', re.search(r'^1$', out, re.M) and 'KANSHI-RUNNING' in out)
                        ok('displays_layout_restored', re.search(rf'^moved: {re.escape(b)} on .* at {aw},0 ', out, re.M)
                           and re.search(rf'^restored: {re.escape(b)} on .* at 0,{ah} ', out, re.M))
                        # The window with two screens (for the record).
                        probe('displays_window_dual', f'(setsid {SESSION_ENV} nuke-displays >/tmp/nuke-displays.log 2>&1 &); sleep 15; echo shown', 60)
                        shot(12, 'displays-dual')
                        probe('displays_close_dual', 'pkill -u nuke -x nuke-displays; echo closed', 30)
            if 'plymouthd' in have and sddm:
                # The boot splash, on demand: free the display, run Plymouth with the
                # Nuke theme exactly as at boot, take a screenshot, quit.
                probe('splash_start', 'sudo systemctl stop sddm; sleep 3; sudo plymouthd --mode=boot --ignore-serial-consoles; '
                      'sleep 1; sudo plymouth show-splash; sleep 12; echo shown', 120)
                shot(8, 'splash')
                probe('splash_quit', 'sudo plymouth quit; sleep 2; echo quit', 60)
                navy, cyan = brand_stats(shots['splash']['_rgb'])
                res['splash'] = {'navy_fraction': round(navy, 3), 'cyan_fraction': round(cyan, 4)}
                ok('boot_splash', navy > 0.6 and cyan > 0.001)
            if sddm:
                # The login screen itself (the live system skips it with
                # autologin): drop the live autologin and restart SDDM.
                out = probe('greeter', 'sudo rm -f /etc/sddm.conf.d/20-nukeos-live.conf; sudo systemctl restart sddm; '
                            'for i in $(seq 60); do pgrep -u sddm -f sddm-greeter >/dev/null && break; sleep 2; done; sleep 15; '
                            'pgrep -a -u sddm | sed "s/^[0-9]* //"', 240)
                ok('greeter_running', re.search(r'sddm-greeter', out))
                ok('greeter_compositor_locked', re.search(r'labwc -C /usr/share/nukeos/sddm-labwc', out))
                shot(4, 'greeter')
                navy, cyan = brand_stats(shots['greeter']['_rgb'])
                res.setdefault('brand', {}).update(greeter_navy_fraction=round(navy, 3), greeter_cyan_fraction=round(cyan, 4))
                ok('greeter_drawn', shots['greeter']['sampled_colours'] >= 8 and navy > 0.6 and cyan > 0.001
                   and shots['greeter']['_rgb'] != shots['idle']['_rgb'])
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
