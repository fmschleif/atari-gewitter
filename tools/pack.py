#!/usr/bin/env python3
"""pack.py nobasic.xex main.xex out.xex - put the loadable file together.

The part assembled for LOWBASE cannot be loaded there, because a DOS that is
still loading us sits in the same place.  Its segment gets another address, and
the first thing Start does is to move it down.
"""
import sys
LOWBASE, LOWLOAD = 0x0700, 0x7400           # as in src/memmap.inc
MOVED = {0x7348: 0x9E48, 0x5640: 0x9F80}    # STAGECODE, FOGCODE: loaded where the players will be

def main(first, main_, out):
    d = open(main_, 'rb').read(); res = open(first, 'rb').read(); i = 2; moved = 0
    while i < len(d):
        if d[i:i + 2] == b'\xff\xff': i += 2; continue
        s, e = d[i] | d[i + 1] << 8, d[i + 2] | d[i + 3] << 8
        body = d[i + 4:i + 5 + e - s]; i += 5 + e - s
        if LOWBASE <= s < 0x2000:
            s, e, moved = s + LOWLOAD - LOWBASE, e + LOWLOAD - LOWBASE, moved + 1
        if s in MOVED: s, e = MOVED[s], e + MOVED[s] - s
        res += bytes((s & 255, s >> 8, e & 255, e >> 8)) + body
    assert moved == 1, 'expected one low segment, found %d' % moved
    open(out, 'wb').write(res)

main(*sys.argv[1:])
