#!/usr/bin/env python3
"""Check BLFS "Required" dependencies of the packages in desktop-stage batches.

Usage: blfs-check-deps.py BLFS-BOOK-nochunks.html build/scripts/blfs/NN-x.sh...

For every `step blfs.NAME` in the given batch scripts, looks up the BLFS page
with id NAME (or an alias below), reads its "Required" dependency links and
reports any that is neither already built (a blfs.* checkpoint exists), nor
built by a step in this or an earlier batch, nor part of the LFS base. Run it
before building a new batch: a missing requirement otherwise shows up as a
failed build. Exit status 1 if anything is missing.
"""
import glob, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ALIAS = {'xml-parser': 'perl-xml-parser', 'perl-class-inspector': 'perl-class-inspector',
         'networkmanager': 'NetworkManager', 'libjpeg': 'libjpeg', 'qt6': 'qt6'}
LFS = {'linux-pam', 'systemd', 'perl', 'python3', 'openssl', 'sqlite', 'pcre2', 'expat', 'dbus',
       'zlib', 'readline', 'ncurses', 'gdbm', 'libcap', 'libxcrypt', 'elfutils', 'libelf', 'kmod',
       'meson', 'ninja', 'pkgconf', 'xz', 'zstd', 'bzip2', 'lz4', 'acl', 'attr', 'which', 'nano',
       'util-linux', 'shadow', 'sudo', 'cpio', 'libmnl', 'libnftnl', 'nftables', 'dosfstools',
       'squashfs', 'packaging', 'setuptools', 'wheel', 'markupsafe', 'jinja2', 'gperf', 'mpdecimal',
       'xorg-env'}   # (xorg-env: XORG_PREFIX/XORG_CONFIG, set by lib/blfs.sh)
# Requirements deliberately not satisfied, with the reason documented in the batch script.
WAIVED = {('lxqt-config', 'x7driver-libinput'), ('lxqt-config', 'xorg-libinput-driver'),
          ('menu-cache', 'gtk-doc'),
          # Adwaita is used only for its cursors; GTK/librsvg are needed to display its icons.
          ('adwaita-icon-theme', 'gtk3'), ('adwaita-icon-theme', 'gtk4'), ('adwaita-icon-theme', 'librsvg')}


def steps(path):
    return re.findall(r'^step blfs\.(\S+)', open(path).read(), re.M)


def required(book, pid):
    m = re.search(r'<a id="%s"\s+name=\s*"%s"></a>' % (re.escape(pid), re.escape(pid)), book)
    if not m:
        return None
    end = book.find('<h2 class="title">', m.end())        # the next package's page
    s = book[m.end(): end if end > 0 else m.end() + 60000]
    i = re.search(r'Dependencies\s*</h4>', s)
    if not i:
        return []
    seg = s[i.end(): s.find('Installation of', i.end())]
    req = []
    for p in re.finditer(r'<p class="required">(.*?)</p>', seg, re.S):
        req += re.findall(r'href=\s*"#([^"]+)"', p.group(1))
    return req


def main():
    book = open(sys.argv[1], encoding='utf-8').read()
    built = {os.path.basename(f)[5:-5] for f in glob.glob(os.path.join(ROOT, 'build', 'checkpoints', 'blfs.*.done'))}
    allb = sorted(glob.glob(os.path.join(ROOT, 'build', 'scripts', 'blfs', '[0-9][0-9]-*.sh')))
    bad = 0
    for batch in sys.argv[2:]:
        earlier = set()
        for b in allb:
            earlier |= set(steps(b))
            if os.path.samefile(b, batch):
                break
        have = {ALIAS.get(x, x).lower() for x in built | earlier} | {x.lower() for x in built | earlier | LFS}
        for pkg in steps(batch):
            req = required(book, ALIAS.get(pkg, pkg))
            if req is None:
                print(f'{os.path.basename(batch)}: {pkg}: not a BLFS package (check upstream requirements by hand)')
                continue
            miss = [r for r in req if r.lower() not in have and (pkg, r) not in WAIVED
                    and r not in ('xorg7-lib', 'xorg7-font', 'xorg7-app')]
            if miss:
                bad = 1
                print(f'{os.path.basename(batch)}: {pkg}: MISSING required {miss}')
    sys.exit(bad)


if __name__ == '__main__':
    main()
