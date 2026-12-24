#!/usr/bin/env python3
"""Verify that nothing in an atasm build overlaps anything else.

atasm warns when a "*=" sends the assembler back over bytes it has already
emitted ("Address xxxx over-written"), and the Makefile fails on that.  What it
cannot see is a .ds region, which reserves space without emitting anything:
put one on top of code, or grow code into one, and the build is silent.
This covers that case.

Two checks:
  1. loaded xex segments against each other
  2. loaded xex segments against the reserved (.ds) regions, whose bases
     come from the .lbl file and whose sizes are given below
"""
import sys, re

# label -> size in bytes of the region it starts.  Only regions that are
# reserved with .ds and so never appear in the xex.
RESERVED = {
    'SHADEHI': 1024, 'SINSCALED512': 512, 'DROPTABS': 8*512,
    'DISTX': 25*256+160, 'DLIST': 293, 'SKYBUF': 9*40, 'MISSILES': 5*256,
    'WATERBUF': 40*32, 'FOLDE': 0x250,
}
# DISTX: from there on only 160 bytes of each page; stage.asm guards the rest.
# WAVETABS is absent on purpose: BuildWaves writes it over dist_by_dy and
# DropWave once those are used up.  data.asm guards the part that is not.

def segments(path):
    d = open(path, 'rb').read()
    i = 2 if d[:2] == b'\xff\xff' else 0
    out = []
    while i + 4 <= len(d):
        if d[i:i+2] == b'\xff\xff':
            i += 2
            continue
        s = d[i] | d[i+1] << 8
        e = d[i+2] | d[i+3] << 8
        i += 4 + (e - s + 1)
        out.append((s, e, 'xex'))
    return out

def labels(path):
    L = {}
    for line in open(path):
        m = re.match(r'^([0-9a-f]{4}) (\S+)\s*$', line)
        if m:
            L[m.group(2).upper()] = int(m.group(1), 16)
    return L

def main(base):
    base_path = base
    overruns = []
    L = labels(base + '.lbl')
    # what is loaded at LOWLOAD lives at LOWBASE; DistX is built over it later
    low = L['LOWLOAD']
    # and the skater is loaded where the water will be, and moved by SkateIn
    low = (low, L['WATERBASE'], L['RISELOAD'], L['GOLDLOAD'],      # the Fuji's pictures too, by Start
           L['STORMLOAD'], L['ONCEBASE'], L['STAGEINIT'], L['FOGLOAD'], 0x9E48)              # and stage.asm
    regions = [(s, e, 'code/data $%04X' % s) for s, e, _ in segments(base + '.xex') if s not in low]
    regions.append((L['LOWBASE'], L['LOWEND'] - 1, 'low part'))
    for name, size in RESERVED.items():
        if name in L:
            regions.append((L[name], L[name] + size - 1, name.lower()))
    # and a segment that straddles the start of the next thing
    BASES = list(RESERVED)
    for name in BASES:
        if name not in L:
            continue
        at = L[name]
        for s, e, n in segments(base_path + '.xex'):
            if s < at <= e and s not in low:
                print("  OVERRUN  %-18s $%04X-$%04X runs into %s at $%04X"
                      % (n, s, e, name.lower(), at))
                overruns.append(name)

    regions.sort()
    bad = 0
    for (s1, e1, n1), (s2, e2, n2) in zip(regions, regions[1:]):
        if s2 <= e1:
            print("  OVERLAP  %-18s $%04X-$%04X  and  %-18s $%04X-$%04X"
                  % (n1, s1, e1, n2, s2, e2))
            bad += 1
    print("%s: %d region%s, %s" % (base, len(regions), '' if len(regions) == 1 else 's',
                                   "%d OVERLAP(S)" % bad if bad else "no overlaps"))
    if overruns:
        print("   ...and %d overrun(s)" % len(overruns))
    return 1 if (bad or overruns) else 0

if __name__ == '__main__':
    if len(sys.argv) < 2:
        sys.exit("usage: check_layout.py <build/prefix> ...   "
                 "(reads <prefix>.xex and <prefix>.lbl)")
    sys.exit(max(main(a) for a in sys.argv[1:]))
