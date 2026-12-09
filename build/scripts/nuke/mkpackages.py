#!/usr/bin/env python3
"""Nuke OS packaging stage (milestone 0.4, system updates).

Runs inside the build chroot after the configure stage. Turns the build's
per-package file manifests (packages/manifests/files/*.files, recorded by
step() in lib/common.sh) into pacman packages, a repository in
build/output/repo/, and the image's own package database (/var/lib/pacman),
so that the installed system knows which package owns every file.

Ownership rules (ROADMAP.md, 0.4 step 2):
  * A file belongs to the last package step that wrote it (build order from
    the checkpoints): a rebuilt package (shadow-pam after shadow) wins.
  * Files listed in a manifest that no longer exist are dropped.
  * Never packaged: what the ISO leaves out, the account databases, caches
    that pacman hooks regenerate, service enablement links, pacman's database.
  * configuration/rootfs (the Nuke OS overlay) belongs to nuke-config, as do
    files the configure stage created that no package owns.
  * Unowned files under the kernel's UAPI header directories belong to
    linux-api-headers (installed in chapter 5, where nothing is recorded).
  * Any other file that no package owns stops the stage with a list.
  * Every file under /etc is a configuration file ("backup"): an update keeps
    the user's version and writes the new one as .pacnew.

Package versions come from the source list; pkgrel increases when a
package's content changes from the previous run (build/output/repo/state.json).

Signatures (0.3.1): every package and the repository database are signed
with an ephemeral GnuPG key generated for this run in the build's work dir
(/work/packages, never in the project tree or the image) and deleted at the
end, as kernel.sh does with its module-signing key. The image's database is
registered by pacman with SigLevel/LocalFileSigLevel = Required, against a
throwaway pacman keyring (pacman-key --gpgdir) that trusts only that key.
"""
import atexit, calendar, fnmatch, hashlib, json, os, re, shutil, stat, subprocess, sys, tempfile, time

PROJECT = '/nukeos'
MANIFESTS = PROJECT + '/packages/manifests/files'
CKPT = PROJECT + '/build/checkpoints'
SOURCES = PROJECT + '/packages/sources/sources.list'
LICENSES = PROJECT + '/packages/sources/licenses.tsv'
OVERLAY = PROJECT + '/configuration/rootfs'
REPO = PROJECT + '/build/output/repo'
WORK = '/work/packages'
DBPATH = '/var/lib/pacman'
ARCH = 'x86_64'
PACKAGER = 'Nuke OS build system'
REPO_NAME = 'nuke'
MANIFEST_STAGES = ('ch8', 'extras', 'kernel', 'blfs')

# Directories pruned from the scan: the build environment and runtime state
# (the same set mkiso.sh leaves out of the image, plus pacman's database).
PRUNE = ('/work', '/nukeos', '/tools', '/proc', '/sys', '/dev', '/run', '/tmp', '/var/tmp',
         '/var/log', '/var/cache', '/root', '/var/lib/pacman', '/lost+found')
EXCLUDE = [
    '/.nukeos*',
    # Accounts: an update must never replace them (new users come from hooks).
    '/etc/passwd', '/etc/passwd-', '/etc/group', '/etc/group-', '/etc/shadow', '/etc/shadow-',
    '/etc/gshadow', '/etc/gshadow-', '/etc/subuid', '/etc/subuid-', '/etc/subgid', '/etc/subgid-',
    # Per-machine state.
    '/etc/machine-id', '/var/lib/dbus/machine-id', '/etc/adjtime',
    '/etc/systemd/system/*.wants/*', '/etc/systemd/system/*.requires/*',
    '/etc/systemd/system/default.target', '/etc/systemd/system/display-manager.service',
    '/etc/systemd/user/*.wants/*',
    # Generated: rebuilt by pacman hooks (0.4 step 5) or by pacman itself.
    '/etc/ld.so.cache', '/usr/share/info/dir',
    '/usr/share/icons/*/icon-theme.cache', '/usr/share/glib-2.0/schemas/gschemas.compiled',
    '/usr/share/applications/mimeinfo.cache', '/usr/lib/gdk-pixbuf-2.0/*/loaders.cache',
    '/usr/lib/gio/modules/giomodule.cache', '/usr/lib/udev/hwdb.bin', '/etc/udev/hwdb.bin',
    '/boot/initrd*', '/boot/microcode*', '/boot/grub/grub.cfg',
    '/usr/lib/modules/*/modules.alias', '/usr/lib/modules/*/modules.alias.bin',
    '/usr/lib/modules/*/modules.dep', '/usr/lib/modules/*/modules.dep.bin',
    '/usr/lib/modules/*/modules.devname', '/usr/lib/modules/*/modules.softdep',
    '/usr/lib/modules/*/modules.symbols', '/usr/lib/modules/*/modules.symbols.bin',
    '/usr/lib/modules/*/modules.weakdep', '/usr/lib/modules/*/modules.builtin.alias.bin',
    '/usr/lib/modules/*/modules.builtin.bin',
]
# The MIME database is generated from /usr/share/mime/packages/*.xml.
MIME_DIR, MIME_SOURCES = '/usr/share/mime/', '/usr/share/mime/packages/'
UAPI_DIRS = tuple(f'/usr/include/{d}/' for d in (       # Linux 6.18 "make headers"
    'asm', 'asm-generic', 'cxl', 'drm', 'fwctl', 'linux', 'misc', 'mtd', 'rdma', 'regulator',
    'scsi', 'sound', 'video', 'xen'))
# Files a package installs only when they changed: chapter 5's identical build
# had already written them, so chapter 8 recorded nothing.
EXTRA_OWNERS = [('/usr/include/gnu/stubs-64.h', 'glibc'),
                # Links made once by the toolchain stages and never written again.
                ('/usr/bin/awk', 'gawk'), ('/usr/bin/cc', 'gcc'), ('/usr/bin/sh', 'bash'),
                # The file system skeleton (LFS chapters 4 and 7).
                ('/bin', 'filesystem'), ('/lib', 'filesystem'), ('/sbin', 'filesystem'), ('/lib64/*', 'filesystem'),
                ('/var/lock', 'filesystem'), ('/var/run', 'filesystem'), ('/etc/mtab', 'filesystem'),
                # Made from sources on the build VM (host/grub-font.sh) before packaging.
                ('/usr/share/grub/unicode.pf2', 'grub'), ('/usr/share/nukeos/grub-theme/*.pf2', 'nuke-branding')]


def extra_owner(path):
    for pattern, name in EXTRA_OWNERS:
        if fnmatch.fnmatchcase(path, pattern):
            return name
    return None
# Manifest names that are not the package's name.
RENAME = {'install-6.18.65': 'linux'}


def log(msg):
    print(f'[packages] {msg}', flush=True)


def excluded(path):
    if path.startswith(MIME_DIR) and not path.startswith(MIME_SOURCES):
        return True
    # Service enablement and aliases (systemctl enable): per-machine state.
    if path.startswith(('/etc/systemd/system/', '/etc/systemd/user/')) and os.path.islink(path):
        return True
    return any(fnmatch.fnmatchcase(path, pat) for pat in EXCLUDE)


def pkgname(manifest):
    return RENAME.get(manifest, manifest).lower()


def build_order():
    """Manifest name -> finish time of its (last) package step."""
    finished = {}
    for f in os.listdir(CKPT):
        if not f.endswith('.done'):
            continue
        stage, _, name = f[:-5].partition('.')
        if stage not in MANIFEST_STAGES:
            continue
        text = open(os.path.join(CKPT, f)).read()
        m = re.search(r'^finished=(\S+)$', text, re.M)
        if m:
            t = calendar.timegm(time.strptime(m.group(1), '%Y-%m-%dT%H:%M:%SZ'))
            finished[name] = max(finished.get(name, 0), t)
    return finished


# Source archive names: name-1.2.3.tar.xz, name-1.2.3.src.tar.xz, icu4c-78.3-sources.tgz,
# LVM2.2.03.42.tgz, tcl8.6.17-src.tar.gz.
_EXT = r'(?:[.-](?:src|source|sources|orig))?\.(?:tar\.(?:gz|xz|bz2|zst|lz)|tgz|tbz2|zip)'
ARCHIVE = [re.compile(r'([A-Za-z0-9_.+-]+?)[-_]v?(\d[\w.+~]*?)' + _EXT + r'\b'),
           re.compile(r'\b(LVM2)\.(\d+(?:\.\d+)+)' + _EXT + r'\b'),        # the one name ending in a digit
           re.compile(r'\b([A-Za-z]+)(\d+(?:\.\d+)+)' + _EXT + r'\b')]


def archive_version(text):
    for rx in ARCHIVE:
        m = rx.search(text)
        if m:
            return m.group(1).lower(), m.group(2)
    return None


def versions():
    """Upstream versions by name, from the source list's file names."""
    out = {}
    for line in open(SOURCES):
        if not line.strip() or line.startswith('#'):
            continue
        v = archive_version(line.split()[0].rsplit('/', 1)[-1])
        if v:
            out.setdefault(*v)
    return out


def step_versions():
    """Manifest name -> version of the first source archive its build step unpacks."""
    out = {}
    for sub in ('lfs', 'blfs', 'nuke'):
        d = os.path.join(PROJECT, 'build/scripts', sub)
        for f in sorted(os.listdir(d)):
            if not f.endswith('.sh'):
                continue
            text = open(os.path.join(d, f)).read()
            funcs = {m.group(1): m.group(2) for m in
                     re.finditer(r'^(b_[\w.+-]+)\(\)\s*\{[ \t]*(?:#[^\n]*)?\n(.*?)^\}', text, re.M | re.S)}
            for m in re.finditer(r'^(b_[\w.+-]+)\(\)\s*\{(.*)\}\s*(?:#.*)?$', text, re.M):
                funcs.setdefault(m.group(1), m.group(2))
            for m in re.finditer(r'^step\s+(?:\$\w+|\w+)\.(\S+)\s+("[^"]*"|\S+)', text, re.M):
                name, fn = m.group(1), m.group(2)
                v = archive_version(fn.strip('"') if fn.startswith('"') else funcs.get(fn, ''))
                if v:
                    out.setdefault(name, v[1])
    return out


def licenses():
    out = {}
    for line in open(LICENSES):
        if line.startswith('#') or '\t' not in line:
            continue
        name, lic = line.rstrip('\n').split('\t', 1)
        out[name.lower()] = lic
    return out


def lookup(table, name):
    """Finds name, or the package it is a variant of (shadow-pam -> shadow)."""
    n = name
    while n:
        if n in table:
            return table[n]
        if '-' not in n:
            break
        n = n.rsplit('-', 1)[0]
    return None


def scan_disk():
    found = set()
    for dirpath, dirnames, filenames in os.walk('/'):
        dirnames[:] = [d for d in dirnames if os.path.join(dirpath, d) not in PRUNE]
        for n in filenames:
            found.add(os.path.join(dirpath, n))
        for d in dirnames:                       # symlinks to directories are entries too
            p = os.path.join(dirpath, d)
            if os.path.islink(p):
                found.add(p)
    return found


def file_digest(path, st):
    h = hashlib.sha256()
    h.update(f'{path}\0{st.st_mode:o}\0{st.st_uid}\0{st.st_gid}\0'.encode())
    if stat.S_ISLNK(st.st_mode):
        h.update(os.readlink(path).encode())
    elif stat.S_ISREG(st.st_mode):
        with open(path, 'rb') as f:
            for chunk in iter(lambda: f.read(1 << 20), b''):
                h.update(chunk)
    return h.digest()


class Signer:
    """Ephemeral per-run signing key (GnuPG home under WORK) and a throwaway
    pacman keyring that trusts it. close() kills the agents and deletes both."""

    def __init__(self, work):
        self.closed = False
        self.home = tempfile.mkdtemp(dir=work, prefix='sign-')
        self.keyring = tempfile.mkdtemp(dir=work, prefix='keyring-')
        os.chmod(self.home, 0o700)
        self.env = dict(os.environ, GNUPGHOME=self.home)
        self.gpg(['--passphrase', '', '--pinentry-mode', 'loopback', '--quick-gen-key',
                  f'Nuke OS ephemeral package signing key ({time.strftime("%Y-%m-%d", time.gmtime())}) '
                  '<packages@nukeos.invalid>', 'ed25519', 'sign', '1d'])
        out = self.gpg(['--list-secret-keys', '--with-colons'], capture=True)
        fprs = [l.split(':')[9] for l in out.splitlines() if l.startswith('fpr:')]
        if len(fprs) != 1:
            sys.exit(f'ephemeral signing key: expected one key, found {len(fprs)}')
        self.fpr = fprs[0]
        pub = os.path.join(work, 'signing-key.pub.asc')
        open(pub, 'w').write(self.gpg(['--armor', '--export', self.fpr], capture=True))
        for args in (['--init'], ['--add', pub], ['--lsign-key', self.fpr]):
            subprocess.run(['pacman-key', '--gpgdir', self.keyring] + args, check=True,
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        os.remove(pub)
        log(f'ephemeral package signing key {self.fpr}')

    def gpg(self, args, capture=False):
        r = subprocess.run(['gpg', '--batch', '--quiet', '--no-tty'] + args, env=self.env,
                           stdin=subprocess.DEVNULL, capture_output=True, text=True)
        if r.returncode != 0:
            sys.exit(f'gpg {args[0]} failed: {r.stderr[-2000:]}')
        return r.stdout if capture else None

    def sign(self, path):
        if os.path.exists(path + '.sig'):
            os.remove(path + '.sig')
        self.gpg(['--detach-sign', '--no-armor', '--local-user', self.fpr, '--output', path + '.sig', path])

    def close(self):
        if self.closed:
            return
        self.closed = True
        for home in (self.home, self.keyring):
            subprocess.run(['gpgconf', '--homedir', home, '--kill', 'all'],
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            shutil.rmtree(home, ignore_errors=True)


def main():
    t0 = time.time()
    order = build_order()
    vers, lics, stepvers = versions(), licenses(), step_versions()
    nuke_version = re.search(r'^NUKE_VERSION_ID=(\S+)', open(PROJECT + '/VERSION').read(), re.M).group(1)
    # Files the configure stage created (it re-applies on every build): ctime
    # after the start of its last run.
    cfg = open(os.path.join(CKPT, 'finalize.config.done')).read()
    configure_start = (calendar.timegm(time.strptime(re.search(r'^finished=(\S+)$', cfg, re.M).group(1), '%Y-%m-%dT%H:%M:%SZ'))
                       - int(re.search(r'^seconds=(\d+)$', cfg, re.M).group(1)) - 2)

    # 1. Ownership: last writer wins.
    owner = {}
    manifests = sorted((f[:-6] for f in os.listdir(MANIFESTS) if f.endswith('.files')),
                       key=lambda m: (order.get(m, 0), m))
    manifest_of = {}
    for m in manifests:
        name = pkgname(m)
        manifest_of[name] = m
        for line in open(os.path.join(MANIFESTS, m + '.files')):
            p = line.rstrip('\n')
            if p:
                owner[p] = name
    overlay = set()
    for dirpath, _, filenames in os.walk(OVERLAY):
        for n in filenames:
            overlay.add(os.path.join(dirpath, n)[len(OVERLAY):])
    for p in overlay:
        owner[p] = 'nuke-config'

    # 2. The image as it is: drop what no longer exists or is never packaged;
    #    classify what no package owns.
    on_disk = {p for p in scan_disk() if not excluded(p)}
    owner = {p: o for p, o in owner.items() if p in on_disk}
    unowned = []
    for p in sorted(on_disk - owner.keys()):
        if extra_owner(p):
            owner[p] = extra_owner(p)
        elif p.startswith(UAPI_DIRS):
            owner[p] = 'linux-api-headers'
        elif os.lstat(p).st_ctime >= configure_start:
            owner[p] = 'nuke-config'             # created by the configure stage
        else:
            unowned.append(p)
    if unowned:
        log(f'{len(unowned)} files belong to no package:')
        for p in unowned[:60]:
            print('   ', p)
        if os.environ.get('NUKE_PACKAGES_UNOWNED_LIST'):
            open(os.environ['NUKE_PACKAGES_UNOWNED_LIST'], 'w').write(''.join(p + '\n' for p in unowned))
        if os.environ.get('NUKE_PACKAGES_ALLOW_UNOWNED') != '1':
            sys.exit(1)
        log('continuing (NUKE_PACKAGES_ALLOW_UNOWNED=1); they are left out of every package')

    packages = {}
    for p, o in owner.items():
        packages.setdefault(o, []).append(p)
    log(f'{len(owner)} files in {len(packages)} packages ({len(unowned)} unowned)')

    # 3. Versions: upstream version, release bumped when the content changes.
    os.makedirs(REPO, exist_ok=True)
    state_file = os.path.join(REPO, 'state.json')
    previous = json.load(open(state_file)) if os.path.exists(state_file) else {}
    state = {}
    shutil.rmtree(WORK, ignore_errors=True)
    os.makedirs(WORK)
    built = []
    # Signing key for this run; atexit also removes it if the stage fails.
    signer = Signer(WORK)
    atexit.register(signer.close)
    for name in sorted(packages):
        files = sorted(packages[name])
        dirs = set()
        for p in files:
            d = os.path.dirname(p)
            while d not in ('/', ''):
                dirs.add(d)
                d = os.path.dirname(d)
        entries = sorted(dirs | set(files))
        digest, size, backup = hashlib.sha256(), 0, []
        for p in entries:
            st = os.lstat(p)
            digest.update(file_digest(p, st))
            if stat.S_ISREG(st.st_mode):
                size += st.st_size
                if p.startswith('/etc/'):
                    backup.append(p[1:])
        content = digest.hexdigest()
        if name.startswith('nuke-') or name == 'filesystem':
            pkgver = nuke_version
        elif name == 'linux-api-headers':
            pkgver = vers.get('linux', nuke_version)
        else:
            pkgver = stepvers.get(manifest_of.get(name, name)) or lookup(vers, name) or nuke_version
        pkgver = re.sub(r'[^A-Za-z0-9._+~]', '_', pkgver)
        prev = previous.get(name)
        if prev and prev['pkgver'] == pkgver:
            pkgrel = prev['pkgrel'] + (prev['content'] != content)
        else:
            pkgrel = 1
        state[name] = {'pkgver': pkgver, 'pkgrel': pkgrel, 'content': content, 'files': len(files)}
        full = f'{pkgver}-{pkgrel}'
        license_ = lookup(lics, name) or ('MIT' if name.startswith('nuke-') else 'LicenseRef-unknown')
        tmp = tempfile.mkdtemp(dir=WORK)
        info = [f'pkgname = {name}', f'pkgbase = {name}', f'xdata = pkgtype=pkg', f'pkgver = {full}',
                f'pkgdesc = Nuke OS package {name}', 'url = https://github.com/albertnuke/nuke-os',
                f'builddate = {int(time.time())}', f'packager = {PACKAGER}', f'size = {size}',
                f'arch = {ARCH}', f'license = {license_}', 'group = nuke-base']
        info += [f'backup = {b}' for b in backup]
        open(os.path.join(tmp, '.PKGINFO'), 'w').write('\n'.join(info) + '\n')
        listing = os.path.join(tmp, 'list')
        open(listing, 'w').write(''.join(p + '\n' for p in entries))
        env = dict(os.environ, LANG='C', LC_ALL='C')
        listing2 = os.path.join(tmp, 'list-mtree')
        open(listing2, 'w').write('.PKGINFO\n' + open(listing).read())
        listing3 = os.path.join(tmp, 'list-pkg')
        open(listing3, 'w').write('.MTREE\n.PKGINFO\n' + open(listing).read())
        # bsdtar runs in tmp (for .PKGINFO/.MTREE) and stores the absolute
        # paths of the list without their leading "/".
        r = subprocess.run(['bsdtar', '-cnf', '-', '--format=mtree',
                            '--options=!all,use-set,type,uid,gid,mode,time,size,md5,sha256,link',
                            '-T', listing2], capture_output=True, env=env, cwd=tmp)
        if r.returncode != 0:
            sys.exit(f'bsdtar (mtree) failed for {name}: {r.stderr.decode(errors="replace")[:2000]}')
        mtree = r.stdout
        with open(os.path.join(tmp, '.MTREE'), 'wb') as f:
            subprocess.run(['gzip', '-c', '-f', '-n'], input=mtree, stdout=f, check=True)
        out = os.path.join(REPO, f'{name}-{full}-{ARCH}.pkg.tar.zst')
        with open(out + '.part', 'wb') as f:
            tar = subprocess.Popen(['bsdtar', '-cnf', '-', '-T', listing3], stdout=subprocess.PIPE,
                                   stderr=subprocess.DEVNULL, env=env, cwd=tmp)
            subprocess.run(['zstd', '-q', '-c', '-T0', '-15'], stdin=tar.stdout, stdout=f, check=True)
            if tar.wait() != 0:
                sys.exit(f'bsdtar failed for {name}')
        os.replace(out + '.part', out)
        shutil.rmtree(tmp)
        signer.sign(out)
        built.append(out)

    # 4. Repository: only the current packages.
    keep = set(os.path.basename(b) for b in built)
    for f in os.listdir(REPO):
        if (f.endswith('.pkg.tar.zst') and f not in keep) or (f.endswith('.pkg.tar.zst.sig') and f[:-4] not in keep):
            os.remove(os.path.join(REPO, f))
    for f in os.listdir(REPO):
        if f.startswith(REPO_NAME + '.db') or f.startswith(REPO_NAME + '.files'):
            os.remove(os.path.join(REPO, f))
    # --sign: the database (nuke.db.tar.zst.sig) is signed with the same key;
    # repo-add reads the package signatures into the database.
    subprocess.run(['repo-add', '-q', '--sign', '--key', signer.fpr,
                    os.path.join(REPO, f'{REPO_NAME}.db.tar.zst')] + sorted(built), check=True, env=signer.env)
    json.dump(state, open(state_file, 'w'), indent=1, sort_keys=True)

    # 5. The image's database: every package registered as installed, files
    #    left as they are (--dbonly).
    shutil.rmtree(os.path.join(DBPATH, 'local'), ignore_errors=True)
    os.makedirs(os.path.join(DBPATH, 'local'))
    conf = os.path.join(WORK, 'pacman.conf')
    # Every package must carry a valid signature by this run's key, checked by
    # pacman (gpgme) against the throwaway keyring.
    open(conf, 'w').write(f'[options]\nArchitecture = {ARCH}\nSigLevel = Required\n'
                          f'LocalFileSigLevel = Required\nGPGDir = {signer.keyring}\n')
    subprocess.run(['pacman', '-U', '--dbonly', '--noconfirm', '--noscriptlet', '--config', conf,
                    '--dbpath', DBPATH, '--gpgdir', signer.keyring] + sorted(built),
                   check=True, stdout=subprocess.DEVNULL)
    os.remove(conf)
    signer.close()           # destroys the private key (as kernel.sh does)
    # --dbonly records no checksums for configuration files ("(null)"): without
    # them an update takes every file in /etc for a user edit and never
    # installs a new default. Record the installed (packaged) files' MD5.
    local = os.path.join(DBPATH, 'local')
    for entry in os.listdir(local):
        files = os.path.join(local, entry, 'files')
        if not os.path.isfile(files):
            continue
        lines, in_backup, changed = open(files).read().split('\n'), False, False
        for i, line in enumerate(lines):
            if line.startswith('%'):
                in_backup = line == '%BACKUP%'
            elif in_backup and '\t' in line:
                path = line.split('\t', 1)[0]
                lines[i] = path + '\t' + hashlib.md5(open('/' + path, 'rb').read()).hexdigest()
                changed = True
        if changed:
            open(files, 'w').write('\n'.join(lines))
    total = sum(os.path.getsize(b) for b in built)
    bumped = sorted(n for n in state if previous.get(n) and (previous[n]['pkgver'], previous[n]['pkgrel'])
                    != (state[n]['pkgver'], state[n]['pkgrel']))
    log(f'{len(built)} packages, {total / 1e9:.2f} GB, repository {REPO}; '
        f'{len(bumped)} changed since the previous run; {time.time() - t0:.0f} s')
    with open(os.path.join(REPO, 'PACKAGES.txt'), 'w') as f:
        for name in sorted(state):
            s = state[name]
            f.write(f"{name} {s['pkgver']}-{s['pkgrel']} {s['files']} files\n")


if __name__ == '__main__':
    main()
