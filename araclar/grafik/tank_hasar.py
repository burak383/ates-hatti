"""Damaged pictures of the level 1 boss "Zehir Tankı" (v1.6).

The tank's three weapons can be shot to pieces one by one: the cannon (t),
the two poison-gas tanks on its back (g) and the pilot's hatch (p). For every
combination of broken weapons this writes a copy of the tank's animation
strips (CraftPix art in assets/craftpix/tank) with those parts wrecked:

    t  the barrel is blown off: a short torn stub with glowing edges remains
    g  the gas tanks are burnt black with two holes punched in them
    p  the hatch is burnt shut (the pilot is gone)

into assets/craftpix/tank/hasar_<letters>/<Strip>.png (letters in the order
t, g, p). The game (game/enemies/boss_tank.gd) switches to the folder that
matches what is broken. Strips the tank no longer uses are skipped: the
raised barrel (Idle2, Idle3) once the cannon is gone, the pilot's strips
(MoveOut, Special, MoveIn) once the pilot is gone.

    python3 tank_hasar.py
"""
import os
from itertools import combinations

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
TANK = os.path.join(HERE, '..', '..', 'assets', 'craftpix', 'tank')
F = 96
PILOT_STRIPS = ('MoveOut', 'Special', 'MoveIn')

# burnt metal by brightness (dark -> light)
CHAR = [(16, 12, 16), (38, 30, 32), (60, 50, 48), (84, 70, 64), (108, 92, 82)]
EMBER = [(255, 214, 120), (255, 140, 50), (196, 64, 28), (96, 28, 22)]


def green(p):
    r, g, b, a = p
    return a > 0 and g > r + 20 and g >= b


def lum(p):
    return (0.3 * p[0] + 0.59 * p[1] + 0.11 * p[2]) / 255.0


def charred(p):
    v = lum(p)
    if v < 0.12:
        return p                       # outline stays
    i = 0 if v < 0.2 else 1 if v < 0.34 else 2 if v < 0.5 else 3 if v < 0.68 else 4
    return CHAR[i] + (p[3],)


def barrel_box(px, ox):
    """Bounding box of the barrel (non-green pixels right of the turret)."""
    xs, ys = [], []
    for y in range(F):
        for x in range(71, F):
            p = px[ox + x, y]
            if p[3] and not green(p) and y < 66:
                xs.append(x)
                ys.append(y)
    if not xs:
        return None
    return min(xs), min(ys), max(xs), max(ys)


def bob(px, ox):
    """0 or 1: how far this frame has sunk (the tank bobs while idling)."""
    bb = barrel_box(px, ox)
    return max(0, min(1, bb[3] - 63)) if bb else 0


def break_cannon(px, ox):
    bb = barrel_box(px, ox)
    if bb is None:
        return
    x0, y0, x1, y1 = bb
    # the barrel past a short stub is gone
    jag = [1, 0, 2, 0, 1, 2, 0, 1, 2]
    for k, y in enumerate(range(y0, y1 + 1)):
        end = 72 + jag[k % len(jag)]
        for x in range(end + 1, F):
            p = px[ox + x, y]
            if p[3] and not green(p):
                px[ox + x, y] = (0, 0, 0, 0)
        # a glowing torn edge
        p = px[ox + end, y]
        if p[3]:
            px[ox + end, y] = EMBER[(k * 3 + 1) % 4] + (255,)
    # burnt stub and breech (the barrel seen in the turret's slot)
    for y in range(y0 - 1, y1 + 2):
        for x in range(36, 73):
            p = px[ox + x, y]
            if p[3] and not green(p) and px[ox + x, y][:3] not in [e for e in EMBER]:
                px[ox + x, y] = charred(p)
    # scorch the front of the turret
    for y in range(48, 68):
        for x in range(56, 73):
            p = px[ox + x, y]
            if green(p):
                px[ox + x, y] = (p[0] * 5 // 10, p[1] * 5 // 10, p[2] * 5 // 10, p[3])


def in_gas(x, y):
    return y < 53 or (x < 27 and y < 62)


def hatch(p, x, y):
    return 38 <= x <= 60 and 43 <= y <= 57 and p[0] > p[1] + 40 and p[0] > 140


def break_gas(px, ox, skip=None):
    dy = bob(px, ox)
    for y in range(F):
        for x in range(F):
            if not in_gas(x, y):
                continue
            p = px[ox + x, y]
            if not p[3] or hatch(p, x, y) or (skip and skip(x, y)):
                continue
            px[ox + x, y] = charred(p)
    # two holes blown into the tanks, glowing at the rim
    for hx, hy in ((14, 39), (31, 41)):
        hy += dy
        for yy in range(hy - 1, hy + 3):
            for xx in range(hx - 1, hx + 4):
                if skip and skip(xx, yy):
                    continue
                p = px[ox + xx, yy]
                if not p[3]:
                    continue
                inner = hx <= xx <= hx + 2 and hy <= yy <= hy + 1
                corner = xx in (hx - 1, hx + 3) and yy in (hy - 1, hy + 2)
                if inner:
                    px[ox + xx, yy] = (6, 4, 8, 255)
                elif corner:
                    continue
                elif yy == hy - 1:
                    px[ox + xx, yy] = EMBER[1] + (255,)
                else:
                    px[ox + xx, yy] = EMBER[2] + (255,)
        if not (skip and skip(hx + 1, hy)):
            px[ox + hx + 1, hy] = EMBER[3] + (255,)


def break_hatch(px, ox):
    for y in range(40, 60):
        for x in range(36, 62):
            p = px[ox + x, y]
            if p[3] and hatch(p, x, y):
                px[ox + x, y] = charred(p)
    # one glowing crack across the lid
    for x, y in ((47, 50), (48, 50), (49, 51), (52, 50)):
        p = px[ox + x, y]
        if p[3]:
            px[ox + x, y] = EMBER[2] + (255,)


def pilot_mask(src, ox, idle):
    """Pixels of a pilot frame that differ from the closest idle frame (the
    pilot himself), so burning the gas tanks leaves him alone."""
    sp = src.load()
    ip = idle.load()
    best, best_d = 0, None
    for k in range(idle.width // F):
        d = 0
        for y in range(56, F, 2):
            for x in range(0, F, 2):
                a, b = sp[ox + x, y], ip[k * F + x, y]
                if a != b:
                    d += 1
        if best_d is None or d < best_d:
            best, best_d = k, d
    diff = set()
    for y in range(F):
        for x in range(F):
            a, b = sp[ox + x, y], ip[best * F + x, y]
            if max(abs(a[i] - b[i]) for i in range(4)) > 8:
                diff.add((x, y))
    # grow by one pixel so the pilot's outline is kept too
    grown = set(diff)
    for x, y in diff:
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                grown.add((x + dx, y + dy))
    return lambda x, y: (x, y) in grown


def build():
    idle = Image.open(os.path.join(TANK, 'Idle.png')).convert('RGBA')
    letters = 'tgp'
    made = 0
    for n in range(1, 4):
        for combo in combinations(letters, n):
            mask = ''.join(combo)
            out_dir = os.path.join(TANK, 'hasar_' + mask)
            os.makedirs(out_dir, exist_ok=True)
            strips = ['Idle', 'Drive']
            if 't' not in mask:
                strips += ['Idle2', 'Idle3']
            if 'p' not in mask:
                strips += list(PILOT_STRIPS)
            for s in strips:
                src = Image.open(os.path.join(TANK, s + '.png')).convert('RGBA')
                im = src.copy()
                px = im.load()
                for i in range(im.width // F):
                    ox = i * F
                    skip = pilot_mask(src, ox, idle) if s in PILOT_STRIPS else None
                    if 'g' in mask:
                        break_gas(px, ox, skip)
                    if 't' in mask:
                        break_cannon(px, ox)
                    if 'p' in mask:
                        break_hatch(px, ox)
                im.save(os.path.join(out_dir, s + '.png'))
                made += 1
    print('tank_hasar:', made, 'strips')


if __name__ == '__main__':
    build()
