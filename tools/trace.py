#!/usr/bin/env python3
"""Two debugging probes, on the command line.

    trace.py hot   <routine>            where the time goes, or where it hangs
    trace.py watch <symbol> <routine>   who writes to this, and from where

Both take symbol names as they appear in build/gewitter.lbl, case-insensitive.

    python3 tools/trace.py hot   RENDERWATER
    python3 tools/trace.py watch SKYTAB VBI
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from atari_harness import Machine


def main(argv):
    if len(argv) < 2:
        print(__doc__); return 2
    mode, prefix = argv[0], 'build/gewitter'
    m = Machine(prefix)
    m.run_to_main()

    if mode == 'hot':
        routine = m[argv[1]]
        c = m.cpu
        c.push(0x7F); c.push(0xEF)          # a sentinel to return to
        c.pc = routine
        h = m.hot(0x7FF0, tick=400)
        print("hottest addresses in %s:" % argv[1].upper())
        for pc, n in h.most_common(10):
            print("  $%04X  %9d   %s" % (pc, n, m.near(pc)))
        return 0

    if mode == 'watch':
        sym, routine = m[argv[1]], m[argv[2]]
        hits = m.watch(sym)
        m.call(routine, tick=400)
        print("writes to %s ($%04X) during %s:" % (argv[1].upper(), sym, argv[2].upper()))
        if not hits:
            print("  none")
        for pc, ad, v in hits:
            print("  $%04X wrote $%02X   from %s" % (ad, v, m.near(pc)))
        return 0

    print(__doc__); return 2


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
