#!/usr/bin/env python3
"""Write build/output/TEST_REPORT.md from the recorded test results.

Sources: tests/results/boot-*.json (QEMU boot tests) and
build/output/security-static.json (make security). Only recorded results are
reported; a test that was not run is listed as "not run", never as passed.
"""
import re, glob, json, os, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def nuke_version():
    """(id, stage) from the project VERSION file, e.g. ('0.2', 'Alpha (development)')."""
    v = dict(re.findall(r'^(NUKE_VERSION_\w+)="?([^"\n]*)"?', open(os.path.join(ROOT, 'VERSION')).read(), re.M))
    return v['NUKE_VERSION_ID'], v['NUKE_VERSION_STAGE']
OUT = os.path.join(ROOT, 'build', 'output')
MODES = ['bios-cd', 'uefi-cd', 'bios-usb', 'uefi-usb', 'uefi-cd-recovery']


def main():
    lines = [f'# Nuke OS {" ".join(nuke_version())} — test report', '',
             f'Generated {time.strftime("%Y-%m-%d %H:%M UTC", time.gmtime())} from tests/results/.', '',
             '## Test conditions', '',
             '- Virtual hardware only: QEMU on an Apple Silicon Mac, x86_64 guest under **TCG software',
             '  emulation** (no KVM). Timings are therefore far slower than real hardware and are not',
             '  performance measurements.',
             '- Machines: `pc` (i440fx, PIIX IDE CD) for BIOS, `q35` (AHCI, OVMF/edk2 firmware) for UEFI;',
             '  USB mode attaches the ISO as a USB mass-storage disk on an xHCI controller; 2 vCPUs, 2 GiB RAM,',
             '  e1000 NIC with QEMU user-mode networking.',
             '- No physical hardware has been tested.', '', '## Boot tests', '']
    results = {}
    for f in glob.glob(os.path.join(ROOT, 'tests', 'results', 'boot-*.json')):
        r = json.load(open(f))
        results[os.path.basename(f)[5:-5]] = r
    for mode in MODES:
        r = results.get(mode)
        if not r:
            lines.append(f'### {mode}: not run'); lines.append(''); continue
        lines.append(f"### {mode}: {'PASS' if r['passed'] else 'FAIL'}  ({r['seconds']} s, {r['started']})")
        lines.append('')
        lines.append('| check | result |'); lines.append('|---|---|')
        for k, v in r['checks'].items():
            lines.append(f"| {k} | {'pass' if v else '**FAIL**'} |")
        if r.get('error'):
            lines.append(f"\nError: {r['error']}")
        out = r.get('output', {})
        if out.get('failed_units') is not None:
            lines.append(f"\nFailed systemd units: `{out['failed_units'] or 'none'}`")
        if out.get('idle_mem_used_mib'):
            lines.append(f"Memory in use after boot (console only): {out['idle_mem_used_mib']} MiB")
        if r.get('t_shell'):
            lines.append(f"Time to live shell (TCG emulation): {r['t_shell']} s")
        lines.append('')
    lines += ['## Graphical session tests (`make test-desktop`)', '',
              'q35 machine, 4 vCPUs, 4 GiB RAM, USB tablet + keyboard; screenshots taken through QMP.', '']
    DESKTOP = ['bios-std', 'uefi-virtio', 'bios-std-safe', 'uefi-std-safe']
    desk = {os.path.basename(f)[8:-5]: json.load(open(f))
            for f in glob.glob(os.path.join(ROOT, 'tests', 'results', 'desktop-*.json'))}
    for tag in DESKTOP:
        r = desk.get(tag)
        if not r:
            lines += [f'### {tag}: not run', '']; continue
        lines += [f"### {tag}: {'PASS' if r['passed'] else 'FAIL'}  ({r['seconds']} s, {r['started']})", '',
                  '| check | result |', '|---|---|']
        lines += [f"| {k} | {'pass' if v else '**FAIL**'} |" for k, v in r['checks'].items()]
        if r.get('error'):
            lines.append(f"\nError: {r['error']}")
        out = r.get('output', {})
        lines.append(f"\nKernel DRM driver: `{(out.get('drm_driver') or '').strip() or 'none'}`; "
                     f"memory in use: {out.get('mem_used_mib')} MiB; failed units: `{(out.get('failed_units') or '').strip() or 'none'}`")
        for label, s in (r.get('screenshots') or {}).items():
            lines.append(f"Screenshot ({label}, {s['size']}): `{s['file']}`")
        lines.append('')
    sec = os.path.join(OUT, 'security-static.json')
    lines += ['## Static security checks (`make security`)', '']
    if os.path.exists(sec):
        s = json.load(open(sec))
        lines.append(f"{s['passed']} passed, {s['failed']} failed")
        lines.append(''); lines.append('| check | result |'); lines.append('|---|---|')
        lines += [f"| {c['check']} | {c['result'].lower()} |" for c in s['checks']]
    else:
        lines.append('not run')
    lines += ['', '## Build-time test suites', '',
              'Policy `NUKE_TESTS=critical`: binutils and GMP suites, plus the GCC/glibc toolchain sanity',
              'checks. Full suites are not run under emulation (KNOWN_ISSUES NUKE-002). Results are in',
              '`build/logs/ch8/binutils.log` and `build/logs/ch8/gmp.log`.', '']
    os.makedirs(OUT, exist_ok=True)
    open(os.path.join(OUT, 'TEST_REPORT.md'), 'w').write('\n'.join(lines) + '\n')
    print('wrote build/output/TEST_REPORT.md')


if __name__ == '__main__':
    main()
