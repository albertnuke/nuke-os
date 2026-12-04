#!/bin/bash
# Every lock-screen state colour drawn on the ring (typing, verifying, wrong,
# cleared, caps lock) and its text must keep at least 3:1 (WCAG) against the
# wallpaper behind the ring: its darkest #0D28A5 and lightest #465CAE pixels
# (lock-background.svg at 1280x800, sampled on the ring's circle, NUKE-016).
# Idle ring/inside/line colours are deliberately faint or transparent and are
# not checked.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
python3 -I - "$here/../../branding/lock/swaylock.config" <<'PY'
import sys
conf = dict(l.split("=", 1) for l in open(sys.argv[1]).read().split("\n") if "=" in l and not l.startswith("#"))
keys = ["key-hl-color", "bs-hl-color", "caps-lock-key-hl-color", "caps-lock-bs-hl-color",
        "ring-clear-color", "ring-caps-lock-color", "ring-ver-color", "ring-wrong-color",
        "text-color", "text-clear-color", "text-caps-lock-color", "text-ver-color", "text-wrong-color"]
def lum(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    c = [x / 12.92 if x <= 0.03928 else ((x + 0.055) / 1.055) ** 2.4 for x in c]
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]
def cr(a, b):
    la, lb = sorted((lum(a), lum(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)
bad = []
for k in keys:
    v = conf.get(k)
    if v is None:
        bad.append("%s missing" % k); continue
    if len(v) == 8 and int(v[6:], 16) < 0xFF:
        bad.append("%s=%s is translucent" % (k, v)); continue
    worst = min(cr(v[:6], bg) for bg in ("0D28A5", "465CAE"))
    if worst < 3.0:
        bad.append("%s=%s %.2f:1" % (k, v, worst))
if bad:
    sys.exit("lock-contrast: below 3:1 on the lock wallpaper: " + "; ".join(bad))
print("lock-contrast: %d state colours >= 3:1" % len(keys))
PY
