#!/usr/bin/env python3
"""Print packages/sources/sources.list entries for BLFS 13.1 package ids.

Usage: blfs-sources.py BLFS-BOOK-nochunks.html ID|list:NAME...

For each package section, takes the "Download (HTTP)" URL and its "Download MD5
sum" from the book, plus any patches listed under "Additional Downloads" (the book
gives no checksum for patches, so they are pinned trust-on-first-use). Output
lines use the group "blfs". Fails if a package id or its download is not found.

list:NAME reads a multi-package page (e.g. list:xorg7-lib, list:xcb-utilities)
from its extracted commands (cmds/NAME.sh next to the book): the md5 list the
book writes with `cat > X.md5` and the base URL given to `wget -B`.
"""
import html, os, re, sys


def md5_list(book_path, name):
    cmds = open(os.path.join(os.path.dirname(book_path), 'cmds', name + '.sh')).read()
    m = re.search(r'cat > \S+\.md5 << "EOF"\n(.*?)\nEOF', cmds, re.S)
    base = re.search(r'-B (https?://\S+)', cmds)
    if not m or not base:
        sys.exit(f'blfs-sources: no md5 list / base URL in cmds/{name}.sh')
    for line in m.group(1).splitlines():
        if line.startswith('#') or not line.strip():
            continue        # the book comments out optional members
        md5, fname = line.split()
        print(f'{base.group(1).rstrip("/")}/{fname}  md5:{md5}  blfs')


def section(book, pid):
    m = re.search(r'<a id="%s"\s+name=\s*"%s"></a>' % (re.escape(pid), re.escape(pid)), book)
    if not m:
        sys.exit(f'blfs-sources: no package id {pid!r} in the book')
    end = book.find('<h2 class="title">', m.end())    # the next package's page
    return book[m.end(): end if end > 0 else len(book)]


def main():
    book = open(sys.argv[1], encoding='utf-8').read()
    for pid in sys.argv[2:]:
        if pid.startswith('list:'):
            md5_list(sys.argv[1], pid[5:])
            continue
        s = section(book, pid)
        info = s[:s.find('Dependencies')] if 'Dependencies' in s else s
        url = re.search(r'Download \(HTTP\):\s*<a class="ulink" href=\s*"([^"]+)"', info)
        md5 = re.search(r'Download MD5 sum:\s*([0-9a-f]{32})', info, re.I)
        if not url or not md5:
            sys.exit(f'blfs-sources: no download URL/MD5 for {pid}')
        print(f'{html.unescape(url.group(1))}  md5:{md5.group(1)}  blfs')
        add = info.find('Additional Downloads')
        if add > 0:
            for p in re.findall(r'href=\s*"([^"]+\.patch(?:\.gz)?)"', info[add:]):
                print(f'{html.unescape(p)}  tofu  blfs')


if __name__ == '__main__':
    main()
