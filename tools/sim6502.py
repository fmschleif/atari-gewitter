"""A small, quick 6502 interpreter for checking the demo's logic offline.

CPU and RAM only: no ANTIC, no GTIA, no interrupts, no cycle counts, no
decimal mode.  Every opcode becomes one Python function, generated once at
import, so a step is a table lookup and a call.

    mem = bytearray(65536)
    run = load_xex('build/gewitter.xex', mem)
    cpu = CPU(mem); cpu.pc = run
    while ...: cpu.step()

All memory writes go through cpu.wr, which atari_harness.watch replaces.
"""

_ADDR = {       # mode: (code computing e, length)
    'imm': ('e=pc+1', 2), 'zp': ('e=m[pc+1]', 2),
    'zpx': ('e=(m[pc+1]+s.x)&255', 2), 'zpy': ('e=(m[pc+1]+s.y)&255', 2),
    'abs': ('e=m[pc+1]|m[pc+2]<<8', 3),
    'abx': ('e=((m[pc+1]|m[pc+2]<<8)+s.x)&65535', 3),
    'aby': ('e=((m[pc+1]|m[pc+2]<<8)+s.y)&65535', 3),
    'izx': ('p=(m[pc+1]+s.x)&255;e=m[p]|m[(p+1)&255]<<8', 2),
    'izy': ('p=m[pc+1];e=((m[p]|m[(p+1)&255]<<8)+s.y)&65535', 2),
}
_NZ = ';s.Z=v==0;s.N=v>127'
_ADC = ('t=s.a+v+s.C;s.V=(~(s.a^v)&(s.a^t)&128)!=0;s.C=int(t>255);v=s.a=t&255' + _NZ)
_CMP = 't=s.%s-m[e];s.C=int(t>=0);v=t&255' + _NZ
_OPS = {        # body, {opcode: mode}
    'lda': ('v=s.a=m[e]' + _NZ, {0xA9: 'imm', 0xA5: 'zp', 0xB5: 'zpx', 0xAD: 'abs', 0xBD: 'abx', 0xB9: 'aby', 0xA1: 'izx', 0xB1: 'izy'}),
    'ldx': ('v=s.x=m[e]' + _NZ, {0xA2: 'imm', 0xA6: 'zp', 0xB6: 'zpy', 0xAE: 'abs', 0xBE: 'aby'}),
    'ldy': ('v=s.y=m[e]' + _NZ, {0xA0: 'imm', 0xA4: 'zp', 0xB4: 'zpx', 0xAC: 'abs', 0xBC: 'abx'}),
    'sta': ('s.wr(e,s.a)', {0x85: 'zp', 0x95: 'zpx', 0x8D: 'abs', 0x9D: 'abx', 0x99: 'aby', 0x81: 'izx', 0x91: 'izy'}),
    'stx': ('s.wr(e,s.x)', {0x86: 'zp', 0x96: 'zpy', 0x8E: 'abs'}),
    'sty': ('s.wr(e,s.y)', {0x84: 'zp', 0x94: 'zpx', 0x8C: 'abs'}),
    'adc': ('v=m[e];' + _ADC, {0x69: 'imm', 0x65: 'zp', 0x75: 'zpx', 0x6D: 'abs', 0x7D: 'abx', 0x79: 'aby', 0x61: 'izx', 0x71: 'izy'}),
    'sbc': ('v=m[e]^255;' + _ADC, {0xE9: 'imm', 0xE5: 'zp', 0xF5: 'zpx', 0xED: 'abs', 0xFD: 'abx', 0xF9: 'aby', 0xE1: 'izx', 0xF1: 'izy'}),
    'and': ('v=s.a=s.a&m[e]' + _NZ, {0x29: 'imm', 0x25: 'zp', 0x35: 'zpx', 0x2D: 'abs', 0x3D: 'abx', 0x39: 'aby', 0x21: 'izx', 0x31: 'izy'}),
    'ora': ('v=s.a=s.a|m[e]' + _NZ, {0x09: 'imm', 0x05: 'zp', 0x15: 'zpx', 0x0D: 'abs', 0x1D: 'abx', 0x19: 'aby', 0x01: 'izx', 0x11: 'izy'}),
    'eor': ('v=s.a=s.a^m[e]' + _NZ, {0x49: 'imm', 0x45: 'zp', 0x55: 'zpx', 0x4D: 'abs', 0x5D: 'abx', 0x59: 'aby', 0x41: 'izx', 0x51: 'izy'}),
    'cmp': (_CMP % 'a', {0xC9: 'imm', 0xC5: 'zp', 0xD5: 'zpx', 0xCD: 'abs', 0xDD: 'abx', 0xD9: 'aby', 0xC1: 'izx', 0xD1: 'izy'}),
    'cpx': (_CMP % 'x', {0xE0: 'imm', 0xE4: 'zp', 0xEC: 'abs'}),
    'cpy': (_CMP % 'y', {0xC0: 'imm', 0xC4: 'zp', 0xCC: 'abs'}),
    'bit': ('v=m[e];s.N=v>127;s.V=(v&64)!=0;s.Z=(v&s.a)==0', {0x24: 'zp', 0x2C: 'abs'}),
    'inc': ('v=(m[e]+1)&255;s.wr(e,v)' + _NZ, {0xE6: 'zp', 0xF6: 'zpx', 0xEE: 'abs', 0xFE: 'abx'}),
    'dec': ('v=(m[e]-1)&255;s.wr(e,v)' + _NZ, {0xC6: 'zp', 0xD6: 'zpx', 0xCE: 'abs', 0xDE: 'abx'}),
    'asl': ('v=m[e];s.C=v>>7;v=v<<1&255;s.wr(e,v)' + _NZ, {0x06: 'zp', 0x16: 'zpx', 0x0E: 'abs', 0x1E: 'abx'}),
    'lsr': ('v=m[e];s.C=v&1;v>>=1;s.wr(e,v)' + _NZ, {0x46: 'zp', 0x56: 'zpx', 0x4E: 'abs', 0x5E: 'abx'}),
    'rol': ('v=m[e];c=s.C;s.C=v>>7;v=(v<<1|c)&255;s.wr(e,v)' + _NZ, {0x26: 'zp', 0x36: 'zpx', 0x2E: 'abs', 0x3E: 'abx'}),
    'ror': ('v=m[e];c=s.C;s.C=v&1;v=v>>1|c<<7;s.wr(e,v)' + _NZ, {0x66: 'zp', 0x76: 'zpx', 0x6E: 'abs', 0x7E: 'abx'}),
}
_IMPLIED = {
    0xAA: 'v=s.x=s.a' + _NZ, 0xA8: 'v=s.y=s.a' + _NZ, 0x8A: 'v=s.a=s.x' + _NZ, 0x98: 'v=s.a=s.y' + _NZ,
    0xBA: 'v=s.x=s.sp' + _NZ, 0x9A: 's.sp=s.x',
    0xE8: 'v=s.x=(s.x+1)&255' + _NZ, 0xCA: 'v=s.x=(s.x-1)&255' + _NZ,
    0xC8: 'v=s.y=(s.y+1)&255' + _NZ, 0x88: 'v=s.y=(s.y-1)&255' + _NZ,
    0x0A: 'v=s.a;s.C=v>>7;v=s.a=v<<1&255' + _NZ, 0x4A: 'v=s.a;s.C=v&1;v=s.a=v>>1' + _NZ,
    0x2A: 'v=s.a;c=s.C;s.C=v>>7;v=s.a=(v<<1|c)&255' + _NZ, 0x6A: 'v=s.a;c=s.C;s.C=v&1;v=s.a=v>>1|c<<7' + _NZ,
    0x18: 's.C=0', 0x38: 's.C=1', 0xB8: 's.V=False', 0x78: 'pass', 0x58: 'pass', 0xEA: 'pass', 0xD8: 'pass',
    0x48: 's.push(s.a)', 0x68: 'v=s.a=s.pop()' + _NZ,
    0x08: 's.push(s.N<<7|s.V<<6|48|s.Z<<1|s.C)', 0x28: 'v=s.pop();s.N=v>127;s.V=(v&64)!=0;s.Z=(v&2)!=0;s.C=v&1',
}
_BRANCH = {0xF0: 's.Z', 0xD0: 'not s.Z', 0xB0: 's.C', 0x90: 'not s.C', 0x30: 's.N', 0x10: 'not s.N', 0x70: 's.V', 0x50: 'not s.V'}
_JUMP = {
    0x4C: 's.pc=m[pc+1]|m[pc+2]<<8',
    0x6C: 'p=m[pc+1]|m[pc+2]<<8;s.pc=m[p]|m[p&65280|(p+1)&255]<<8',
    0x20: 't=pc+2;s.push(t>>8);s.push(t&255);s.pc=m[pc+1]|m[pc+2]<<8',
    0x60: 't=s.pop();s.pc=((s.pop()<<8|t)+1)&65535',
    0x40: 's.pop();t=s.pop();s.pc=s.pop()<<8|t',        # flags are not restored
}


def _build():
    src = {op: '%s;%s;s.pc=pc+%d' % (_ADDR[mode][0], body, _ADDR[mode][1])
           for body, modes in _OPS.values() for op, mode in modes.items()}
    src.update({op: body + ';s.pc=pc+1' for op, body in _IMPLIED.items()})
    src.update({op: 'o=m[pc+1];s.pc=pc+2+(o-((o&128)<<1) if %s else 0)' % c for op, c in _BRANCH.items()})
    src.update(_JUMP)
    ns = {}
    exec('\n'.join('def f%d(s,m,pc):\n  %s' % (op, body) for op, body in src.items()), ns)
    def bad(s, m, pc):
        raise Exception("unimplemented opcode $%02X at $%04X" % (m[pc], pc))
    return [ns.get('f%d' % i, bad) for i in range(256)]


_TABLE = _build()


class CPU:
    def __init__(s, mem):
        s.m = mem; s.a = s.x = s.y = 0; s.sp = 0xFD; s.pc = 0
        s.C = 0; s.Z = s.N = s.V = False

    def wr(s, ad, v): s.m[ad] = v
    def push(s, v): s.wr(0x100 + s.sp, v); s.sp = (s.sp - 1) & 255
    def pop(s): s.sp = (s.sp + 1) & 255; return s.m[0x100 + s.sp]

    def step(s):
        pc = s.pc
        _TABLE[s.m[pc]](s, s.m, pc)


def load_xex(path, mem):
    """Load an Atari .xex into mem, returning the run address from $02E0."""
    d = open(path, 'rb').read(); i = 2 if d[0] == 0xFF and d[1] == 0xFF else 0
    run = None
    while i + 3 < len(d):
        st = d[i] | (d[i + 1] << 8)
        if st == 0xFFFF: i += 2; continue
        en = d[i + 2] | (d[i + 3] << 8); i += 4
        n = en - st + 1
        mem[st:st + n] = d[i:i + n]; i += n
        if st <= 0x2E0 <= en: run = mem[0x2E0] | (mem[0x2E1] << 8)
    return run
