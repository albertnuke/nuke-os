#!/usr/bin/env python3
"""Install Nuke OS with the real installer onto a blank virtual disk, then boot it.

Usage: qemu-install-test.py ISO [--bios] [--keep-disk DIR]

Phase 1, live system: QEMU boots the ISO with a blank 24 GiB virtual disk (a
qcow2 file in a temporary directory: no real disk is ever touched). The test
starts the Nuke Installer (Calamares) with a test copy of its configuration
that differs only in presets (erase the disk; the test user's name), and
drives it with the keyboard through QMP: welcome, location, keyboard,
partitions, user and password, summary, install. It waits for the
installation to finish and checks the result on the disk.

Phase 2, installed system: QEMU boots the virtual disk alone. The test adds a
serial console to the installed boot entry (only to observe it) and checks:
the installed system boots, SDDM shows the login screen (no autologin), the
test user logs in with the password set in the installer and gets the LXQt
desktop, sudo works for that user, root stays locked, the firewall is on,
and no unit failed.

Results: tests/results/install-{uefi,bios}.json, screenshots and console log.
The test password is a throw-away value used only inside this test VM.
"""
import json, os, re, shutil, subprocess, sys, tempfile, time
import importlib.util

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location('dt', os.path.join(HERE, '..', 'boot', 'qemu-desktop-test.py'))
dt = importlib.util.module_from_spec(_spec); sys.dont_write_bytecode = True; _spec.loader.exec_module(dt)
bt = dt.bt
RESULTS = bt.RESULTS

TEST_USER = 'nuketest'
TEST_NAME = 'Nuke Test'
TEST_PASSWORD = 'installtest'          # throw-away value, test VM only


def chord(q, *keys):
    """Press keys together (e.g. alt + n), release in reverse order."""
    ev = lambda k, d: {'type': 'key', 'data': {'down': d, 'key': {'type': 'qcode', 'data': k}}}
    for k in keys:
        q.cmd('input-send-event', events=[ev(k, True)]); time.sleep(0.05)
    for k in reversed(keys):
        q.cmd('input-send-event', events=[ev(k, False)]); time.sleep(0.05)
    time.sleep(1.5)


def type_text(q, text):
    shifted = {'_': 'minus'}
    for ch in text:
        if ch == ' ':
            q.key('spc')
        elif ch.isupper():
            chord(q, 'shift', ch.lower())
        elif ch in shifted:
            chord(q, 'shift', shifted[ch])
        else:
            q.key(ch)


def main():
    args = sys.argv[1:]
    if not args:
        sys.exit(__doc__)
    iso = os.path.abspath(args[0])
    uefi = '--bios' not in args
    tag = 'uefi' if uefi else 'bios'
    keep = args[args.index('--keep-disk') + 1] if '--keep-disk' in args else None
    os.makedirs(RESULTS, exist_ok=True)
    res = {'firmware': tag, 'iso': os.path.basename(iso), 'checks': {}, 'output': {},
           'started': time.strftime('%Y-%m-%dT%H:%M:%S%z'), 'accel': 'tcg (software emulation)'}
    ok = lambda k, v: res['checks'].__setitem__(k, bool(v))
    t0 = time.time()
    tmp = tempfile.mkdtemp(prefix='nuke-install-')
    disk = os.path.join(tmp, 'disk.qcow2')
    subprocess.run(['qemu-img', 'create', '-q', '-f', 'qcow2', disk, '24G'], check=True)
    share = bt.qemu_share()
    fw = []
    if uefi:
        vars_fd = os.path.join(tmp, 'vars.fd')
        shutil.copy(os.path.join(share, 'edk2-i386-vars.fd'), vars_fd)
        fw = ['-drive', f'if=pflash,format=raw,unit=0,readonly=on,file={share}/edk2-x86_64-code.fd',
              '-drive', f'if=pflash,format=raw,unit=1,file={vars_fd}']
    shots = {}
    # UEFI: an NVMe disk, as in current laptops. BIOS: a SATA disk, as in the
    # older laptops that still boot that way.
    if uefi:
        diskdev, DISK = ['-device', 'nvme,drive=d0,serial=NUKETEST'], '/dev/nvme0n1'
    else:
        diskdev, DISK = ['-device', 'ide-hd,drive=d0,bus=ide.4'], '/dev/sda'
    res['disk'] = DISK

    def qemu(phase, with_iso):
        sock = os.path.join(tmp, f'qmp-{phase}.sock')
        cmd = ['qemu-system-x86_64', '-machine', 'q35', '-cpu', 'max', '-smp', '4', '-m', '4096',
               '-display', 'none', '-monitor', 'none', '-serial', 'stdio', '-no-reboot',
               '-nic', 'user,model=e1000', '-qmp', f'unix:{sock},server=on,wait=off',
               '-device', 'qemu-xhci', '-device', 'usb-tablet', '-device', 'usb-kbd', '-vga', 'std',
               '-drive', f'file={disk},if=none,id=d0,format=qcow2'] + diskdev + fw
        if with_iso:
            cmd += ['-drive', f'file={iso},media=cdrom,readonly=on', '-boot', 'd']
        logf = open(os.path.join(RESULTS, f'install-{tag}-{phase}.log'), 'w')
        p = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        return p, bt.Console(p, logf), dt.QMP(sock), logf

    def shot(q, name):
        ppm = os.path.join(tmp, f'{name}.ppm')
        q.cmd('screendump', filename=ppm)
        w, h, rgb = dt.read_ppm(ppm)
        dt.write_png(os.path.join(RESULTS, f'install-{tag}-{name}.png'), w, h, rgb)
        shots[name] = rgb
        return rgb

    def make_probe(c, prefix):
        def probe(name, shell, timeout=240):
            shell = shell.replace('{DISK}', DISK)
            c.send(f'echo B""EGIN-{name}; {shell}; echo E""ND-{name}\r')
            m = c.expect(rf'BEGIN-{name}\r?\n(?:(.*?)\r?\n)?END-{name}', timeout, re.S)
            out = re.sub(r'\x1b\][^\x1b\x07]*(\x1b\\|\x07)|\x1b\[[0-9;?]*[A-Za-z]|\r', '', m.group(1) or '').strip() if m else None
            res['output'][f'{prefix}:{name}'] = out
            return out or ''
        return probe

    try:
        # ---------------- phase 1: install from the live system ----------------
        p, c, q, logf = qemu('live', True)
        m = c.expect(r'Try Nuke OS', 300)
        if not m:
            raise RuntimeError('GRUB menu not seen')
        time.sleep(2); c.send('\r')
        if not c.expect(r'nuke@nukeos[^\n]*\$ ', 900):
            raise RuntimeError('live shell not reached')
        probe = make_probe(c, 'live')
        out = probe('panel', 'for i in $(seq 120); do pgrep -u nuke -x lxqt-panel >/dev/null && break; sleep 2; done; sleep 20; '
                    'pgrep -u nuke -x lxqt-panel >/dev/null && echo UP', 360)
        ok('live_desktop', 'UP' in out)
        ok('installer_on_desktop', 'YES' in probe('desktop_icon', 'test -L /home/nuke/Desktop/nuke-installer.desktop && echo YES'))
        # Test copy of the installer configuration: presets only.
        probe('test_config', 'sudo rm -rf /tmp/caltest; sudo cp -a /etc/calamares /tmp/caltest; '
              'sudo sed -i "s/^initialPartitioningChoice:.*/initialPartitioningChoice: erase/" /tmp/caltest/modules/partition.conf; '
              f'printf "presets:\\n    fullName:\\n        value: \\"{TEST_NAME}\\"\\n        editable: true\\n'
              f'    loginName:\\n        value: \\"{TEST_USER}\\"\\n        editable: true\\n" | sudo tee -a /tmp/caltest/modules/users.conf >/dev/null; '
              'sudo grep -c "" /tmp/caltest/modules/users.conf')
        out = probe('start', f'(setsid {dt.SESSION_ENV} nuke-installer -d -c /tmp/caltest >/tmp/installer.log 2>&1 &); '
                    'for i in $(seq 90); do pgrep -x calamares >/dev/null && break; sleep 2; done; sleep 40; '
                    'pgrep -x calamares >/dev/null && echo RUNNING || { echo MISSING; tail -20 /tmp/installer.log; }', 300)
        ok('installer_started', 'RUNNING' in out)
        if 'RUNNING' not in out:
            raise RuntimeError('installer did not start')
        shot(q, '1-welcome')
        chord(q, 'alt', 'n'); time.sleep(4); shot(q, '2-location')
        chord(q, 'alt', 'n'); time.sleep(4); shot(q, '3-keyboard')
        chord(q, 'alt', 'n'); time.sleep(8); shot(q, '4-partitions')
        chord(q, 'alt', 'n'); time.sleep(4); shot(q, '5-users')
        # Focus starts in "full name" (preset); then login name, host name, password, repeat.
        for _ in range(3):
            q.key('tab'); time.sleep(0.4)
        type_text(q, TEST_PASSWORD); q.key('tab'); time.sleep(0.4); type_text(q, TEST_PASSWORD)
        time.sleep(2); shot(q, '6-users-filled')
        chord(q, 'alt', 'n'); time.sleep(5); shot(q, '7-summary')
        chord(q, 'alt', 'i'); time.sleep(4); shot(q, '8-confirm')
        chord(q, 'alt', 'i'); time.sleep(30); shot(q, '9-installing')
        # Wait for the installer to finish (the last job unmounts the target).
        out = probe('finish', 'for i in $(seq 360); do sudo grep -qE "Installation failed:|Notification not sent; completion:" '
                    '/root/.cache/calamares/session.log 2>/dev/null && break; '
                    'findmnt -rn -o TARGET | grep -q "^/tmp/calamares-root" || { [ $i -gt 30 ] && break; }; sleep 5; done; '
                    'sleep 10; sudo grep -iE "error|failed|warning" /root/.cache/calamares/session.log | grep -viE "no error|0 errors" | tail -25; '
                    'findmnt -rn -o TARGET | grep -c "^/tmp/calamares-root" ; echo MOUNTS-ABOVE', 2400)
        shot(q, '10-finished')
        res['output']['live:calamares_log_tail'] = probe('cal_tail', 'sudo tail -40 /root/.cache/calamares/session.log')
        failed = probe('cal_failed', 'sudo grep -A4 "Installation failed:" /root/.cache/calamares/session.log | head -8')
        ok('installer_succeeded', not failed.strip())
        if failed.strip():
            raise RuntimeError('the installer reported a failure: ' + failed.strip()[:400])
        # Inspect the disk the installer wrote.
        out = probe('disk', 'sudo sfdisk -l {DISK} | tail -6; sudo blkid {DISK}* | sed "s/UUID=\\"[^\\"]*\\"//g"; '
                    'R=$(sudo blkid -L "" 2>/dev/null); r=$(lsblk -lnpo NAME,FSTYPE {DISK} | awk \'$2=="ext4"{print $1}\' | head -1); '
                    'sudo mkdir -p /mnt/t; sudo mount -o ro $r /mnt/t && { ls /mnt/t/boot; sudo cat /mnt/t/etc/fstab | grep -v "^#"; '
                    f'grep -q "^{TEST_USER}:" /mnt/t/etc/passwd && echo USER-OK; sudo grep "^{TEST_USER}:" /mnt/t/etc/group /mnt/t/etc/gshadow 2>/dev/null | head -2; '
                    f'sudo grep -qE "^{TEST_USER}:[$]" /mnt/t/etc/shadow && echo HASH-OK; sudo grep -E "^root:" /mnt/t/etc/shadow | cut -d: -f2 | head -c 1; echo; '
                    'test -f /mnt/t/boot/grub/grub.cfg && echo GRUBCFG-OK; sudo grep -c "menuentry" /mnt/t/boot/grub/grub.cfg; '
                    'ls /mnt/t/etc/sddm.conf.d/; test -e /mnt/t/usr/share/applications/nuke-installer.desktop && echo LAUNCHER-LEFT; '
                    'cat /mnt/t/etc/hostname; sudo umount /mnt/t; }', 120)
        ok('installed_kernel_initrd_microcode', all(f in out for f in ('vmlinuz-6.18.66-nukeos', 'initrd.img-6.18.66-nukeos', 'microcode.cpio')))
        ok('installed_fstab', re.search(r'UUID=\S+\s+/\s+ext4', out))
        ok('installed_user', 'USER-OK' in out and 'HASH-OK' in out)
        ok('installed_grub_cfg', 'GRUBCFG-OK' in out)
        ok('installer_launcher_removed', 'LAUNCHER-LEFT' not in out)
        if uefi:
            out = probe('efi', 'sudo efibootmgr | grep -iE "^BootOrder|nukeos"; e=$(lsblk -lnpo NAME,FSTYPE {DISK} | awk \'$2=="vfat"{print $1}\' | head -1); '
                        'sudo mkdir -p /mnt/e; sudo mount -o ro $e /mnt/e && { find /mnt/e/EFI -iname "*.efi" | sort; sudo umount /mnt/e; }')
            ok('efi_boot_entry', re.search(r'Boot\d+\*?\s+nukeos', out, re.I))
            ok('efi_fallback_loader', re.search(r'/EFI/BOOT/BOOTX64\.EFI', out, re.I))
        # Observe the installed system on a serial console: add console= to the
        # kernel lines of its grub.cfg (the only change the test makes to it).
        out = probe('serial_console', 'r=$(lsblk -lnpo NAME,FSTYPE {DISK} | awk \'$2=="ext4"{print $1}\' | head -1); '
                    'sudo mount $r /mnt/t && sudo sed -i -E "/^\\s*linux\\s/ s|$| console=ttyS0,115200 console=tty0|" /mnt/t/boot/grub/grub.cfg && '
                    'sudo grep -c "console=ttyS0" /mnt/t/boot/grub/grub.cfg; sudo umount /mnt/t')
        ok('serial_console_added', re.search(r'^[1-9]', out, re.M))
        c.send('sudo systemctl poweroff\r')
        try:
            p.wait(timeout=180)
        except subprocess.TimeoutExpired:
            p.kill()
        logf.close()

        # ---------------- phase 2: boot the installed system ----------------
        p2, c2, q2, logf2 = qemu('installed', False)
        t_boot = time.time()
        m = c2.expect(r'login: ', 900)
        ok('installed_boots_to_login', m)
        res['t_installed_login_prompt_s'] = round(time.time() - t_boot, 1)
        if not m:
            time.sleep(5); shot(q2, '11-installed-no-login')
            raise RuntimeError('installed system: no login prompt on the serial console')
        # Log in on the serial console with the account made in the installer.
        c2.send(f'{TEST_USER}\r'); c2.expect(r'[Pp]assword: ', 30); c2.send(f'{TEST_PASSWORD}\r')
        m = c2.expect(rf'{TEST_USER}@[^\n]*\$ ', 60)
        ok('installed_user_login_serial', m)
        if not m:
            raise RuntimeError('could not log in as the installed user')
        probe2 = make_probe(c2, 'installed')
        out = probe2('state', 'systemctl is-system-running --wait; systemctl --failed --no-legend --plain | cut -d" " -f1 | tr "\\n" " "; echo; '
                     'findmnt -no SOURCE,FSTYPE,OPTIONS /; test -e /run/nukeos/live && echo LIVE-MARKER || echo NOT-LIVE; '
                     'cat /etc/hostname; id -nG', 300)
        ok('installed_running', re.search(r'^running$', out, re.M))
        ok('installed_root_rw_ext4', re.search(r'ext4\s+rw', out))
        ok('installed_not_live', 'NOT-LIVE' in out)
        ok('installed_user_in_wheel', re.search(r'\bwheel\b', out))
        out = probe2('admin', f'sudo -n true 2>/dev/null && echo SUDO-NOPASSWD || echo SUDO-NEEDS-PASSWORD; '
                     f'echo {TEST_PASSWORD} | sudo -S -p "" true && echo SUDO-OK; '
                     f'echo {TEST_PASSWORD} | sudo -S -p "" passwd -S root | cut -d" " -f2; '
                     f'echo {TEST_PASSWORD} | sudo -S -p "" nft list ruleset | grep -c "policy drop"; '
                     'swapon --show=NAME --noheadings; systemctl is-active systemd-oomd sddm', 120)
        ok('installed_sudo_with_password', 'SUDO-NEEDS-PASSWORD' in out and 'SUDO-OK' in out)
        ok('installed_root_locked', re.search(r'^L$', out, re.M))
        ok('installed_firewall', re.search(r'^[1-9]$', out, re.M))
        ok('installed_zram', '/dev/zram0' in out)
        ok('installed_services', len(re.findall(r'^active$', out, re.M)) == 2)
        probe2('journal_errors', f'echo {TEST_PASSWORD} | sudo -S -p "" journalctl -b -p err --no-pager -o cat | sort | uniq -c | sort -rn | head -20; '
               f'echo {TEST_PASSWORD} | sudo -S -p "" journalctl -b -u nuke-zram -o cat --no-pager | tail -6 | sed "s/^/zram-log: /"')
        # The graphical login screen (no autologin), then a real login with the
        # installer-made password, typed on the keyboard.
        out = probe2('greeter', 'for i in $(seq 60); do pgrep -u sddm -f sddm-greeter >/dev/null && break; sleep 2; done; sleep 20; '
                     'pgrep -u sddm -f sddm-greeter >/dev/null && echo GREETER', 200)
        ok('installed_greeter', 'GREETER' in out)
        g = shot(q2, '11-installed-login')
        navy, cyan = dt.brand_stats(g)
        res['brand'] = {'login_navy': round(navy, 3), 'login_cyan': round(cyan, 4)}
        ok('installed_login_screen_drawn', navy > 0.6 and cyan > 0.001)
        type_text(q2, TEST_PASSWORD); q2.key('ret')
        out = probe2('session', f'for i in $(seq 90); do pgrep -u {TEST_USER} -x lxqt-panel >/dev/null && break; sleep 2; done; sleep 20; '
                     f'pgrep -u {TEST_USER} -x lxqt-panel >/dev/null && echo DESKTOP; pgrep -u {TEST_USER} -x swayidle >/dev/null && echo IDLE-LOCK', 300)
        ok('installed_desktop_session', 'DESKTOP' in out)
        if 'DESKTOP' not in out:
            probe2('session_diag', f'pgrep -a -u {TEST_USER} | head -20; tail -20 /home/{TEST_USER}/.local/share/sddm/wayland-session.log 2>&1; '
                   f'echo {TEST_PASSWORD} | sudo -S -p "" journalctl -b -u sddm --no-pager -o cat | tail -15')
        ok('installed_idle_lock_running', 'IDLE-LOCK' in out)
        d = shot(q2, '12-installed-desktop')
        res['brand']['desktop_navy'] = round(dt.brand_stats(d)[0], 3)
        ok('installed_desktop_drawn', res['brand']['desktop_navy'] > 0.6 and d != g)
        c2.send(f'echo {TEST_PASSWORD} | sudo -S -p "" systemctl poweroff\r')
        try:
            p2.wait(timeout=180); ok('installed_clean_poweroff', p2.returncode == 0)
        except subprocess.TimeoutExpired:
            p2.kill(); ok('installed_clean_poweroff', False)
        logf2.close()
    except (RuntimeError, OSError) as e:
        res['error'] = str(e)
    finally:
        for proc in [v for k, v in locals().items() if k in ('p', 'p2')]:
            if proc.poll() is None:
                proc.kill()
        if keep:
            os.makedirs(keep, exist_ok=True); shutil.copy(disk, keep)
        shutil.rmtree(tmp, ignore_errors=True)
    res['seconds'] = round(time.time() - t0, 1)
    passed = bool(res['checks']) and all(res['checks'].values()) and 'error' not in res
    res['result'] = 'PASS' if passed else 'FAIL'
    with open(os.path.join(RESULTS, f'install-{tag}.json'), 'w') as f:
        json.dump(res, f, indent=2)
    for k, v in res['checks'].items():
        print(f'  {"PASS" if v else "FAIL"} {k}')
    if res.get('error'):
        print('  error:', res['error'])
    print('RESULT:', res['result'])
    sys.exit(0 if passed else 1)


if __name__ == '__main__':
    main()
