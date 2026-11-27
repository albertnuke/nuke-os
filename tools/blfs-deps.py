#!/usr/bin/env python3
"""Compute the BLFS required-dependency closure for a set of target packages.

Usage: blfs-deps.py BLFS-BOOK-nochunks.html TARGET_ID... [--recommended]

Reads each package section's "Required" (and optionally "Recommended")
dependency links from the BLFS book, resolves them recursively, and prints the
packages in a valid build order (dependencies first). Packages already provided
by the LFS base (by id) are skipped. Writes a TSV to stdout: order, id, title.
"""
import html.parser, re, sys

LFS_PROVIDED = {  # BLFS ids that the Nuke OS 0.1 base already contains
    'linux-pam', 'sudo', 'libmnl', 'cpio', 'libburn', 'libisofs', 'libisoburn', 'nano', 'which',
    'dosfstools', 'systemd', 'shadow', 'python3', 'perl', 'openssl', 'sqlite', 'pcre2', 'gdbm',
    'libffi', 'libxcrypt', 'meson', 'ninja', 'pkgconf', 'xz', 'zstd', 'lz4', 'zlib', 'bzip2',
    'libcap', 'acl', 'attr', 'expat', 'libelf', 'elfutils', 'kmod', 'util-linux', 'e2fsprogs',
    'dbus', 'markupsafe', 'jinja2', 'gperf', 'grub-efi', 'mpdecimal', 'setuptools', 'wheel', 'packaging',
}


class P(html.parser.HTMLParser):
    def __init__(self, kinds):
        super().__init__(convert_charrefs=True)
        self.kinds, self.cur, self.title, self.deps = kinds, None, {}, {}
        self.in_h2 = self.in_dep = False
        self.depth = 0

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if tag == 'h2':
            self.in_h2 = True
        if tag == 'a' and self.in_h2 and a.get('id'):
            self.cur = a['id']; self.deps.setdefault(self.cur, []); self.title[self.cur] = ''
        if tag == 'p' and a.get('class') in self.kinds:
            self.in_dep = True
        if tag == 'a' and self.in_dep and self.cur and (a.get('href') or '').startswith('#'):
            self.deps[self.cur].append(a['href'][1:])

    def handle_endtag(self, tag):
        if tag == 'h2':
            self.in_h2 = False
        if tag == 'p':
            self.in_dep = False

    def handle_data(self, d):
        if self.in_h2 and self.cur and not self.title[self.cur]:
            t = d.strip()
            if t:
                self.title[self.cur] = t


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    kinds = {'required'} | ({'recommended'} if '--recommended' in sys.argv else set())
    p = P(kinds)
    p.feed(open(args[0], encoding='utf-8').read())
    order, seen, stack = [], set(), set()

    def visit(n):
        if n in seen or n in LFS_PROVIDED or n not in p.deps:
            return
        if n in stack:  # dependency cycle in the book (e.g. runtime deps); break it
            return
        stack.add(n)
        for d in p.deps[n]:
            visit(d)
        stack.discard(n); seen.add(n); order.append(n)

    missing = [t for t in args[1:] if t not in p.deps]
    for t in args[1:]:
        visit(t)
    for i, n in enumerate(order, 1):
        print(f'{i}\t{n}\t{p.title.get(n, "")}')
    if missing:
        print('# not found in book:', ' '.join(missing), file=sys.stderr)


if __name__ == '__main__':
    main()
