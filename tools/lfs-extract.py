#!/usr/bin/env python3
"""Extract the command blocks of an LFS NOCHUNKS book into one file per section.

Usage: lfs-extract.py BOOK.html OUTDIR
Each sect1 (id="ch-...") becomes OUTDIR/NNN-<id>.sh containing the text of its
<pre class="userinput"> blocks in book order. Used as a reference when writing
build/scripts/lfs/*.sh; these files are never executed directly.
"""
import html.parser, os, sys

class P(html.parser.HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.sect = None; self.order = []; self.cmds = {}
        self.in_pre = 0; self.buf = []; self.depth = 0
    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if tag == 'a' and a.get('id', '').startswith('ch-') and self.in_pre == 0:
            sid = a['id']
            if sid not in self.cmds:
                self.sect = sid; self.order.append(sid); self.cmds[sid] = []
        if tag == 'pre':
            if self.in_pre: self.in_pre += 1
            elif 'userinput' in (a.get('class') or '').split():
                self.in_pre = 1; self.buf = []
        if tag == 'br' and self.in_pre: self.buf.append('\n')
    def handle_endtag(self, tag):
        if tag == 'pre' and self.in_pre:
            self.in_pre -= 1
            if self.in_pre == 0 and self.sect:
                self.cmds[self.sect].append(''.join(self.buf))
    def handle_data(self, data):
        if self.in_pre: self.buf.append(data)

p = P(); p.feed(open(sys.argv[1], encoding='utf-8').read())
os.makedirs(sys.argv[2], exist_ok=True)
for i, sid in enumerate(p.order):
    if not p.cmds[sid]: continue
    with open(os.path.join(sys.argv[2], f'{i:03d}-{sid}.sh'), 'w') as f:
        f.write('\n\n'.join(p.cmds[sid]) + '\n')
print(len([s for s in p.order if p.cmds[s]]), 'sections with commands')
