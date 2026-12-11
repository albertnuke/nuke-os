#!/usr/bin/env python3
"""Generate release metadata in build/output/ from real build data.

  SBOM.json              CycloneDX 1.5: every source package with version, URL,
                         SHA-256 and declared license
  PACKAGE_MANIFEST.json  installed-file manifest per package (from the chroot
                         ctime scans in packages/manifests/files/)
  SHA256SUMS             checksums of the ISO and the metadata files
  BUILD_REPORT.md        what was built, how long it took, toolchain versions
"""
import hashlib, importlib.util, json, os, re, subprocess, sys, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def nuke_version():
    """(id, stage) from the project VERSION file, e.g. ('0.2', 'Alpha (development)')."""
    v = dict(re.findall(r'^(NUKE_VERSION_\w+)="?([^"\n]*)"?', open(os.path.join(ROOT, 'VERSION')).read(), re.M))
    return v['NUKE_VERSION_ID'], v['NUKE_VERSION_STAGE']
OUT = os.path.join(ROOT, 'build', 'output')
ISO = os.path.join(OUT, 'NukeOS-x86_64.iso')


def parse_name(fname):
    base = re.sub(r'\.(tar\.(gz|xz|bz2|zst)|tgz|zip|patch|patch\.gz)$', '', fname)
    m = re.match(r'^(.*?)[-_]?((?:\d[\w.]*?)(?:-src)?(?:\.pl\d+)?)$', base)
    if fname.endswith(('.patch', '.patch.gz')):
        return base, 'patch'
    if fname == 'certdata.txt':             # pinned to the NSS release BLFS 13.1 uses
        return 'nss-certdata', '3.126'
    if base.startswith('icu4c-'):
        return 'icu4c', base[6:].replace('-sources', '')
    if base.startswith('tcl'):
        return 'tcl', base[3:].replace('-src', '')
    if base.startswith('expect'):
        return 'expect', base[6:]
    if base.startswith('tzdata'):
        return 'tzdata', base[6:]
    m2 = re.match(r'^(.*?)-(\d+(?:-\d+)+)$', base)       # name-3-6-2 (dashed versions)
    if m2:
        return m2.group(1), m2.group(2).replace('-', '.')
    if m and m.group(1):
        return re.sub(r'-v$', '', m.group(1)), m.group(2)    # name-vX.Y tarballs
    return base, 'unknown'


def sha256(p):
    h = hashlib.sha256()
    with open(p, 'rb') as f:
        for b in iter(lambda: f.read(1 << 20), b''):
            h.update(b)
    return h.hexdigest()


def build_host():
    """The report's host and target lines, for the Makefile's NUKE_HOST (native or lima).

    Stops when NUKE_HOST is unset or another value: the report must not name a
    host the build did not run on."""
    host = os.environ.get('NUKE_HOST')
    if host == 'native':
        return ['- Host: native x86_64 Linux (Debian 13 build root, NUKE_HOST=native); no VM, no Rosetta',
                '- Target: x86_64; all chapters built natively on x86_64 (chapter 7+ in the chroot)']
    if host == 'lima':
        return ['- Host: Apple Silicon Mac (arm64), macOS; build VM: Lima (Virtualization.framework), Debian 13 aarch64',
                '- Target: x86_64; chapter 5-6 cross-compiled natively on aarch64, chapter 7+ in an x86_64 chroot run by Rosetta 2 for Linux']
    raise SystemExit(f'release-files: NUKE_HOST must be "native" or "lima", not {host!r} '
                     '(run it through make, which sets NUKE_HOST)')


def git_commit():
    """Full hash of the checkout's HEAD, or 'unknown' if git fails."""
    try:
        return subprocess.run(['git', '-C', ROOT, 'rev-parse', 'HEAD'], check=True,
                              capture_output=True, text=True).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        return 'unknown'


def main():
    host = build_host()   # first: an unknown host stops before any file is written
    os.makedirs(OUT, exist_ok=True)
    pins = {}
    pin = os.path.join(ROOT, 'packages', 'manifests', 'sources.sha256')
    if os.path.exists(pin):
        for l in open(pin):
            h, f = l.split()
            pins[f] = h
    lic = {}
    for l in open(os.path.join(ROOT, 'packages', 'sources', 'licenses.tsv')):
        if not l.startswith('#') and '\t' in l:
            k, v = l.rstrip('\n').split('\t')
            lic[k] = v
    comps = []
    for l in open(os.path.join(ROOT, 'packages', 'sources', 'sources.list')):
        if not l.startswith('http'):
            continue
        url, spec, group = l.split()[:3]
        fname = os.path.basename(url)
        name, ver = parse_name(fname)
        c = {'type': 'library' if name.startswith('lib') else 'application', 'name': name, 'version': ver,
             'externalReferences': [{'type': 'distribution', 'url': url}],
             'properties': [{'name': 'nukeos:group', 'value': group},
                            {'name': 'nukeos:upstream-checksum', 'value': spec}]}
        if fname in pins:
            c['hashes'] = [{'alg': 'SHA-256', 'content': pins[fname]}]
        key = next((k for k in (name, name.split('-')[0]) if k in lic), None)
        if key:
            c['licenses'] = [{'expression': lic[key]}]
        if ver == 'patch':
            c['type'] = 'file'
        comps.append(c)
    sbom = {'bomFormat': 'CycloneDX', 'specVersion': '1.5', 'version': 1,
            'metadata': {'timestamp': time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime()),
                         'component': {'type': 'operating-system', 'name': 'Nuke OS', 'version': ' '.join(nuke_version())},
                         'properties': [{'name': 'nukeos:license-note',
                                         'value': 'Licenses are as declared by upstream; not legally audited.'}]},
            'components': comps}
    json.dump(sbom, open(os.path.join(OUT, 'SBOM.json'), 'w'), indent=1)

    man = {}
    fdir = os.path.join(ROOT, 'packages', 'manifests', 'files')
    if os.path.isdir(fdir):
        for f in sorted(os.listdir(fdir)):
            files = [x.strip() for x in open(os.path.join(fdir, f)) if x.strip()]
            man[f[:-6]] = {'file_count': len(files), 'files': files}
    json.dump({'format': 'nukeos-package-manifest/1', 'note': 'Files whose inode changed while each '
               'package was built and installed in the chroot (ctime scan).', 'packages': man},
              open(os.path.join(OUT, 'PACKAGE_MANIFEST.json'), 'w'))

    # Read the checkpoints directly (state.json is only a cache written by `make status`).
    sys.dont_write_bytecode = True
    spec = importlib.util.spec_from_file_location('build_status', os.path.join(ROOT, 'tools', 'build-status.py'))
    bs = importlib.util.module_from_spec(spec); spec.loader.exec_module(bs)
    _, st = bs.collect()
    done = {k: v for k, v in st.items() if v['status'] != 'pending'}
    total = sum(v['seconds'] for v in done.values())
    rep = [f'# Nuke OS {" ".join(nuke_version())} — build report', '',
           f'Generated {time.strftime("%Y-%m-%d %H:%M UTC", time.gmtime())} from build/checkpoints and build/logs.', '',
           '## Environment', '',
           *host,
           f'- Source: git commit {git_commit()}',
           '- Foundation: Linux From Scratch 13.1 (systemd) + BLFS 13.1; kernel Linux 6.18.67 LTS', '',
           '## Steps', '', f'- compiled steps: {len(done)} of {len(st)}',
           f'- total recorded build time: {total // 3600}h {total % 3600 // 60}m', '',
           '| step | seconds |', '|---|---:|']
    rep += [f'| {k} | {v["seconds"]} |' for k, v in done.items()]
    if os.path.exists(ISO):
        rep += ['', '## Artifact', '', f'- `NukeOS-x86_64.iso` — {os.path.getsize(ISO) / 2**20:.0f} MiB, '
                f'SHA-256 `{sha256(ISO)}`']
    open(os.path.join(OUT, 'BUILD_REPORT.md'), 'w').write('\n'.join(rep) + '\n')

    sums = []
    for f in ('NukeOS-x86_64.iso', 'SBOM.json', 'PACKAGE_MANIFEST.json', 'BUILD_REPORT.md'):
        p = os.path.join(OUT, f)
        if os.path.exists(p):
            sums.append(f'{sha256(p)}  {f}')
    open(os.path.join(OUT, 'SHA256SUMS'), 'w').write('\n'.join(sums) + '\n')
    print('release files written to build/output/:', ', '.join(
        f for f in ('SBOM.json', 'PACKAGE_MANIFEST.json', 'BUILD_REPORT.md', 'SHA256SUMS')))


if __name__ == '__main__':
    main()
