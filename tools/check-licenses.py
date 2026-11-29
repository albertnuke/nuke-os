#!/usr/bin/env python3
"""Check that every source in packages/sources/sources.list has a declared
license in packages/sources/licenses.tsv (the same lookup the SBOM uses).
Exit status 1 lists the sources without one. Runs without a build."""
import importlib.util, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
spec = importlib.util.spec_from_file_location('rf', os.path.join(ROOT, 'tools', 'release-files.py'))
rf = importlib.util.module_from_spec(spec); sys.dont_write_bytecode = True; spec.loader.exec_module(rf)

lic = {}
for line in open(os.path.join(ROOT, 'packages', 'sources', 'licenses.tsv')):
    if not line.startswith('#') and '\t' in line:
        k, v = line.rstrip('\n').split('\t')
        lic[k] = v
missing = []
n = 0
for line in open(os.path.join(ROOT, 'packages', 'sources', 'sources.list')):
    if not line.startswith('http'):
        continue
    n += 1
    name, _ = rf.parse_name(os.path.basename(line.split()[0]))
    if not any(k in lic for k in (name, name.split('-')[0])):
        missing.append(name)
print(f'{n} sources, {n - len(missing)} with a declared license')
for m in missing:
    print('  no license declared:', m)
sys.exit(1 if missing else 0)
