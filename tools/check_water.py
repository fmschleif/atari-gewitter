#!/usr/bin/env python3
"""check_water.py prog.xex outdir - has the lake's background a brightness anywhere?

COLBK gives the water only its hue.  If an interrupt above it takes too long, the sky's colour is
still there and GTIA ORs its brightness into the first lines.  Needs build/xray (make water)."""
import os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
import numpy as np
xex, out = sys.argv[1:3]; N = 5

def look(tv, k):
    d = os.path.join(out, tv + str(k)); os.makedirs(d, exist_ok=True)
    frames = list(range(200 + k * 2, 17000, 35))[:480]
    subprocess.run(['build/xray', xex, d, ','.join(map(str, frames)), tv], stdout=subprocess.DEVNULL, check=True)
    bad = []
    for f in frames:
        back = np.fromfile('%s/x%05d.bin' % (d, f), np.uint8)[:240 * 608].reshape(240, 608)[24:216, 0x1a]
        if (back[106:192] & 15).any(): bad.append(f)
    return len(frames), bad

ok = True
for tv in ('pal', 'ntsc'):
    with ThreadPoolExecutor(N) as p: r = list(p.map(lambda k: look(tv, k), range(N)))
    bad = sorted(sum((b for _, b in r), [])); ok &= not bad
    print('  %s  %-4s %d frames, %d with the sky in the water %s' % ('FAIL' if bad else 'ok  ', tv, sum(n for n, _ in r), len(bad), bad[:12] or ''))
sys.exit(not ok)
