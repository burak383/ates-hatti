"""Factory theme tiles: the same tile names (and collision codes) as the
outdoor set in karolar.py, drawn as a rusty steel works: deck plates over
girders, machinery walls, steel ramps, grated catwalks, hanging platforms,
toxic coolant, brick walls with furnace windows, blast doors, pipes.

Writes ../../assets/fabrika/tiles.png and tiles.json.
"""
import math
import os
import random

from piksel import hexc
from karolar import T, SURF, Tile, build, rising_lines, falling_lines

C = {
    'k': hexc('110e16'),
    'p0': hexc('e8eef6'), 'p1': hexc('aab4c4'), 'p2': hexc('7a8496'), 'p3': hexc('4e5668'),
    'p4': hexc('30364a'), 'p5': hexc('1c2030'),
    'r0': hexc('f0a060'), 'r1': hexc('c06a34'), 'r2': hexc('8a4422'), 'r3': hexc('5a2a18'),
    'r4': hexc('361a12'), 'r5': hexc('24110c'),
    'y0': hexc('ffd040'), 'y1': hexc('b08010'),
    'g0': hexc('c8f070'), 'g1': hexc('74c040'), 'g2': hexc('3a8a30'), 'g3': hexc('1e4e28'),
    'g4': hexc('0e2c18'),
    'o0': hexc('fff0a0'), 'o1': hexc('ffb040'), 'o2': hexc('e06018'), 'o3': hexc('902810'),
    'b0': hexc('6a3a2e'), 'b1': hexc('523026'), 'b2': hexc('3a201a'), 'b3': hexc('26140f'),
    'red': hexc('ff4a3a'), 'red2': hexc('9a1a1a'), 'grn': hexc('60ff80'),
}


def put_rivet(t, x, y):
    t.set(x, y, C['p1'])
    t.set(x + 1, y + 1, C['p5'])


# --------------------------------------------------------------- pieces ---
def girders(t, y0, seed):
    """Truss work below a deck: dark background, rusty frame and X braces."""
    rnd = random.Random(seed)
    for y in range(y0, T):
        for x in range(T):
            t.set(x, y, C['p5'] if (x + y) % 5 else C['p4'])
    for y in range(y0, T):
        for x in (0, 8):
            t.set(x, y, C['p3'])
            t.set(x + 1, y, C['p2'])
    span = T - y0
    for x in range(T):
        u = (x % 8) / 8.0
        for yy in (y0 + int(u * span), y0 + int((1 - u) * span)):
            if y0 <= yy < T:
                t.set(x, yy, C['p3'])
    if rnd.random() < 0.5:
        t.set(rnd.randint(2, 13), rnd.randint(y0, T - 1), C['o3'])


def deck_band(t, ys, tread_phase=0):
    """A 4 px deck plate whose top row follows ys[x]."""
    for x in range(T):
        top = math.floor(ys[x])
        rows = [C['p0'], C['p1'], C['p2'], C['p3']]
        for d, c in enumerate(rows):
            y = top + d
            if d in (1, 2) and (x + tread_phase + d) % 4 == 0:
                c = C['p0'] if d == 1 else C['p4']
            t.set(x, y, c)
        t.set(x, top + 4, C['k'])


def machinery(t, seed, y0=0, rim=None):
    """Wall of riveted rusty panels, pipes and vents (solid fill)."""
    rnd = random.Random(seed)
    kind = seed % 3
    for y in range(y0, T):
        for x in range(T):
            c = C['p4'] if (x * 3 + y * 7 + seed) % 11 else C['p3']
            t.set(x, y, c)
    # panel frame
    for i in range(T):
        if y0 <= 0:
            t.set(i, 0, C['p3'])
        t.set(i, T - 1, C['p5'])
        if i >= y0:
            t.set(0, i, C['p3'])
            t.set(T - 1, i, C['p5'])
    for (x, y) in ((2, 2), (12, 2), (2, 12), (12, 12)):
        if y >= y0:
            put_rivet(t, x, y)
    if kind == 1:   # vent slits
        for y in range(max(y0, 5), 11, 2):
            for x in range(4, 12):
                t.set(x, y, C['p5'])
    elif kind == 2:  # vertical pipe with flange
        for y in range(max(y0, 0), T):
            t.set(6, y, C['r2'])
            t.set(7, y, C['r1'])
            t.set(8, y, C['r3'])
        if 7 >= y0:
            for x in range(5, 10):
                t.set(x, 7, C['p1'])
                t.set(x, 8, C['p4'])
    # rust streaks
    for _ in range(2):
        x = rnd.randint(2, 13)
        for y in range(max(y0, rnd.randint(0, 8)), min(T, rnd.randint(9, 16))):
            if rnd.random() < 0.7:
                t.set(x, y, C['r2'])
    if rim == 'l':
        for y in range(y0, T):
            t.set(0, y, C['k'])
            t.set(1, y, C['p4'])
    if rim == 'r':
        for y in range(y0, T):
            t.set(T - 1, y, C['k'])
            t.set(T - 2, y, C['p4'])


# ------------------------------------------------------------ tile makers -
def floor_top(seed, rim=None):
    t = Tile()
    girders(t, SURF + 5, seed)
    deck_band(t, [SURF] * T, seed)
    for x in (3, 11):
        put_rivet(t, x + (seed % 2), SURF + 2)
    if rim:
        xs = range(0, 2) if rim == 'l' else range(T - 2, T)
        for x in xs:
            for y in range(SURF, T):
                t.set(x, y, C['k'] if x in (0, T - 1) else C['p3'])
    return t


def fill(seed, rim=None):
    t = Tile()
    machinery(t, seed, 0, rim)
    return t


def ramp(line, seed):
    t = Tile()
    ys = [line(x) for x in range(T)]
    tmp = Tile()
    machinery(tmp, seed)
    for x in range(T):
        for y in range(max(0, math.floor(ys[x]) + 5), T):
            t.px[x, y] = tmp.px[x, y]
    deck_band(t, ys, seed)
    return t


def ramp_cap(line_below, seed):
    t = Tile()
    deck_band(t, [line_below(x) + T for x in range(T)], seed)
    return t


def catwalk(part):
    """Grated catwalk (floating platform, code 1)."""
    t = Tile()
    for x in range(T):
        t.set(x, SURF, C['y0'] if (x // 2) % 2 == 0 else C['k'])
        t.set(x, SURF + 1, C['p1'])
        t.set(x, SURF + 2, C['p3'] if x % 2 else C['k'])
        t.set(x, SURF + 3, C['p2'])
        t.set(x, SURF + 4, C['k'])
    for x in range(T):            # bracing under the walkway
        y = SURF + 5 + abs((x % 8) - 4) // 2
        t.set(x, y, C['p4'])
    if part in ('l', 'r'):
        x0 = 1 if part == 'l' else T - 3
        for y in range(SURF, T):
            t.set(x0, y, C['p3'])
            t.set(x0 + 1, y, C['p4'])
    return t


def hanging(part, seed):
    """Platform hanging on chains (floating, code 1)."""
    t = Tile()
    for x in range(T):
        for d, c in enumerate((C['r0'], C['r1'], C['r1'], C['r2'], C['r3'])):
            t.set(x, SURF + d, c)
        t.set(x, SURF + 5, C['k'])
    for x in range(1, T, 5):
        put_rivet(t, x, SURF + 2)
    chains = {'l': [3], 'm': [], 'r': [12]}[part]
    for cx in chains:
        for y in range(0, SURF):
            t.set(cx, y, C['p2'] if y % 2 == 0 else C['p4'])
            if y % 2:
                t.set(cx - 1, y, C['p3'])
                t.set(cx + 1, y, C['p3'])
    if part == 'l':
        for y in range(SURF, SURF + 5):
            t.set(0, y, C['k'])
    if part == 'r':
        for y in range(SURF, SURF + 5):
            t.set(T - 1, y, C['k'])
    return t


def coolant_top(frame):
    t = Tile()
    for y in range(T):
        for x in range(T):
            c = C['g2'] if y < 3 else C['g3']
            if y >= 8:
                c = C['g4'] if (x + y) % 3 == 0 else C['g3']
            t.set(x, y, c)
    for x in range(T):
        wave = math.sin((x + frame * 4) * math.pi / 8)
        top = 0 if wave > 0.3 else 1
        for y in range(top):
            t.px[x, y] = (0, 0, 0, 0)
        t.set(x, top, C['g0'] if wave > 0.7 else C['g1'])
        t.set(x, top + 1, C['g1'])
    rnd = random.Random(frame)
    for i in range(3):   # bubbles rising
        bx = (3 + i * 5 + frame) % 14 + 1
        by = 12 - ((frame * 3 + i * 4) % 10)
        t.set(bx, by, C['g0'])
        t.set(bx + 1, by, C['g1'])
    return t


def coolant_deep(seed):
    rnd = random.Random(seed)
    t = Tile()
    for y in range(T):
        for x in range(T):
            t.set(x, y, C['g4'] if rnd.random() < 0.3 else C['g3'])
    return t


def heavy_deck(seed, rim=None):
    """Blue steel deck with a hazard edge ('%' tiles)."""
    t = Tile()
    t.fill(C['p4'], 0, SURF, T - 1, T - 1)
    for x in range(T):
        t.set(x, SURF, C['p1'])
        for y in range(SURF + 1, SURF + 4):
            t.set(x, y, C['y0'] if ((x + y) // 2) % 2 == 0 else C['k'])
        t.set(x, SURF + 4, C['p2'])
        t.set(x, T - 1, C['p5'])
    for x in (2, 13):
        put_rivet(t, x, SURF + 7)
    if rim:
        x = 0 if rim == 'l' else T - 1
        for y in range(SURF, T):
            t.set(x, y, C['k'])
    return t


def heavy_block(seed):
    t = Tile()
    t.fill(C['p4'])
    for i in range(T):
        t.set(i, 0, C['p3'])
        t.set(0, i, C['p3'])
        t.set(i, T - 1, C['p5'])
        t.set(T - 1, i, C['p5'])
    for x in range(3, 13):
        t.set(x, 7, C['p5'])
        t.set(x, 8, C['p3'])
    for (x, y) in ((2, 2), (12, 2), (2, 12), (12, 12)):
        put_rivet(t, x, y)
    return t


def container(part):
    """2x2 red cargo container (solid), 32 px tall from the surface row; its
    last 6 rows are the extra tile 'xl' / 'xr' over the floor cell below."""
    t = Tile()
    col, row = part[1], part[0]
    bot = SURF + 31
    for y in range(T):
        for x in range(T):
            gx = x + (0 if col == 'l' else T)
            gy = y + {'t': 0, 'b': T, 'x': 2 * T}[row]
            if gy < SURF or gy > bot:
                continue
            c = C['r1'] if gx % 3 else C['r2']        # corrugation
            if gx in (0, 31) or gy in (SURF, bot):
                c = C['k'] if gy == bot or gx == 31 else C['r3']
            elif gy in (SURF + 1, bot - 1) or gx in (1, 30):
                c = C['r3']
            if 12 <= gx <= 19 and 18 <= gy <= 25:     # stencil plate
                c = C['y0'] if not (gx in (15, 16) and gy in (19, 20, 21, 22, 24)) else C['k']
            t.set(x, y, c)
    return t


def brick(kind, seed):
    rnd = random.Random(seed)
    t = Tile()
    for y in range(T):
        for x in range(T):
            row = y // 4
            off = 4 if row % 2 else 0
            mortar = y % 4 == 3 or (x + off) % 8 == 7
            c = C['b3'] if mortar else (C['b1'] if rnd.random() < 0.7 else C['b2'])
            t.set(x, y, c)
    if kind == 'window':
        t.fill(C['k'], 2, 2, 13, 11)
        for x in range(3, 13):
            for y in range(3, 11):
                hot = 1 - abs(x - 7.5) / 6
                t.set(x, y, C['o0'] if hot > 0.75 and y > 5 else C['o1'] if hot > 0.4 else C['o2'])
        for x in (5, 8, 11):
            for y in range(3, 11):
                t.set(x, y, C['k'])
    if kind == 'vent':
        t.fill(C['p5'], 2, 2, 13, 13)
        cx, cy = 7.5, 7.5
        for y in range(2, 14):
            for x in range(2, 14):
                a = math.atan2(y - cy, x - cx)
                r = math.hypot(x - cx, y - cy)
                if r < 5.5 and (int((a + math.pi) / (math.pi / 3)) % 2 == 0):
                    t.set(x, y, C['p3'])
        t.set(7, 7, C['p1'])
        t.set(8, 8, C['p1'])
    if kind == 'stripe':
        for x in range(T):
            for y in range(6, 10):
                t.set(x, y, C['y1'] if ((x + y) // 2) % 2 == 0 else C['k'])
    if kind == 'top':      # I-beam
        for x in range(T):
            t.set(x, 0, C['p2'])
            t.set(x, 1, C['p3'])
            t.set(x, 2, C['p4'])
            t.set(x, 3, C['p3'])
            t.set(x, 4, C['p5'])
        for x in range(1, T, 4):
            put_rivet(t, x, 1)
    if kind == 'pipe':
        for x in range(T):
            t.set(x, 6, C['r0'])
            t.set(x, 7, C['r1'])
            t.set(x, 8, C['r2'])
            t.set(x, 9, C['r3'])
        for y in range(3, 13):             # valve wheel
            t.set(7, y, C['red2'])
        for x in range(4, 11):
            t.set(x, 3, C['red'])
    return t


def blast_door(part):
    t = Tile()
    col, row = part[1], part[0]
    for y in range(T):
        for x in range(T):
            gx = x + (0 if col == 'l' else T)
            gy = y + {'t': 0, 'm': T, 'b': 2 * T}[row]
            c = C['b2']
            if 2 <= gx <= 29 and 3 <= gy:
                c = C['p3'] if (gy - 3) % 5 else C['p5']      # shutter slats
                if gx in (2, 3, 28, 29):
                    c = C['y0'] if ((gy // 3) % 2 == 0) else C['k']
                if gy == 3:
                    c = C['p1']
            if gy in (0, 1) and 12 <= gx <= 19:
                c = C['red'] if gx in (14, 15, 16, 17) else C['p4']
            t.set(x, y, c)
    return t


# ------------------------------------------------------------- decoration -
def pipes(seed):
    t = Tile()
    for i, (x0, h) in enumerate(((2, 11), (7, 14), (11, 8))):
        for y in range(T - h, T):
            t.set(x0, y, C['p2'])
            t.set(x0 + 1, y, C['p1'])
            t.set(x0 + 2, y, C['p3'])
        for x in range(x0 - 1, x0 + 4):
            t.set(x, T - h, C['p4'])
    for x in range(6, 12):
        t.set(x, 4, C['red'])
    t.set(8, 5, C['red2'])
    return t


def panel(seed):
    t = Tile()
    t.fill(C['p4'], 2, 4, 13, 15)
    t.fill(C['p3'], 3, 5, 12, 14)
    for cx in (5, 10):
        for y in range(6, 10):
            for x in range(cx - 2, cx + 2):
                if (x - cx + 0.5) ** 2 + (y - 7.5) ** 2 < 4:
                    t.set(x, y, C['o0'])
        t.set(cx, 7, C['k'])
    t.set(4, 12, C['grn'])
    t.set(7, 12, C['red'])
    t.set(10, 12, C['y0'])
    return t


def scrap(seed):
    rnd = random.Random(seed)
    t = Tile()
    for y in range(7, T):
        for x in range(T):
            dx = (x - 7.5) / 7.5
            dy = (y - 15) / 8.0
            if dx * dx + dy * dy < 1 + rnd.uniform(-0.15, 0.15):
                t.set(x, y, rnd.choice((C['r2'], C['r3'], C['p3'], C['p4'], C['r1'])))
    return t


def gear(seed):
    t = Tile()
    cx, cy = 7.5, 10.5
    for y in range(4, T):
        for x in range(T):
            a = math.atan2(y - cy, x - cx)
            r = math.hypot(x - cx, y - cy)
            tooth = 5.8 + (1.3 if int((a + math.pi) / (math.pi / 5)) % 2 == 0 else 0)
            if r < tooth:
                c = C['p2'] if r > 3 else C['p4']
                if r < 1.5:
                    c = C['k']
                t.set(x, y, c)
    return t


def warning_sign(part):
    t = Tile()
    if part == 'top':
        for y in range(3, 13):
            half = (y - 3) * 7 // 10
            for x in range(8 - half - 1, 8 + half + 1):
                t.set(x, y, C['k'] if y == 12 or x in (8 - half - 1, 8 + half) else C['y0'])
        for y in range(6, 10):
            t.set(7, y, C['k'])
            t.set(8, y, C['k'])
        t.set(7, 11, C['k'])
        t.set(8, 11, C['k'])
        t.fill(C['p3'], 7, 13, 8, 15)
    else:
        t.fill(C['p3'], 7, 0, 8, 15)
        t.fill(C['p4'], 8, 0, 8, 15)
    return t


def beacon(part):
    t = Tile()
    if part == 'top':
        for y in range(6, 11):
            for x in range(5, 11):
                if (x - 7.5) ** 2 + (y - 10) ** 2 < 10:
                    t.set(x, y, C['red'] if x < 8 else C['red2'])
        t.set(6, 7, C['o0'])
        t.fill(C['p3'], 4, 11, 11, 12)
        t.fill(C['p2'], 7, 13, 8, 15)
    else:
        t.fill(C['p2'], 7, 0, 8, 12)
        t.fill(C['p4'], 5, 13, 10, 15)
    return t


def railing(seed):
    t = Tile()
    for x in (1, 14):
        t.fill(C['y0'], x, 4, x, 15)
        t.set(x, 15, C['y1'])
    for y in (4, 9):
        for x in range(T):
            t.set(x, y, C['y0'])
            t.set(x, y + 1, C['y1'])
    return t


def toxic_barrel(part):
    t = Tile()
    for y in range(4, T):
        for x in range(3, 13):
            c = C['g2'] if x < 10 else C['g3']
            if x in (3, 4):
                c = C['g1']
            if y in (6, 11):
                c = C['p3']
            t.set(x, y, c)
    t.fill(C['p4'], 3, 4, 12, 4)
    t.fill(C['y0'], 6, 8, 9, 9)
    t.set(7, 8, C['k'])
    return t


def stack(part, seed):
    """Two-tile smokestack pipe."""
    t = Tile()
    for y in range(T):
        for x in range(5, 11):
            c = C['r1'] if x < 8 else C['r2']
            if x == 5:
                c = C['r0']
            if x == 10:
                c = C['r3']
            if part == 'bot' and y % 6 == 0:
                c = C['p3']
            t.set(x, y, c)
    if part == 'top':
        t.fill(C['p4'], 4, 2, 11, 3)
        t.fill(C['k'], 6, 2, 9, 2)
        for i, (x, y) in enumerate(((7, 0), (8, 1), (9, 0))):
            t.set(x, y, C['p2'])
        for y in range(0, 2):
            t.set(x, y, (0, 0, 0))
        for y in range(0, 2):
            for x in range(T):
                if t.get(x, y) == (0, 0, 0, 255):
                    t.px[x, y] = (0, 0, 0, 0)
    return t


# ------------------------------------------------------------------ list --
def tiles():
    l8, l6 = rising_lines()
    l11, l9 = falling_lines()
    out = []
    out += [('ot_a', floor_top(1), 2), ('ot_b', floor_top(2), 2), ('ot_c', floor_top(3), 2),
            ('ot_sol', floor_top(4, 'l'), 2), ('ot_sag', floor_top(5, 'r'), 2),
            ('toprak_a', fill(6), 2), ('toprak_b', fill(7), 2), ('toprak_c', fill(8), 2),
            ('toprak_sol', fill(9, 'l'), 2), ('toprak_sag', fill(10, 'r'), 2)]
    out += [('rampa_yukari_8', ramp(l8, 11), 8), ('rampa_yukari_6', ramp(l6, 12), 6),
            ('rampa_yukari_7', fill(13), 7), ('rampa_yukari_ust', ramp_cap(l6, 14), 0),
            ('rampa_asagi_11', ramp(l11, 15), 11), ('rampa_asagi_9', ramp(l9, 16), 9),
            ('rampa_asagi_10', fill(17), 10), ('rampa_asagi_ust', ramp_cap(l9, 18), 0)]
    out += [('kopru_sol', catwalk('l'), 1), ('kopru', catwalk('m'), 1), ('kopru_sag', catwalk('r'), 1),
            ('kaya_sol', hanging('l', 21), 1), ('kaya', hanging('m', 22), 1), ('kaya_sag', hanging('r', 23), 1)]
    out += [('su', [coolant_top(i) for i in range(4)], 4), ('su_derin', coolant_deep(30), 2)]
    out += [('metal_ust', heavy_deck(40), 2), ('metal_ust_sol', heavy_deck(41, 'l'), 2),
            ('metal_ust_sag', heavy_deck(42, 'r'), 2), ('metal_blok', heavy_block(43), 2)]
    out += [('sandik_us', container('tl'), 2), ('sandik_ss', container('tr'), 2),
            ('sandik_as', container('bl'), 2), ('sandik_sa', container('br'), 2)]
    out += [('duvar', brick('plain', 50), 0), ('duvar_pencere', brick('window', 51), 0),
            ('duvar_izgara', brick('vent', 52), 0), ('duvar_serit', brick('stripe', 53), 0),
            ('duvar_ust', brick('top', 54), 0), ('duvar_boru', brick('pipe', 55), 0)]
    out += [('kapi_' + p, blast_door(p), 0) for p in ('tl', 'tr', 'ml', 'mr', 'bl', 'br')]
    out += [('cali_a', pipes(60), 0), ('cali_b', panel(61), 0), ('cali_c', scrap(63), 0),
            ('tas', gear(62), 0), ('tabela_ust', warning_sign('top'), 0), ('tabela_alt', warning_sign('bot'), 0),
            ('lamba_ust', beacon('top'), 0), ('lamba_alt', beacon('bot'), 0), ('cit', railing(64), 0),
            ('varil', toxic_barrel(0), 0), ('cam_ust', stack('top', 65), 0), ('cam_alt', stack('bot', 66), 0)]
    out += [('sandik_alt_sol', container('xl'), 0), ('sandik_alt_sag', container('xr'), 0)]
    return out


if __name__ == '__main__':
    from PIL import Image
    here = os.path.dirname(os.path.abspath(__file__))
    out = os.path.join(here, '../../assets/fabrika')
    os.makedirs(out, exist_ok=True)
    a, idx = build(os.path.join(out, 'tiles.png'), os.path.join(out, 'tiles.json'), tiles())
    bg = Image.new('RGBA', a.size, (40, 30, 34, 255))
    bg.alpha_composite(a)
    bg.resize((a.size[0] * 4, a.size[1] * 4), Image.NEAREST).save(
        '/tmp/claude-0/-home-claude/8bde4b43-c482-52a6-8885-4cf5aa82d887/scratchpad/tiles_fab.png')
    print(len(idx), a.size)
