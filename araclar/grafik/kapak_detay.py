"""v3.6: hand-made detail for the ground's top layer (ot_a/b/c/sol/sag) of
the painted themes (levels 5-20). karolar_v2.cap() (and the stage-2
patterns in asama2_temalar.py) paint the top as a few flat bands; this
pass turns it into pixel art a sprite artist would draw:

  every top   a bumpy, lit upper edge (a highlight line with sheen), a
              shadow the top casts on the soil below it, darker crevices
  yosun       grass blades and tufts at the edge, tiny flowers, roots
  kar         soft drifts, sparkles, icicles under the snow
  kum         wind ripples, pebbles and shells, sand trickling down
  cakil       separate round stones, each lit from the upper left
  panel       bevelled plating: seams, rivets, scratches, glowing lights
  devre       circuit traces with solder dots and blinking LEDs
  kovan       glossy pustules, slime drips with round drops, veins
  yanik       cracks, embers and ash
  islak       puddles with reflections, dripping water
  mercan      little coral branches and anemones
  kristal     crystal shards with facets and a bright tip

karolar_v2.build_theme() calls isle() for each top tile, so running
karolar_v2.py / asama2_temalar.py is enough.
"""
import random

T = 16


def _hex(s):
    s = s.lstrip('#')
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def _mix(a, b, k):
    return tuple(int(round(a[i] + (b[i] - a[i]) * k)) for i in range(3))


def _mul(c, k):
    return tuple(max(0, min(255, int(round(v * k)))) for v in c)


def isle(im, soil, pal, thick, desen, rnd, edge=None):
    im = im.copy()
    px = im.load()
    sp = soil.load()
    r = random.Random(int(rnd.random() * 1e9))
    light, mid, dark, line = [_hex(c) for c in pal]
    shine = _mix(light, (255, 255, 255), 0.45)
    cool = _mix(dark, (40, 40, 90), 0.3)

    def get(x, y):
        return px[x, y][:3] if 0 <= x < T and 0 <= y < T and px[x, y][3] else None

    def put(x, y, c, a=255):
        if 0 <= x < T and 0 <= y < T:
            px[x, y] = tuple(c) + (a,)

    def clear(x, y):
        if 0 <= x < T and 0 <= y < T:
            px[x, y] = (0, 0, 0, 0)

    # where the top is: per column, the first painted row and the end of the
    # painted run (everything that differs from the soil tile)
    top = [T] * T
    bot = [0] * T
    for x in range(T):
        y0 = None
        for y in range(T):
            if px[x, y][3] and px[x, y] != sp[x, y]:
                y0 = y
                break
        if y0 is None:
            continue
        y1 = y0
        while y1 + 1 < T and px[x, y1 + 1] != sp[x, y1 + 1]:
            y1 += 1
        top[x], bot[x] = y0, y1
    cols = [x for x in range(T) if top[x] < T]
    if not cols:
        return im
    edge_cols = set()
    if edge == 'sol':
        edge_cols = {0, 1}
    if edge == 'sag':
        edge_cols = {14, 15}

    # tops that grow things (blades, coral, shards) sit 2 px lower so the
    # growth has room inside the tile
    if desen in ('yosun', 'mercan', 'kristal'):
        for x in cols:
            for y in range(min(T - 1, bot[x] + 2), top[x] + 1, -1):
                if y - 2 >= top[x]:
                    px[x, y] = px[x, y - 2]
            clear(x, top[x])
            clear(x, top[x] + 1)
            top[x] += 2
            bot[x] = min(T - 1, bot[x] + 2)

    organik = desen in ('kar', 'kum', 'kovan', 'yanik', 'cakil')

    # 1. the shadow the top throws on the soil under it (2 rows, the second
    #    one dithered) - gives the top thickness
    for x in cols:
        for k, yy in enumerate((bot[x] + 1, bot[x] + 2)):
            if yy < T and px[x, yy][3] and px[x, yy] == sp[x, yy]:
                if k == 0 or (x + yy) % 2 == 0:
                    put(x, yy, _mix(_mul(px[x, yy][:3], 0.62), cool, 0.25))

    # 2. a bumpy upper edge: shallow dips (1 px) in short runs
    if organik:
        x = r.randrange(3)
        while x < T:
            n = r.randint(1, 3)
            if r.random() < 0.45:
                for k in range(n):
                    xx = x + k
                    if xx < T and xx not in edge_cols and top[xx] < T and bot[xx] - top[xx] >= 2:
                        clear(xx, top[xx])
                        top[xx] += 1
            x += n + r.randint(1, 3)

    # 3. the lit edge: the top pixel of every column bright, a sheen on
    #    short stretches, the row under it a touch lighter (dithered)
    for x in cols:
        y = top[x]
        put(x, y, light)
        if y + 1 <= bot[x] and (x % 2 == 0 or r.random() < 0.3):
            put(x, y + 1, _mix(get(x, y + 1) or mid, light, 0.5))
    x = r.randrange(4)
    while x < T:
        n = r.randint(2, 4)
        for k in range(n):
            if x + k < T and top[x + k] < T:
                put(x + k, top[x + k], shine)
        x += n + r.randint(4, 8)
    # crevices: a dark pixel at the bottom of each dip
    for x in cols:
        if 0 < x < T - 1 and top[x] > top[x - 1] and top[x] > top[x + 1] and top[x] + 1 <= bot[x]:
            put(x, top[x] + 1, mid)

    # 4. the pattern's own detail
    if desen == 'yosun':
        # grass blades rising from the top edge (inside the tile: the top
        # rows were left free by the dips) and tufts
        for x in cols:
            if x in edge_cols:
                continue
            if r.random() < 0.38:
                h = r.randint(1, 3)
                base = top[x]
                for k in range(1, h + 1):
                    yy = base - k
                    if yy < 0:
                        break
                    put(x, yy, light if k == h else mid)
                if base - h >= 0 and r.random() < 0.08:          # a flower
                    put(x, base - h, r.choice([(255, 240, 120), (255, 255, 255), (255, 150, 200)]))
        # blades sticking out of the mat (darker), roots hanging below
        for x in cols:
            if r.random() < 0.25 and top[x] + 2 <= bot[x]:
                put(x, top[x] + 2, dark)
            if r.random() < 0.12:
                L = r.randint(2, 4)
                for k in range(1, L + 1):
                    yy = bot[x] + k
                    if yy < T:
                        put(x, yy, line if k < L else dark)
    elif desen == 'kar':
        # sparkles, a blue-white glint line, icicles under the drift
        for x in cols:
            if r.random() < 0.18 and top[x] + 1 < bot[x]:
                put(x, top[x] + 1 + r.randint(0, 2), (255, 255, 255))
            if r.random() < 0.06 and top[x] + 2 < bot[x]:
                put(x, top[x] + 2, (190, 230, 255))
        x = r.randint(1, 4)
        while x < T - 1:
            L = r.randint(2, 4)
            for k in range(1, L + 1):
                yy = bot[x] + k
                if yy < T:
                    put(x, yy, light if k == 1 else (mid if k < L else dark))
                    if k == 1 and x + 1 < T:
                        put(x + 1, yy, mid)
            x += r.randint(4, 7)
    elif desen == 'kum':
        # ripples: short diagonal dark/light pairs inside the sand
        for x in range(0, T, 1):
            if top[x] >= T:
                continue
            ry = top[x] + 2 + ((x // 3) % 2)
            if ry < bot[x] and (x + r.randint(0, 1)) % 4 != 0:
                put(x, ry, mid if (x // 2) % 2 else _mix(mid, dark, 0.5))
                if ry - 1 > top[x]:
                    put(x, ry - 1, _mix(light, mid, 0.4))
        for _ in range(r.randint(1, 2)):                       # pebbles / shells
            x = r.randint(2, 12)
            y = min(bot[x] - 1, top[x] + r.randint(2, 3))
            if y > top[x]:
                c = r.choice([(240, 236, 220), _mix(dark, line, 0.5)])
                put(x, y, c)
                put(x + 1, y, _mul(c, 0.7))
        for x in cols:                                         # trickling sand
            if r.random() < 0.15:
                for k in range(1, r.randint(2, 3)):
                    if bot[x] + k < T and (k == 1 or x % 2 == 0):
                        put(x, bot[x] + k, mid if k == 1 else dark)
    elif desen == 'cakil':
        # separate stones: oval 3x2 / 2x2 blobs with lit upper-left pixel
        y0 = min(top[x] for x in cols)
        x = 0
        while x < T:
            w = r.choice((2, 3, 3))
            y = y0 + r.randint(0, 1)
            base = r.choice([mid, _mix(mid, light, 0.45), _mix(mid, dark, 0.35), _mix(mid, (150, 120, 90), 0.25)])
            for dx in range(w):
                for dy in range(2):
                    xx, yy = x + dx, y + dy
                    if xx < T and yy <= bot[min(xx, T - 1)] + 1 and top[min(xx, T - 1)] <= yy:
                        c = base
                        if dx == 0 and dy == 0:
                            c = shine
                        elif dy == 1 and dx >= w - 2:
                            c = dark
                        put(xx, yy, c)
            if x + w < T:
                put(x + w, y + 1, line)
                put(x + w, y, _mix(dark, line, 0.5))
            if y + 2 < T and top[min(x, T - 1)] <= y:
                for dx in range(w):
                    if x + dx < T:
                        put(x + dx, y + 2, _mix(dark, line, 0.6))
            x += w + 1
    elif desen == 'panel':
        y0 = min(top[x] for x in cols)
        for x in cols:
            put(x, top[x], shine if x % 8 else light)
            if bot[x] > top[x]:
                put(x, bot[x], dark)
        for sx in (7, 15):                                     # seams
            if top[sx] < T:
                for y in range(top[sx] + 1, bot[sx] + 1):
                    put(sx, y, line)
                if sx + 1 < T:
                    put(sx + 1, top[sx] + 1, shine)
        for rx in (2, 12):                                     # rivets
            y = y0 + 1
            if y < bot[rx]:
                put(rx, y, (255, 255, 255))
                put(rx, y + 1, dark)
        if r.random() < 0.6:                                   # a scratch
            x = r.randint(3, 9)
            put(x, y0 + 1, _mix(mid, dark, 0.4))
            put(x + 1, y0 + 1, _mix(mid, dark, 0.4))
    elif desen == 'devre':
        y = min(top[x] for x in cols) + 1
        for x in cols:
            if y <= bot[x]:
                put(x, y, line if x % 5 else light)
        x = r.randint(1, 4)
        while x < T:                                           # traces into the soil
            L = r.randint(2, 4)
            for k in range(1, L + 1):
                yy = bot[x] + k
                if yy < T:
                    put(x, yy, _mix(mid, line, 0.5))
            if bot[x] + L < T:
                put(x, bot[x] + L, light)                       # solder dot
            x += r.randint(4, 6)
        for x in (3, 11):
            if top[x] < T:
                put(x, top[x], (255, 255, 255))                 # LEDs
                put(x + 1, top[x], _mix(light, (255, 255, 255), 0.6))
    elif desen == 'kovan':
        # glossy pustules on the top, drips with a round drop
        x = r.randint(1, 4)
        while x < T - 2:
            y = top[x] + 1
            if y + 1 <= bot[x]:
                put(x, y, shine)
                put(x + 1, y, light)
                put(x, y + 1, light)
                put(x + 1, y + 1, mid)
                put(x, y - 1, (255, 255, 240))
            x += r.randint(4, 7)
        for x in cols:
            if x in edge_cols or r.random() > 0.16:
                continue
            L = r.randint(2, 5)
            for k in range(1, L + 1):
                yy = bot[x] + k
                if yy < T:
                    put(x, yy, mid if k < L else light)
            if bot[x] + L + 1 < T:
                put(x, bot[x] + L + 1, dark)
                if x + 1 < T:
                    put(x + 1, bot[x] + L, dark)
        for x in cols:                                         # dark veins
            if r.random() < 0.2 and top[x] + 2 <= bot[x]:
                put(x, top[x] + 2, dark)
    elif desen == 'yanik':
        for x in cols:
            q = r.random()
            if q < 0.12:
                put(x, top[x], (255, 200, 80))                  # embers
                if top[x] + 1 <= bot[x]:
                    put(x, top[x] + 1, (220, 90, 30))
            elif q < 0.2:
                put(x, top[x], (130, 125, 120))                 # ash
        x = r.randint(2, 6)
        while x < T - 1:                                       # cracks with a glow
            y = top[x] + 1
            for k in range(min(3, bot[x] - y + 1)):
                put(x + (k % 2), y + k, (20, 10, 6))
            if y + 1 <= bot[x]:
                put(x + 1, y, (200, 70, 20))
            x += r.randint(5, 8)
    elif desen == 'islak':
        x = r.randint(0, 5)
        while x < T:                                           # puddles
            n = r.randint(3, 5)
            for k in range(n):
                if x + k < T and top[x + k] + 1 <= bot[x + k]:
                    put(x + k, top[x + k], _mix(light, (170, 200, 255), 0.5))
                    put(x + k, top[x + k] + 1, (120, 140, 190) if k % 2 else (150, 175, 220))
            if x + 1 < T:
                put(x + 1, top[x], (255, 255, 255))
            x += n + r.randint(4, 7)
        for x in cols:                                         # drips
            if r.random() < 0.1:
                for k in range(1, r.randint(2, 4)):
                    if bot[x] + k < T:
                        put(x, bot[x] + k, (110, 130, 170) if k == 1 else (150, 175, 220))
    elif desen == 'mercan':
        for x in cols:
            if x in edge_cols or x in (0, T - 1) or r.random() > 0.2:
                continue
            base = top[x]
            c = r.choice([(255, 130, 120), (255, 170, 90), (240, 110, 170)])
            for k in range(1, 3):                              # a small Y branch
                if base - k >= 0:
                    put(x, base - k, c if k < 2 else _mix(c, (255, 255, 255), 0.4))
            if base - 2 >= 0:
                put(x - 1, base - 2, _mul(c, 0.8))
                put(x + 1, base - 2, _mul(c, 0.8))
        x = r.randint(2, 6)
        while x < T - 1:                                       # anemones
            if top[x] + 1 <= bot[x]:
                put(x, top[x] + 1, (255, 220, 120))
                put(x + 1, top[x] + 1, (220, 160, 80))
            x += r.randint(6, 9)
    elif desen == 'kristal':
        x = r.randint(1, 4)
        while x < T - 2:                                       # shards
            h = r.randint(2, 4)
            b = top[x] + 1
            for k in range(h):
                yy = b - k
                if 0 <= yy:
                    put(x, yy, light if k < h - 1 else (255, 255, 255))
                    if k < h - 1:
                        put(x + 1, yy, mid)
                        if k < h - 2:
                            put(x - 1, yy, dark)
            x += r.randint(4, 7)
        for x in cols:
            if r.random() < 0.1 and top[x] + 1 <= bot[x]:
                put(x, top[x] + 1, (255, 255, 255))
    return im


def metal(im, seed):
    """Wear on a metal top (the hazard-striped plates): chipped paint on the
    stripes, a glint on the top edge, scratches on the plate, grime at the
    bottom. Works on any recoloured copy of the factory plate."""
    im = im.copy()
    px = im.load()
    r = random.Random(seed)
    rows = []
    for y in range(T):
        sat = [x for x in range(T) if px[x, y][3] and max(px[x, y][:3]) - min(px[x, y][:3]) > 70]
        rows.append(len(sat))
    stripe = [y for y in range(T) if rows[y] >= 4]
    painted = [y for y in range(T) if any(px[x, y][3] for x in range(T))]
    if not painted:
        return im
    y_top = painted[0]
    y_bot = painted[-1]
    # glint on the top edge
    x = r.randint(1, 8)
    for k in range(r.randint(2, 4)):
        if x + k < T and px[x + k, y_top][3]:
            c = px[x + k, y_top]
            px[x + k, y_top] = _mix(c[:3], (255, 255, 255), 0.6) + (255,)
    # chipped paint: a few stripe pixels show the bare metal
    for y in stripe[:1] + stripe[-1:]:
        for x in range(T):
            c = px[x, y]
            if c[3] and max(c[:3]) - min(c[:3]) > 70 and r.random() < 0.18:
                g = sum(c[:3]) // 3
                px[x, y] = (int(g * 0.55), int(g * 0.55), int(g * 0.62), 255)
    # the plate under the stripes: scratches and grime
    y0 = (stripe[-1] + 1) if stripe else y_top + 1
    for _ in range(r.randint(1, 2)):
        x, y = r.randint(1, 12), r.randint(y0, max(y0, y_bot - 1))
        for k in range(r.randint(2, 3)):
            if x + k < T and y < T and px[x + k, y][3]:
                px[x + k, y] = _mul(px[x + k, y][:3], 1.35) + (255,)
    for x in range(T):
        if px[x, y_bot][3] and r.random() < 0.3:
            px[x, y_bot] = _mul(px[x, y_bot][:3], 0.7) + (255,)
    return im
