#!/usr/bin/env python3
"""The Moonlight Sonata as data for src/music.asm.

    gen_music.py [outfile]       default src/art/music.asm

Ludwig van Beethoven, op. 27 no. 2 (1801), checked against the Mutopia
Project's edition.  The moonlit scenes are the 1st movement, bars 1-9:
  arp   the triplets, one chord of three notes per beat
  bass  the left hand's lower line, one entry per half bar
  mel   the tune, (note, length); a beat is 12 units, so triplets are 4 and
        the dotted figure is 9 + 3.  A unit is 4 frames.
The storm is the 3rd, Presto agitato, bars 1-10 and 13-14 (11-12 repeat 9-10):
sixteenths of 8 frames, about 94 beats a minute, slower than on a piano, for
the right hand, eighths for the left.  Its sforzato chords call the lightning.
"""
import math, re, sys
OUT = sys.argv[1] if len(sys.argv) > 1 else 'src/art/music.asm'
CLOCK = 1773447.0                       # PAL; NTSC sounds 1% sharp, all voices alike
NAMES = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}


def freq(n):                            # 'G#3'
    return 440 * 2 ** ((NAMES[n[0]] + (1 if '#' in n else 0) + 12 * (int(n[-1]) + 1) - 69) / 12)


# one line a bar, one chord a beat; - is a rest.  B# is written with the
# octave of the B, so B#3 is the C just above it.
ARP = '''
G#3 C#4 E4 | G#3 C#4 E4  | G#3 C#4 E4  | G#3 C#4 E4
G#3 C#4 E4 | G#3 C#4 E4  | G#3 C#4 E4  | G#3 C#4 E4
A3 C#4 E4  | A3 C#4 E4   | A3 D4 F#4   | A3 D4 F#4
G#3 B#3 F#4| G#3 C#4 E4  | G#3 C#4 D#4 | F#3 B#3 D#4
E3 G#3 C#4 | G#3 C#4 E4  | G#3 C#4 E4  | G#3 C#4 E4
G#3 D#4 F#4| G#3 D#4 F#4 | G#3 D#4 F#4 | G#3 D#4 F#4
G#3 C#4 E4 | G#3 C#4 E4  | A3 C#4 F#4  | A3 C#4 F#4
G#3 B3 E4  | G#3 B3 E4   | A3 B3 D#4   | A3 B3 D#4
G#3 B3 E4  | G#3 B3 E4   | G#3 B3 E4   | -
'''
BASS = 'C#2 . B1 . A1 F#1 G#1 G#1 C#2 . B#1 . C#2 F#1 B1 . E2 .'.split()
MEL = [('-', 228), ('G#4', 9), ('G#4', 3), ('G#4', 36), ('G#4', 9), ('G#4', 3),
       ('G#4', 24), ('A4', 24), ('G#4', 24), ('F#4', 12), ('B4', 12), ('E4', 12), ('-', 36)]
# after the storm: the first four bars again, and home to C sharp minor
ARP2 = '\n'.join(ARP.strip().split('\n')[:4]) + '\nE3 G#3 C#4 | - | - | -'
BASS2 = BASS[:8] + ['C#2', '.']
MEL2 = [('-', 240)]

notes, chords, basses = [], [], []
def idx(lst, v):
    if v not in lst: lst.append(v)
    return lst.index(v)
def arp(text):
    out = []
    for beat in text.replace('\n', '|').strip('|').split('|'):
        t = beat.split()
        out.append(255 if t == ['-'] else idx(chords, tuple(idx(notes, n) for n in t)) * 3)
    return out + [254]
def bass(l): return [255 if n == '.' else idx(basses, n) for n in l]
def mel(l):
    return [b for n, d in l for b in (255 if n == '-' else idx(notes, n), d)] + [254, 0]

# --- The dawn: the shepherds' song from the Pastoral Symphony, op. 68, 5th
# movement.  The tune is Beethoven's, eight bars of 6/8, moved from F to E: the
# sonata's relative major, and where this channel is best in tune.  The
# accompaniment is an arrangement.  A beat is a dotted quarter, an eighth 4 units.
SONG = [('G#4', 12), ('E4', 8), ('B4', 4), ('G#4', 12), ('E4', 8), ('B3', 4),
        ('E4', 8), ('G#4', 4), ('B4', 8), ('G#4', 4), ('A4', 20), ('F#4', 4),
        ('A4', 12), ('F#4', 8), ('B4', 4), ('G#4', 12), ('E4', 8), ('G#4', 4),
        ('F#4', 8), ('C#4', 4), ('D#4', 8), ('B3', 4), ('B3', 4), ('E4', 20)]
I, V = 'E3 G#3 B3 | G#3 B3 E4', 'D#3 A3 B3 | F#3 A3 B3'
ARP4 = '|'.join([I, I] + [I, I, I, V, V, I, V, I] * 3 + [I, 'E3 G#3 B3 | -'])
BASS4 = ['E2', 'E2'] + ['E2', 'C#2', 'E2', 'B1', 'B1', 'E2', 'B1', 'E2'] * 3 + ['E2', '.']
MEL4 = [('-', 48)] + SONG * 3 + [('-', 48)]
# The end: that song once more, slower.  It comes home as the Fuji turns to gold, and then once more.
MEL6 = SONG[:6] + [('E4', 8), ('G#4', 4), ('F#4', 8), ('D#4', 4), ('E4', 24)] + SONG[12:-1] + [('E4', 32), ('-', 12)]
ARP6 = '|'.join([I, I, 'E3 G#3 B3 | F#3 A3 B3', I, V, I, V, I, 'E3 G#3 B3 | -'])
BASS6 = ['E2', 'C#2', 'B1', 'E2', 'B1', 'C#2', 'B1', 'E2', '.']
A1, A2, B1, B2, M1, M2 = arp(ARP), arp(ARP2), bass(BASS), bass(BASS2), mel(MEL), mel(MEL2)
A4, B4, M4 = arp(ARP4), bass(BASS4), mel(MEL4)
A6, B6, M6 = arp(ARP6), bass(BASS6), mel(MEL6)
for a, b, m in ((A1, B1, MEL), (A2, B2, MEL2), (A4, B4, MEL4), (A6, B6, MEL6)):
    assert len(a) - 1 == 2 * len(b) and sum(d for _, d in m) == 12 * (len(a) - 1)

# --- Winter: the Largo from Vivaldi's "L'inverno", op. 8 no. 4 (1725), after the
# Mutopia Project's edition, without bars 9, 10 and 15.  Solo violin, the second
# violin's plucked raindrops and the bass, from E flat down to C an octave below:
# the high end of this channel is shrill.  A bar a line, notes as in LilyPond.
def lily(text, octave, shift):
    """relative pitches -> [(note, sixteenths)]"""
    steps, out, dur = 'cdefgab', [], 4
    last = steps.index('e') + 7 * octave
    for t in text.split():
        name = re.match(r'(r|[a-g](?:es|s)?)([,\']*)(\d*)(\.?)(~?)$', t); n, o, d, dot, tie = name.groups()
        if d: dur = 16 // int(d) * (3 if dot else 2) // 2
        if n == 'r': out.append(('-', dur)); continue
        s = steps.index(n[0]); s += 7 * round((last - s) / 7); s += 7 * (o.count("'") - o.count(',')); last = s
        semi = 12 * (s // 7) + (0, 2, 4, 5, 7, 9, 11)[s % 7] - (len(n) > 1) + shift
        note = 'C C# D D# E F F# G G# A A# B'.split()[semi % 12] + str(semi // 12)
        if out and out[-1][0] == '~' + note: out[-1] = (note, out[-1][1] + dur)
        else: out.append((note, dur))
        if tie: out[-1] = ('~' + out[-1][0], out[-1][1])
    return [(n.strip('~'), d) for n, d in out]
SOLO5 = '''
ees8 bes'16 aes g8 f16 ees f8 bes, r8 bes
aes'16 g f ees d8 aes' aes g r g
f8 g16 aes bes8 c16 d ees,8 f16 g aes8 bes16 c
d,8 ees16 f g8 aes16 bes c,8 d16 ees f8 g16 ees
d4~ d16 bes a bes f'4~ f16 bes, a bes
g'4~ g16 bes, a bes a'4~ a16 f ees f
bes8 bes, r bes' bes16 aes g f ees d c bes
c4. bes8 bes4 r8 bes
aes'16 g f ees d8 aes' aes g r g
c,8 d16 ees f8 g16 aes d,8 ees16 f g8 aes16 bes
ees,8 f16 g aes8 bes16 c d,4 r8 d16 ees
f d c bes g' aes bes g f8 bes, r8 f'16 bes
g8 f16 ees d8. ees16 ees2~
ees1~
ees1
'''
DROPS5 = '''
bes16 ees g ees bes ees g bes, bes d f d bes d f d
bes d f d bes d f d bes ees g ees bes ees g bes,
d aes' g f bes aes g f ees g f ees aes g f ees
d f ees d g f ees d c ees d c f ees d c
bes d f d bes d f d bes d f d bes d f d
bes ees g ees bes ees g ees c f a f c f a c,
bes d f d bes d f bes, bes c f c bes c f c
a c f c a c f a, f bes d bes f bes d bes
bes d f d bes d f d bes ees g ees bes ees g ees
c ees c ees c f c f d f d f d g d g
ees g ees g ees aes ees aes bes, d f d bes d f d
bes d f d bes ees g bes, bes d f d bes d f bes,
bes ees g bes, bes d f d bes ees g ees bes ees g bes,
g bes ees bes g bes ees bes ees, g bes g ees g bes g
'''
CELLO5 = '''
ees2 bes bes ees d c bes aes bes bes ees ees bes f f bes
bes ees aes, bes c bes bes bes ees, ees ees ees'''
DOWN = -15
MEL5 = [(n, d * 3) for n, d in lily(SOLO5, 5, DOWN)]
pl = [n for n, _ in lily(DROPS5, 5, DOWN)]
BASS5 = [n for n, _ in lily(CELLO5, 3, DOWN)] + ['.', '.']
PLUCK5 = [pl[i:i + 4] for i in range(0, len(pl), 4)] + [['-'] * 4] * 4
assert len(PLUCK5) == 2 * len(BASS5) == 60 and sum(d for _, d in MEL5) == 60 * 12, (len(PLUCK5), len(BASS5), sum(d for _, d in MEL5))
# just a page of (note, length): no room for the end mark, so the last note is long
B5, M5 = bass(BASS5), mel(MEL5[:-1] + [(MEL5[-1][0], 255)])[:-2]
assert len(M5) == 256
fours, A5 = [], []
for q in PLUCK5: A5.append(255 if q[0] == '-' else len(chords) * 3 + idx(fours, tuple(idx(notes, n) for n in q)) * 4)
A5.append(254)
assert max(v for v in A5 if v < 254) + 3 < 250

# --- 3rd movement.  . holds, - is a rest, C5+E5+G#5 is a chord, rolled quickly;
# ! before a note: lightning.  G#2, too low for this channel, is left out.
RUN = '''
-    -    C#3  E3   G#3  C#3  E3   G#3  C#4  E3   G#3  C#4  E4   G#3  C#4  E4
G#4  C#4  E4   G#4  C#5  E4   G#4  C#5  E5   G#4  C#5  E5   !C#5+E5+G#5 . C#5+E5+G#5 .
!-   -    C3   D#3  G#3  C3   D#3  G#3  C4   D#3  G#3  C4   D#4  G#3  C4   D#4
G#4  C4   D#4  G#4  C5   D#4  G#4  C5   D#5  G#4  C5   D#5  !C5+D#5+G#5 . C5+D#5+G#5 .
!-   C#3  F3   G#3  C#4  F3   G#3  C#4  F4   G#3  C#4  F4   G#4  C#4  F4   G#4
C#5  F4   G#4  C#5  F5   G#4  C#5  F5   G#5  C#5  F5   G#5  !C#5+F5+G#5 . C#5+F5+G#5 .
!-   C#3  F#3  A3   C#4  C#4  F#4  A4   C#5  C#5  F#5  A5   !C#5+F#5 . C#5+F#5 .
-    C#3  E3   G3   C#4  C#4  E4   G4   C#5  C#5  E5   G5   !C#5+G5  . C#5+G5  .
!C5+G#5 . G#4 G#5  G#4  G#5  A#4  G#5  C5   G#5  C#5  G#5  D#5  G#5  C5   G#5
D#5  G#5  C#5  G#5  F#5  G#5  E5   G#5  D#5  G#5  C#5  G#5  C5   G#5  A4   G5
!G#4 G#5  G#4  G#5  G#4  G#5  A#4  G#5  C5   G#5  C#5  G#5  D#5  G#5  C5   G#5
D#5  G#5  C#5  G#5  F#5  G#5  E5   G#5  D#5  G#5  C#5  G#5  C5   G#5  A4   G5
G#4  G#5  A4   G5   G#4  G#5  A4   G5   G#4  G#5  A4   G5   G#4  G#5  A4   G5
!G#4+G#5 . .   .    G#3  .    .    .    .    .    .    .    .    .    .    .
'''.split()
def eighths(lo, hi, bars): return [lo, hi] * 4 * bars
LEFT = (eighths('C#2', 'G#2', 2) + eighths('B#1', 'G#2', 2) + eighths('B1', 'G#2', 2) + eighths('A1', 'A2', 2)
        + ['G#1'] + ['.'] * 15 + ['G#2'] + ['.'] * 15 + ['G#2', '.'] * 4 + ['G#2', '.', 'G#1'] + ['.'] * 5)
assert len(RUN) == 14 * 16 and len(LEFT) == 14 * 8, (len(RUN), len(LEFT))
RUN = RUN[:160] + RUN[192:]; LEFT = LEFT[:80] + LEFT[96:]                   # without bars 11-12
# A bare square wave is shrill where a piano is brilliant, so nothing goes above
# A4 (C5 is also 14 cents flat, the coarsest step of the scale): chords and everything from bar 9 on an octave down, and in the runs
# the notes beyond it, which makes them break like waves instead of climbing.
def lower(n, i):
    name, o = n[:-1], int(n[-1])
    if i >= 128: return n if n == 'G#3' else name + str(o - 1)
    return name + str(o - 1) if freq(n) > freq('A4') * 1.01 else n
def voiced(t, i):
    if t in '.-' or t in ('!-', '!.'): return t
    hit, t = ('!', t[1:]) if t[0] == '!' else ('', t)
    if '+' in t: return hit + '+'.join(n[:-1] + str(int(n[-1]) - 1) for n in t.split('+'))
    return hit + lower(t, i)
RUN = [voiced(t, i) for i, t in enumerate(RUN)]
RUN = [re.sub(r'C(\d)', lambda m: 'B#%d' % (int(m[1]) - 1), t).replace('F3', 'E#3').replace('F4', 'E#4') for t in RUN]    # what they are in C sharp
rolls, run = [], []
for t in RUN:
    hit = 0x80 if t[0] == '!' else 0; t = t.strip('!')
    if t == '.': v = 62
    elif t == '-': v = 63
    elif '+' in t:
        c = [idx(notes, n) for n in t.split('+')]; c = (c + c[-1:])[:3]     # rolled, see MS_Roll
        v = 64 + idx(rolls, tuple(c))
    else: v = idx(notes, t)
    run.append(v | hit)
# a strike is flagged one sixteenth early: it takes about that long to show
run = [(v & 127) | (run[(i + 1) % len(run)] & 128) for i, v in enumerate(run)]
left = [254 if n == '.' else idx(basses, n) for n in LEFT]
assert len(notes) < 62 and len(rolls) < 60

# Two voices whose dividers are not in a simple ratio beat against each other, a slow
# vibrato nobody asked for: 2.7 Hz between G#3 and G#4, 5.4 Hz between G#3 and C#4.  A
# mixer that is not linear, like the real one and Altirra's, makes it twice as strong for
# fourths.  So octave 4 is tuned by this table, the dividers for which the scores beat
# least, and all other octaves are its doubles.  C to B is C major with pure intervals.
# B# and E# are the same keys on a piano, but thirds in the sonata's chords.
TUNE = {'C': 120, 'C#': 114, 'D': 108, 'D#': 102, 'E': 96, 'F': 90, 'F#': 85, 'G': 80, 'G#': 76,
        'A': 72, 'A#': 68, 'B': 64, 'B#': 122, 'E#': 91}
def half(n):                                # half a wave, in steps of 28 clocks
    name, o = n[:-1], int(n[-1]) + (n[:-1] == 'B#')
    v = TUNE[name] * 2 ** (4 - o); assert v == int(v), n
    return int(v)
f8 = [half(n) - 1 for n in notes]
f16 = [half(n) * 28 - 7 for n in basses]
cents = [1200 * math.log2(CLOCK / 56 / (v + 1) / freq(n)) for v, n in zip(f8, notes)]
assert max(f8) < 256 and max(map(abs, cents)) < 18
print('%d notes, worst %.0f cents off; %d + %d beats, %d sixteenths' % (len(notes), max(map(abs, cents)), len(A1) - 1, len(A2) - 1, len(run)))
# the left hand's upper octave, where eight bits reach that low; 0 = no
octave = [half(n) // 2 - 1 for n in basses]
octave = [v if v < 256 else 0 for v in octave]
# soft start, exponential decay; the last entry is where a voice rests: silence
env = lambda a, tau, n: [round(a * .6)] + [round(a * math.exp(-i / tau)) for i in range(1, n - 1)] + [0]
# A square wave is hard enough: the quiet pieces swell for a moment before they decay.
soft = lambda up, a, tau, n: up + [round(a * math.exp(-i / tau)) for i in range(n - 1 - len(up))] + [0]
with open(OUT, 'w') as f:
    f.write('; music.asm - generated by tools/gen_music.py, do not edit\n; Beethoven, Moonlight Sonata, 1st movement, bars 1-9, and 3rd, bars 1-10, 13-14;\n; the theme of Symphony no. 6, 5th movement.  Vivaldi, Winter, 2nd movement.\n')
    f.write('; Notes: %s\n; Bass:  %s\n' % (' '.join(notes), ' '.join(basses)))
    for label, d in (('NoteF', f8), ('BassLo', [v & 255 for v in f16]), ('BassHi', [v >> 8 for v in f16]),
                     ('Chords', [n for c in chords + fours for n in c]),
                     ('Arp1', A1), ('Arp2', A2), ('Bass1', B1), ('Bass2', B2), ('Mel1', M1), ('Mel2', M2), ('Arp4', A4), ('Bass4', B4), ('Mel4', M4), ('Arp5', A5), ('Bass5', B5),
                     ('OctF', octave), ('Run3', run), ('Left3', left), ('Rolls', [n for c in rolls for n in c]),
                     # the first of three is struck harder; both ring on under the next note
                     ('EnvArp', soft([2, 4], 5, 20, 32) + soft([1, 3], 3.4, 20, 32)), ('EnvMel', soft([3, 6], 7, 30, 64)), ('EnvBass', soft([3], 5, 38, 64)),
                     ('EnvRun', env(7, 12, 32) + env(3, 9, 32) + [3, 4, 5, 6] + env(6, 14, 29)[1:]), ('EnvLeft', env(9, 10, 32)), ('EnvLong', env(9, 34, 64))):
        f.write(label + ':\n')
        for i in range(0, len(d), 16): f.write('        .byte ' + ','.join('$%02X' % b for b in d[i:i + 16]) + '\n')
with open(OUT.replace('music.asm', 'music5.asm'), 'w') as f:
    f.write('; music5.asm - generated by tools/gen_music.py: the solo violin of the Largo\nMel5:\n')
    for i in range(0, len(M5), 16): f.write('        .byte ' + ','.join('$%02X' % b for b in M5[i:i + 16]) + '\n')
    print('largo: %d chords, tune %d bytes, %s .. %s' % (len(chords) * 3 + len(fours) * 4, len(M5), min((n for n, _ in MEL5 if n != '-'), key=freq), max((n for n, _ in MEL5 if n != '-'), key=freq)))
with open(OUT.replace('music.asm', 'music6.asm'), 'w') as f:
    f.write('; music6.asm - generated by tools/gen_music.py: the end\n')
    for label, d in (('Arp6', A6), ('Bass6', B6), ('Mel6', M6)):
        f.write(label + ':\n        .byte ' + ','.join('$%02X' % b for b in d) + '\n')
