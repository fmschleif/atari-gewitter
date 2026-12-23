#!/usr/bin/env python3
"""Run the whole show in the 6502 interpreter and check what it computes.

One vertical blank per frame for one full trip through the script, and a
pass of the water now and then.  What the beam does is not covered here:
that is what `make sheet` is for.

usage: test_demo.py [build/gewitter]
"""
import os, random, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from atari_harness import Machine

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
fails = []


def check(ok, what):
    print('  %s %s' % ('ok  ' if ok else 'FAIL', what))
    if not ok: fails.append(what)


def const(name):
    m = re.search(r'^%s\s*=\s*(\d+)' % name, open(os.path.join(ROOT, 'src/config.inc')).read(), re.M)
    return int(m.group(1))


def main(prefix):
    m = Machine(prefix); mem = m.mem
    NP, H, LUP = const('NPARAM'), 136, 67
    P = {n: const('P_' + n) for n in 'SKY DIM AMP RAIN MOON LOGO LCOL STORM GLASS GX CLOUD GHUE MUSIC DAWN RISE WARM WIN FLIES SHOT FISH HIT GOLD SNOW ICE FROST CRACK SKATE BIRD STAR METEOR GILD'.split()}
    LIMIT = {'SKY': 24, 'SNOW': 3, 'ICE': 40, 'FROST': 10, 'CRACK': 1, 'SKATE': 1, 'DAWN': 1, 'RISE': 56, 'WARM': 65, 'WIN': 1, 'FLIES': 1, 'SHOT': 1, 'FISH': 6, 'GOLD': 56, 'HIT': 1, 'DIM': 60, 'AMP': 8, 'RAIN': 5, 'LCOL': 7, 'STORM': 3, 'STAR': 40, 'METEOR': 2, 'GILD': 17, 'GLASS': 2, 'MUSIC': 6, 'BIRD': 1, 'MOON': H, 'LOGO': H}

    # --- tables that have to agree with each other ---
    rr = m['ROWREP']
    check(sum(mem[rr:rr + 32]) == const('WATER_SCAN'), 'RowRep adds up to the height of the water')
    art = lambda f, l: len(re.findall(r'\$', re.search(l + r':\n((?:\s+\.byte.*\n)+)', open(os.path.join(ROOT, 'src/art', f)).read()).group(1)))
    check(art('sprites.asm', 'MoonL') == const('MOON_H') and art('sprites.asm', 'Logo0') == const('LOGO_H')
          and art('glass.asm', 'GlassSide') == const('GLASS_N') and art('glass.asm', 'MirrorSide') == const('MIRROR_N'),
          'art sizes match config.inc')
    a, times, bad, base = m['SCRIPT'], [], [], 0
    while True:
        t, p, v, r = mem[a:a + 4]; times.append(base + t); a += 4
        if p == 255: break
        if p == 254: base += t; continue
        if p >= NP or any(P[k] == p and v > LIMIT[k] for k in LIMIT): bad.append((t, p, v))
    check(times == sorted(times), 'script is in order of time (%d lines)' % len(times))
    check(not bad, 'script stays inside every parameter\'s range %s' % (bad or ''))

    m.run_to_main()
    drops = lambda: bytes(mem[m['SKYFONT'] + const('RAIN_GLYPH') * 8:m['SKYFONT'] + const('RAIN_GLYPH') * 8 + 128]); drops0 = drops(); flights = []
    skymap0 = bytes(mem[m['SKYMAP']:m['SKYMAP'] + 360])
    W = m['WATERBUF']
    water = lambda: bytes(mem[W:W + 1280])
    dl = m['DLIST']
    check(mem[dl + 26 + 88 * 3] == 0x41, 'display list ends with its jump')

    # --- the whole show ---
    levs = lambda: list(mem[m['LINELEV'] + 16:m['LINELEV'] + 120])
    cur = lambda k: mem[m['PCUR'] + P[k]]
    end = times[-1] * 32; logo_ = [bytes(mem[m['LOGO%d' % i]:m['LOGO%d' % i] + 56]) for i in range(4)]; sky_ = lambda i: bytes(mem[m['PLAYER%d' % i] + LUP:m['PLAYER%d' % i] + LUP + 56])
    bolts = lambda i: bytes(mem[m['BOLT%d' % i]:m['BOLT%d' % i] + 34])
    seen = {k: set() for k in P}
    was = None; jumps = steps = bands = lens = shades = 0; story = []
    meteors = set(); shines = []; golds = []; loose = 0
    lit = kern = 0; first = {}; pictures = set(); sky_bad = 0; high = 0
    dice = random.Random(1)
    for f in range(end + 40):
        n = m.call_random(m['VBI'], dice) if mem[m['STARST']] else m.call(m['VBI']); high = max(high, n)
        for k in P: seen[k].add(cur(k))
        now = list(mem[m['LINECOL'] + 16:m['LINECOL'] + 120])
        if was:
            ch = [(x, y) for x, y in zip(was, now) if x != y]; steps += len(ch)
            jumps += len(set(zip(waslv, levs())) - {(i, i) for i in range(6)}) > 5 or any(abs(x - y) > 1 for x, y in zip(waslv, levs()))
            # a shade may take one step round the colour wheel or in brightness
            pal = list(mem[m['LEVCOL']:m['LEVCOL'] + 6]); d = [(x, y) for x, y in zip(waspal, pal) if x != y]
            shades += len(d) > 1 or any(x > 15 and y > 15 and abs((x >> 4) - (y >> 4)) + abs((x & 15) - (y & 15)) // 2 > 1 for x, y in d)
        was, waslv, waspal = now, levs(), list(mem[m['LEVCOL']:m['LEVCOL'] + 6])
        lv = levs()
        avg = [sum(lv[i:i + 8]) for i in range(97)]
        bands += any(a - b > 1.01 for a, b in zip(avg, avg[8:]))
        for r in range(1, 13):                      # what the interrupts show, line by line
            c = now[r * 8:r * 8 + 8]; k = mem[m['ROWLEN'] + r]
            c = lv[r * 8:r * 8 + 8]
            if r != 4 or k < 4: lens += [c[0], c[0]] + c[2:2 + k] + [c[1 + k] if k else c[0]] * (6 - k) != [c[0], c[0]] + c[2:]
        if f % 4 == 0: m.call(m['FADESHADE'])
        if mem[m['BOLTLIT']]: lit += 1
        if mem[m['KERNEL']]: kern += 1
        if cur('LOGO') < H and 'logo' not in first: first['logo'] = f
        m.call(m['DAWNSCENE']); m.call(m['UPDATESTORM'])
        if f % 6 == 0 and (mem[m['WINTER']] or cur('SKY') >= const('SKY_WINTER')): m.call(m['WINTERSCENE'])
        if mem[m['WINTER']]:
            ice = mem[m['ICEAT']]
            if ice == 40 and 'ice' not in first:
                w0 = water(); m.call(m['RENDERWATER']); m.call(m['RENDERWATER']); first['ice'] = water() == w0 and all(4 < n < 16 for b in w0 for n in (b >> 4, b & 15))
                first['icy'] = f
            if 'ice' in first and ice == 0 and 'thaw' not in first:
                w0 = water(); [m.call(m['RENDERWATER']) for _ in range(4)]
                first['thaw'] = mem[m['ICEL']:m['ICEL'] + 64] == bytes([0] * 32 + [40] * 32) and all(water()[i:i + 40] != w0[i:i + 40] for i in range(160, 1280, 40))
            if cur('SKY') == 23 and 'clear' not in first:
                first['calm'] = not any(any(mem[m['PLAYER%d' % p]:m['PLAYER%d' % p] + 256]) for p in range(4)) and len(set(mem[m['HUELINE']:m['HUELINE'] + 28])) == 1
                first['clear'] = not any(mem[m['SKYFONT'] + const('STRIP_GLYPH') * 8 + i] for i in range(96))
            if mem[m['SKSEG']]:
                x, y = mem[m['SKHI']], mem[m['SKHI'] + 1]; seen.setdefault('sk', set()).add((x, y))
                if 'iced' not in first: first['iced'] = water()
            elif 'sk' in seen and 'track' not in first:
                w1 = water(); first['track'] = 40 < sum(a != b for a, b in zip(w1, first['iced'])) < 200 and not any(any(mem[m['PLAYER%d' % p]:m['PLAYER%d' % p] + 256]) for p in range(4))
            if cur('RISE') == 0 and mem[m['RISECOL']] == 0 and mem[m['RISETOP']] == 56 and all(x > 7 for x in mem[m['DRIPC']:m['DRIPC'] + 6]) and 'sunk' not in first:
                g = m['SKYFONT'] + const('RISE_GLYPH') * 8; first['sunk'] = mem[g:g + 448] == mem[m['RISEBG']:m['RISEBG'] + 448]
        if mem[m['BIRDGO']]:
            b0 = mem[m['BIRDP']]; m.call(m['BIRDS'])
            if b0 == 1:                             # gone: is everything as it was?
                g = const('RAIN_GLYPH'); flights.append(drops() == drops0 and not any(g <= c < g + 14 for c in mem[m['SKYBUF']:m['SKYBUF'] + 80]))
        if mem[m['STARST']] == 1:
            meteors.add(sum(1 for i in (2, 3) if any(bolts(i))))
            if cur('GILD') == 17:
                shines.append(sum(1 for i in range(1, 33) if bolts(1)[i])); golds.append(all(a & b == b for i in range(4) for a, b in zip(sky_(i), logo_[i])))
                loose += any(bolts(0)[i] and not 86 <= bolts(0)[i] <= 122 for i in range(34))
        if mem[m['STARST']] == 2: first['left'] = any(any(bolts(i)) for i in range(4)), mem[m['GILT']]
        if cur('STAR') == 40 and mem[m['GILT']] in (0, 128) and mem[m['LIFECNT']] % 16 == 0:
            on = {(x, y) for y in range(56) for x in range(32) if mem[m['PLAYER%d' % (x // 8)] + LUP + y] >> (7 - x % 8) & 1}
            want_ = {(mem[m['STARX'] + i], mem[m['STARY'] + i] + d) for i in range(40) for d in (0, 1)}
            first.setdefault('stars', []).append((on <= want_, len(on), mem[m['GILT']]))
        if mem[m['STARST']] == 0 and 'stars' in first and 'landed' not in first:
            first['landed'] = f; first['sky'] = not any(any(mem[m['PLAYER%d' % p] + 33:m['PLAYER%d' % p] + 256]) for p in range(4))
        if 'landed' in first and 'at' not in first and mem[m['RIPON']]: first['at'] = mem[m['RIPROW']]
        if f % 8 == 0:
            m.call(m['UPDATERAIN']); m.call(m['SERVESPLASH'])
        now_ = (('strike', mem[m['HITT']] > 0), ('shot', mem[m['SHOTT']] > 0), ('fish', mem[m['FISHT']] + mem[m['FISHT'] + 1] > 0), ('window', mem[m['WINCOL']] > 0),
                ('dawn', mem[m['DAWNAT']] > 0), ('birds', mem[m['BIRDP']] > 0), ('stars', cur('STAR') > 1), ('gold', cur('GILD') == 17), ('falls', mem[m['STARST']] > 1), ('ring', mem[m['RIPON']] > 0), ('snow', cur('SNOW') > 0), ('ice', mem[m['ICEAT']] == 40), ('glow', cur('SKY') > 22), ('skater', mem[m['SKSEG']] > 0), ('risen', cur('RISE') == 56 and mem[m['RISECOL']] == 0))
        for n_, on in now_:
            if on != (dict(story_).get(n_, False) if (story_ := [(a, b) for a, b, _ in story]) else False): story.append((n_, on, f))
        if cur('DAWN') and cur('RISE') == 56 and mem[m['WET']] == 0 and mem[m['GOLDY']] == 56 and mem[m['SHINEP']] > 0 and not any(x < 8 for x in mem[m['DRIPC']:m['DRIPC'] + 6]) and 'fuji' not in first:
            g = m['SKYFONT'] + const('RISE_GLYPH') * 8
            first['fuji'] = all(mem[g + i] == mem[m['RISEBG'] + i] & mem[m['RISEMK'] + i] | mem[m['RISEGO'] + i] for i in range(448))
        if mem[m['LOGOAT']] == H and seen.get('hit_'): first['wiped'] = not any(mem[m['PLAYER0'] + 65 + i] | mem[m['PLAYER1'] + 65 + i] | mem[m['PLAYER2'] + 65 + i] | mem[m['PLAYER3'] + 65 + i] for i in range(71)); del seen['hit_']
        if mem[m['HITT']] == 200: seen['hit_'] = 1
        if f % 400 == 0 and not mem[m['ICEAT']] and (cur('AMP') or mem[m['RIPON']]):    # else it is still
            m.call(m['RENDERWATER']); m.call(m['RENDERWATER']); m.call(m['PLOTOVERWATER']); pictures.add(water()); seen['shots'] = seen.get('shots', 0) + 1
        if f % 200 == 0 and cur('RAIN') == 0 and not mem[m['DAWNAT']]:
            s, o = m['SKYBUF'], m['SKYMAP']
            if not any(mem[m['FALLACT'] + i] for i in range(const('FALL_MAX'))):
                sky_bad += mem[s:s + 360] != mem[o:o + 360]
    ro = [f for a, b, f in story if a == 'ring']; rings = [b - a for a, b in zip(ro[::2], ro[1::2])]
    check(all(max(seen[k]) <= LIMIT[k] for k in LIMIT), 'parameters stay in range while running')
    check(seen['SKY'] == set(range(25)), 'the sky goes through all twenty-five steps')
    check(not jumps, 'and never by more than one shade, a few scanlines at a time (%d steps)' % steps
          )
    check(not shades, 'the shades themselves change one step at a time (%d jumps)' % shades)
    check(not lens, 'the interrupts set every scanline that needs it (%d)' % lens)
    check(not bands, 'the sky gets brighter towards the horizon, always (%d frames)' % bands)
    check(min(seen['MOON']) == 34 and min(seen['LOGO']) == 14 and 67 in seen['LOGO'], 'moon and Fuji rise to their places')
    check(lit > 40 and kern > 500, 'bolts are visible (%d frames), climax runs (%d)' % (lit, kern))
    check(len(pictures) == seen['shots'], 'the water never shows the same picture twice')
    print('       ' + ', '.join('%s %s %d' % (a, 'on' if b else 'off', f) for a, b, f in story if a != 'ring') + ', %d rings' % len(rings))
    order = [a + ('+' if b else '-') for a, b, _ in story]
    want = ['window+', 'shot+', 'window-', 'strike+', 'strike-', 'window+', 'fish+', 'dawn+', 'window-', 'risen+', 'birds+', 'birds-', 'fish+', 'fish-', 'birds+', 'snow+', 'birds-', 'window+', 'ice+', 'snow-', 'glow+', 'skater+', 'skater-', 'window-', 'ice-', 'risen-', 'dawn-', 'window+', 'window-', 'stars+', 'gold+', 'gold-', 'stars-', 'falls+', 'ring+', 'falls-']
    it = iter(order); check(all(w in it for w in want), 'window, strike, dawn and the rest come in the order of the story')
    check(first.get('wiped') is True, 'nothing is left of the Fuji after the strike')
    check(first.get('fuji') is True, 'by day it is whole again, all gold, and drops and gleam leave no trace')
    check(bytes(mem[m['SKYBUF']:m['SKYBUF'] + 360]) == skymap0 or any(mem[m['FALLACT'] + i] for i in range(20)), 'the stars are back')
    check(first.get('ice') is True, 'the frozen lake is pale all over and stays as it is')
    check(first.get('thaw') is True, 'and is all water again when it has thawed')
    check(first.get('calm') is True and first.get('clear') is True, 'under the northern glow no snowflake is left, and the ice is of one colour')
    sk = seen['sk']; check(first.get('track') is True and all(48 <= x <= 212 and 136 <= y <= 224 - 26 for x, y in sk), 'the skater stays on the lake (%d..%d, %d..%d), and leaves only her track' % (min(x for x, _ in sk), max(x for x, _ in sk), min(y for _, y in sk), max(y for _, y in sk)))
    check(first.get('sunk') is True, 'the Fuji of ice sinks without a trace')
    check(flights == [True, True], 'the birds pass twice and leave the drops and the sky as they were')
    check(all(a for a, _, _ in first['stars']) and all(max(n for _, n, g in first['stars'] if g == k) > 60 for k in (0, 128)), 'the constellation has the shape of the Fuji, before the gold and after (%d looks)' % len(first['stars']))
    check(all(golds[-120:]) and len(golds) > 200, 'one that falls on it turns it to gold, every pixel (%d of %d frames)' % (sum(golds), len(golds)))
    check(meteors == {0, 1} and max(shines) > 1 and not loose, 'diamonds flare up on it, %d at a time, and shooting stars pass' % max(shines))
    check(first['left'] == (False, 128), 'and nothing of that is left when the last star falls')
    check(first['sky'] and first['at'] == 18, 'its last star falls into the lake and leaves a ring, and nothing in the sky')
    check(max(rings) < 400, 'every ring comes to an end (%d frames at most)' % max(rings))
    check(sky_bad == 0, 'rain leaves no trace in the sky')
    check(mem[m['DIRTIME']] < 3 and cur('SKY') == 8, 'and it starts again')
    check(high < 5000, 'longest vertical blank: %d instructions' % high)

    # --- the music: what the player sends to POKEY, against the score ---
    hz = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}
    f = lambda n: 440 * 2 ** ((hz[n[0]] + ('#' in n) + 12 * (int(n[-1]) + 1) - 69) / 12)
    near = lambda a, b: abs(a / b - 1) < .008
    mem[m['PCUR'] + P['MUSIC']] = 0; mem[m['RUMBLECNT']] = mem[m['CH2VOL']] = 0; m.call(m['MUSICTICK'])
    mem[m['PCUR'] + P['MUSIC']] = 1
    log = []
    for _ in range(9 * 192):
        m.call(m['MUSICTICK'])
        log.append((63337 / 2 / (mem[0xD200] + 1), 1773447 / 2 / (mem[0xD204] + 256 * mem[0xD206] + 7),
                    63337 / 2 / (mem[0xD202] + 1), mem[0xD203] & 15))
    at = lambda bar, beat, frame=2: log[(bar - 1) * 192 + (beat - 1) * 48 + frame]
    ok = all(near(at(1, 1, 16 * i + 2)[0], f(n)) for i, n in enumerate(('G#3', 'C#4', 'E4')))
    ok &= all(near(at(4, 1, 16 * i + 2)[0], f(n)) for i, n in enumerate(('G#3', 'B#3', 'F#4')))
    ok &= all(near(at(b, h)[1], f(n)) for b, h, n in ((1, 1, 'C#2'), (2, 1, 'B1'), (3, 3, 'F#1'), (4, 1, 'G#1'), (9, 1, 'E2')))
    ok &= all(near(at(b, h, o)[2], f(n)) for b, h, o, n in ((5, 4, 2, 'G#4'), (6, 1, 2, 'G#4'), (7, 3, 2, 'A4'), (8, 4, 2, 'B4'), (9, 1, 2, 'E4')))
    ok &= 4 < at(5, 4, 5)[3] < 8
    check(ok, 'the music plays the notes of the score, on time')
    ok = near(at(1, 1)[2], f('C#3')) and near(at(2, 1)[2], f('B2'))
    ok &= all(near(at(b, h, o)[2], f(n)) for b, h, o, n in ((1, 3, 18, 'G#3'), (1, 3, 34, 'C#4'), (1, 4, 2, 'E4'), (3, 4, 34, 'D4')))
    ok &= all(l[3] for l in log[:4 * 192])
    check(ok, 'before the tune the second voice plays octave and pedal, without a gap')
    mem[m['PCUR'] + P['MUSIC']] = 4; log = []
    for _ in range(30 * 96):
        m.call(m['MUSICTICK'])
        log.append((63337 / 2 / (mem[0xD200] + 1), 1773447 / 2 / (mem[0xD204] + 256 * mem[0xD206] + 7), 63337 / 2 / (mem[0xD202] + 1), mem[0xD203] & 15))
    at = lambda bar, eighth: log[(bar - 1) * 96 + eighth * 16 + 2]
    tune = [(3, 0, 'G#4'), (3, 3, 'E4'), (3, 5, 'B4'), (4, 5, 'B3'), (5, 3, 'B4'), (6, 0, 'A4'), (6, 5, 'F#4'), (9, 2, 'C#4'), (9, 3, 'D#4'), (10, 1, 'E4'), (11, 0, 'G#4'), (18, 1, 'E4'), (26, 1, 'E4')]
    ok = all(near(at(b, e)[2], f(n)) for b, e, n in tune) and near(at(3, 0)[1], f('E2')) and near(at(6, 1)[1], f('B1')) and near(at(1, 2)[0], f('B3'))
    check(ok, "the shepherds' song too")
    check(not any(l[3] for l in log[-60:]) and mem[0xD201] & 15 == 0, 'and nothing sounds after its end')
    mem[m['PCUR'] + P['MUSIC']] = 0; m.call(m['MUSICTICK']); mem[m['PCUR'] + P['MUSIC']] = 5; log = []
    for _ in range(115 * 32):
        m.call(m['MUSICTICK'])
        log.append((63337 / 2 / (mem[0xD200] + 1), 1773447 / 2 / (mem[0xD204] + 256 * mem[0xD206] + 7), 63337 / 2 / (mem[0xD202] + 1), mem[0xD203] & 15))
    at = lambda bar, six: log[(bar - 1) * 240 + six * 15 + 2]         # E flat -> C, bar and sixteenth of the solo
    tune = [(1, 0, 'C4'), (1, 2, 'G4'), (1, 3, 'F4'), (1, 8, 'D4'), (1, 10, 'G3'), (2, 0, 'F4'), (3, 4, 'G4'), (3, 7, 'B4'), (5, 0, 'B3'), (6, 8, 'F#4'), (9, 0, 'F4'), (13, 0, 'E4'), (14, 0, 'C4')]
    near = lambda a, b: abs(a / b - 1) < .011      # C major with pure intervals, up to 17 cents from a piano's
    ok = all(near(at(b, x)[2], f(n)) for b, x, n in tune)
    ok &= all(near(at(1, i)[0], f(n)) for i, n in enumerate('G3 C4 E4 C4 G3 C4 E4 G3 G3 B3 D4 B3'.split()))
    ok &= near(at(1, 0)[1], f('C2')) and near(at(1, 8)[1], f('G1')) and near(at(3, 8)[1], f('A1'))
    check(ok, "and Vivaldi's Largo"); check(not any(l[3] for l in log[-20:]) and mem[0xD201] & 15 == 0, 'which dies away as well')
    beat = 0                                        # octaves and C-G, F-C, G-D, E-B must be exact, or they beat
    for l in log:
        for a, b in ((l[0], l[1]), (l[2], l[1]), (l[2], l[0])):
            for r in (1, 2, 4, 8, 1.5, 3, 6):
                if 1e-4 < abs(a / b / r - 1) < .012 and not (r in (1.5, 3, 6) and min(abs(b / f('D%d' % o) - 1) for o in (1, 2, 3, 4)) < .011): beat += 1
    check(beat == 0, 'with octaves and fifths that do not beat')
    mem[m['PCUR'] + P['MUSIC']] = 0; m.call(m['MUSICTICK']); mem[m['PCUR'] + P['MUSIC']] = 6; log = []
    for _ in range(35 * 32):                        # that long the script gives it
        m.call(m['MUSICTICK'])
        log.append((63337 / 2 / (mem[0xD200] + 1), 1773447 / 2 / (mem[0xD204] + 256 * mem[0xD206] + 7), 63337 / 2 / (mem[0xD202] + 1), mem[0xD203] & 15))
    at = lambda bar, eighth: log[(bar - 1) * 120 + eighth * 20 + 2]
    ok = near(at(1, 0)[2], f('G#4')) and near(at(1, 0)[1], f('E2')) and near(at(4, 2)[1], f('E2')) and near(at(4, 2)[2], f('E4'))
    check(ok and not any(l[3] for l in log[-60:]) and mem[0xD201] & 15 == 0, 'the end comes home to E, and is silent before the script says so')
    mem[m['PCUR'] + P['MUSIC']] = 3; log = []; hits = []
    for t in range(12 * 128):
        m.call(m['MUSICTICK'])
        if mem[m['STRIKENOW']]: hits.append(t); mem[m['STRIKENOW']] = 0
        log.append((63337 / 2 / (mem[0xD202] + 1), 1773447 / 2 / (mem[0xD204] + 256 * mem[0xD206] + 7), mem[0xD203] & 15))
    at = lambda bar, step, frame=3: log[(bar - 1) * 128 + step * 8 + frame]
    near = lambda a, b: abs(a / b - 1) < .011
    ok = all(near(at(b, st)[0], f(n)) for b, st, n in ((1, 2, 'C#3'), (1, 15, 'E4'), (2, 8, 'E4'), (2, 13, 'G#4'), (4, 13, 'G#4'),
             (6, 4, 'F4'), (7, 13, 'F#4'), (9, 3, 'G#4'), (10, 4, 'F#4'), (12, 2, 'G#4'), (12, 4, 'G#3')))
    ok &= all(near(at(b, st)[1], f(n)) for b, st, n in ((1, 0, 'C#2'), (1, 2, 'G#2'), (3, 0, 'B#1'), (5, 4, 'B1'), (7, 0, 'A1'), (9, 9, 'G#1'), (12, 9, 'G#1')))
    ok &= at(1, 0)[2] == 0 and at(2, 13)[2] >= 5 and at(12, 15)[2] < 4 and at(9, 5)[2] < at(9, 4)[2]
    ok &= max(l[0] for l in log) < 450
    check(ok, 'and those of the storm')
    check(128 + 11 * 8 in hits and len(hits) == 10, 'lightning falls on the chords: %d strikes' % len(hits))
    mem[m['PCUR'] + P['MUSIC']] = 0

    # --- the bolts hold together ---
    mem[m['PCUR'] + P['STORM']] = 3
    gaps = out = 0
    N = m['BOLT1'] - m['BOLT0']
    for _ in range(60):
        m.call(m['MAKEBOLTS'])
        for b in range(4):
            p = list(mem[m['BOLT%d' % b]:m['BOLT%d' % b] + N])
            on = [x for x in p if x]
            gaps += any(abs(x - y) > 2 for x, y in zip(on, on[1:])); out += any(not 54 <= x < 200 for x in on)
    check(not gaps and not out, '240 lightning paths: unbroken and on the screen')

    # --- water brightness ---
    lum = []
    for d in (0, 5, 11, 15):
        mem[m['FLASHCNT']] = 0; m.cpu.a = d * 4; m.call(m['BUILDSHADE'])
        m.call(m['RENDERWATER']); m.call(m['RENDERWATER'])
        lum.append(sum((b >> 4) + (b & 15) for b in water()) / 2560)
    check(lum[0] > lum[1] > lum[2] and lum[3] == 0, 'fading darkens the water: %s' % ' '.join('%.1f' % x for x in lum))
    # going there in quarters must end in the same tables as building them
    pages = lambda: bytes(mem[0x3C00:0x4000]) + bytes(mem[m['SATVAL']:m['SATVAL'] + 4])
    good, mean = True, []
    for a, b in ((44, 24), (24, 44), (16, 0)):
        m.cpu.a = b; m.call(m['BUILDSHADE']); want = pages()
        m.cpu.a = a; m.call(m['BUILDSHADE']); mem[m['PCUR'] + P['DIM']] = b
        lv = lambda: sum((x >> 4) + (x & 15) for x in mem[0x3C00:0x4000]) / 1024
        ls = [lv()]
        for _ in range(abs(a - b)): m.call(m['FADESHADE']); ls.append(lv())
        good &= pages() == want; mean += [abs(x - y) for x, y in zip(ls, ls[1:])]
    check(good and max(mean) <= .2501, 'the water fades in quarter shades: at most %.2f' % max(mean))
    print('PASS' if not fails else 'FAIL: %d' % len(fails))
    return bool(fails)


if __name__ == '__main__':
    sys.exit(main(sys.argv[1] if len(sys.argv) > 1 else 'build/gewitter'))
