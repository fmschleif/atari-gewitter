"""A headless Atari, just enough of one to run this demo's 6502.

sim6502.py executes instructions and nothing else: there is no ANTIC, no
GTIA, no DMA and no interrupts.  That means this harness can check anything
the CPU computes - buffer contents, counters, table construction, whether a
routine terminates - and NOTHING about what the beam actually paints.
Priority, interrupts and colours are outside it; tools/shot.c shows those.

What it does supply:
  * the OS entry points the demo calls, stubbed to RTS
  * a fake RTCLOK tick, for code that waits on the vertical blank
"""
import re, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sim6502 import CPU, load_xex

SENTINEL = 0x7FF0               # a return address no real code uses


class Machine:
    def __init__(self, prefix):
        self.sym = {}
        for line in open(prefix + '.lbl'):
            m = re.match(r'^([0-9a-f]{4}) (\S+)\s*$', line)
            if m:
                self.sym[m.group(2).upper()] = int(m.group(1), 16)
        self.mem = bytearray(65536)
        run = load_xex(prefix + '.xex', self.mem)
        for vec in (0xE45C, 0xE45F, 0xE462, 0xE465, 0xE468):
            self.mem[vec] = 0x60            # SETVBV, XITVBV and neighbours
        self.mem[0x02FC] = 0xFF             # CH: no key held
        self.cpu = CPU(self.mem)
        self.cpu.pc = run

    def __getitem__(self, name):
        return self.sym[name.upper()]

    def run_to_main(self, limit=40_000_000):
        main = self['MAIN']
        n = 0
        while self.cpu.pc != main and n < limit:
            self.cpu.step(); n += 1
        if self.cpu.pc != main:
            raise RuntimeError("never reached Main in %d instructions" % limit)
        return n

    def call(self, addr, limit=60_000_000, tick=0):
        """JSR to addr and return the instruction count.

        tick: if non-zero, bump RTCLOK every `tick` instructions, for code
        that spins waiting for a vertical blank that does not exist here.
        """
        c = self.cpu
        c.push((SENTINEL - 1) >> 8); c.push((SENTINEL - 1) & 0xFF)
        c.pc = addr
        n = 0
        while c.pc != SENTINEL and n < limit:
            c.step(); n += 1
            if tick and n % tick == 0:
                self.mem[0x14] = (self.mem[0x14] + 1) & 0xFF
        if c.pc != SENTINEL:
            raise RuntimeError("call to $%04X ran away (%d instructions)"
                               % (addr, limit))
        return n

    def call_random(self, addr, dice, limit=1_000_000):
        """call(), with another value in RANDOM for every instruction."""
        c, mem, n = self.cpu, self.mem, 0
        sp = c.sp; c.push(0x7F); c.push(0xEF); c.pc = addr
        noise = dice.randbytes(4099)
        while c.pc != 0x7FF0:
            mem[0xD20A] = noise[n % 4099]; c.step(); n += 1
            if n > limit: raise RuntimeError('no return from %04X' % addr)
        assert c.sp == sp
        return n

    def frame(self, limit=8_000_000, tick=0):
        """One vertical blank, then one pass of the main loop."""
        self.call(self['VBI'], tick=tick)
        main = self['MAIN']
        c = self.cpu
        c.pc = main
        n = 0
        while n < limit:
            c.step(); n += 1
            if c.pc == main:
                break
            if tick and n % tick == 0:
                self.mem[0x14] = (self.mem[0x14] + 1) & 0xFF
        else:
            raise RuntimeError("main loop did not come round")
        self.mem[0x14] = (self.mem[0x14] + 1) & 0xFF
        return n

    # ------------------------------------------------------------------
    # Debugging aids
    # ------------------------------------------------------------------
    def watch(self, lo, hi=None, limit=40):
        """Record every write into [lo,hi] and which instruction did it.

        This is the tool for "something is clobbering my variable".  It found
        a routine overwriting its own loop counter in one run, after the
        symptom - an apparent infinite loop - had looked like anything but.

        Returns the list it will fill: (pc, addr, value) per write.
        """
        hi = lo if hi is None else hi
        hits = []
        cpu = self.cpu
        inner = cpu.wr

        def watched(ad, v, _c=cpu, _i=inner):
            if lo <= (ad & 0xFFFF) <= hi and len(hits) < limit:
                hits.append((_c.pc, ad & 0xFFFF, v & 0xFF))
            _i(ad, v)

        cpu.wr = watched
        return hits

    def unwatch(self):
        """Put the plain write path back."""
        from sim6502 import CPU
        self.cpu.wr = CPU.wr.__get__(self.cpu, CPU)

    def near(self, addr):
        """The nearest symbol at or below addr, as 'NAME+n'."""
        best, name = -1, '?'
        for n, a in self.sym.items():
            if best < a <= addr:
                best, name = a, n
        return name if best == addr else "%s+%d" % (name, addr - best)

    def hot(self, stop, limit=3_000_000, tick=0):
        """Run to `stop`, counting visits per address.  Returns a Counter.

        The first move when something hangs: the hottest address is the loop
        you are stuck in, and self.near() turns it into a label.
        """
        import collections
        h = collections.Counter()
        c = self.cpu
        n = 0
        while c.pc != stop and n < limit:
            h[c.pc] += 1
            c.step(); n += 1
            if tick and n % tick == 0:
                self.mem[0x14] = (self.mem[0x14] + 1) & 0xFF
        return h
