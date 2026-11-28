#!/usr/bin/env python3
"""make status — report the state of every build step from real checkpoints.

Steps are discovered from the `step NAME ...` lines of the stage scripts, in
build order. A step counts as compiled only if build/checkpoints/NAME.done
exists. (The build id inside it is validated again by the scripts at run time.)
Writes build/checkpoints/state.json for tooling and prints a summary table.
"""
import glob, json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
S = os.path.join(ROOT, 'build', 'scripts')
STAGES = [('toolchain', 'lfs/ch5-cross-toolchain.sh'), ('toolchain', 'lfs/ch6-temp-tools.sh'),
          ('base', 'lfs/ch7-chroot-tools.sh'), ('base', 'lfs/ch8-base-system.sh'),
          ('base', 'nuke/base-extras.sh'), ('xcc', 'host/xcc.sh')] + \
         [('desktop', os.path.relpath(p, S))
          for p in sorted(glob.glob(os.path.join(S, 'blfs', '[0-9][0-9]-*.sh')))] + \
         [('configure', 'nuke/finalize.sh'), ('kernel', 'nuke/kernel.sh'), ('iso', 'nuke/mkiso.sh')]


def steps(path):
    text = open(os.path.join(S, path)).read()
    var = dict(re.findall(r'^([A-Z_]+)=(\S+)\s*$', text, re.M))
    seen = set()
    for m in re.finditer(r'^\s*step\s+(\S+)', text, re.M):
        name = re.sub(r'\$\{?([A-Z_]+)\}?', lambda v: var.get(v.group(1), v.group(0)), m.group(1))
        if name not in seen:
            seen.add(name)
            yield name


def collect():
    """Read every step's checkpoint; return (rows, state) and refresh state.json."""
    ck = os.path.join(ROOT, 'build', 'checkpoints')
    rows, state = [], {}
    for make_target, script in STAGES:
        for name in steps(script):
            f = os.path.join(ck, name + '.done')
            info = {}
            if os.path.exists(f):
                info = dict(l.strip().split('=', 1) for l in open(f) if '=' in l)
            state[name] = {'target': make_target, 'status': info.get('status', 'pending'),
                           'finished': info.get('finished'), 'seconds': int(info.get('seconds', 0) or 0),
                           'build_id': info.get('build_id')}
            rows.append((make_target, name, state[name]))
    os.makedirs(ck, exist_ok=True)
    json.dump(state, open(os.path.join(ck, 'state.json'), 'w'), indent=1)
    return rows, state


def main():
    rows, state = collect()
    by = {}
    for t, n, s in rows:
        d = by.setdefault(t, [0, 0, 0])
        d[0] += 1; d[1] += s['status'] != 'pending'; d[2] += s['seconds']
    print(f"{'stage':<11} {'steps':>9}  {'build time':>10}")
    for t, (n, done, sec) in by.items():
        print(f"{t:<11} {done:>4}/{n:<4}  {sec // 60:>7}m{sec % 60:02d}s")
    pending = [n for _, n, s in rows if s['status'] == 'pending']
    print('next step:', pending[0] if pending else 'none — all steps compiled')
    iso = os.path.join(ROOT, 'build', 'output', 'NukeOS-x86_64.iso')
    print('ISO:', f"{iso} ({os.path.getsize(iso) / 2**20:.0f} MiB)" if os.path.exists(iso) else 'not built')
    if '--verbose' in sys.argv:
        for t, n, s in rows:
            print(f"  {n:<28} {s['status']:<9} {s['seconds']:>6}s")


if __name__ == '__main__':
    main()
