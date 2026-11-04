"""v2.0 tiles of levels 5-10: the same tile names (and collision codes) at
the same places as the other themes, so every level character works.

Like the magma and neon sets they start from the game's own tiles (the
outdoor set ../../assets/tiles.png for ground, slopes and plants, the
factory set for metal, crates, walls and doors), recoloured for each front,
with new ground tops painted over them:

  buzul     level 5: snow over slate rock, frost-blue steel, ice ("_"),
            dark icy water
  col       level 6: wind-rippled sand over sandstone, rust-red refinery
            steel, black crude oil instead of water ("su: petrol")
  orman     level 7: moss over black swamp mud, green-grey lab steel,
            murky swamp water, glowing toxic sludge as lava
  tren      level 8: gravel embankment, navy armoured-car steel with a red
            band, the couplings' catwalks
  uzay      level 9: white hull plating with blue lights, dark panels,
            cyan energy as lava
  cekirdek  level 10: black circuit metal with red traces, molten red core
            as lava, red hologram platforms

Row 4 holds the extra tiles: lav_ust / lav (4 frames), titrek, and the ice
tiles buz_ust, buz_ust_sol, buz_ust_sag, buz_blok (every set has them).

Writes ../../assets/<theme>/tiles.png and tiles.json.

    python3 karolar_v2.py [theme ...]
"""
import colorsys
import json
import math
import os
import random
import sys

from PIL import Image, ImageDraw

import kapak_detay

HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(HERE, '..', '..', 'assets')
T = 16


def hsv_map(im, fn):
    im = im.copy()
    px = im.load()
    for y in range(im.size[1]):
        for x in range(im.size[0]):
            r, g, b, a = px[x, y]
            if not a:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            out = fn(h * 360, s, v)
            if out is None:
                continue
            h, s, v = out
            rr, gg, bb = colorsys.hsv_to_rgb((h % 360) / 360, max(0, min(1, s)), max(0, min(1, v)))
            px[x, y] = (round(rr * 255), round(gg * 255), round(bb * 255), a)
    return im


def mix(a, b, k):
    return tuple(round(a[i] + (b[i] - a[i]) * k) for i in range(3))


def hexc(s):
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


# ------------------------------------------------------------ the fronts --
# zemin: recolour of the outdoor set (grass, soil, plants); metal: recolour
# of the factory set; kapak: the ground's top layer [light, mid, dark, edge]
# and its thickness; su: water recolour; lav: [light..dark] palette;
# titrek: hologram colour; buz: ice palette [light, mid, dark, outline]

def _buzul_zemin(h, s, v):
    if 60 <= h < 170 and s > 0.2:                     # grass, leaves -> snow
        return 205, s * 0.12, min(1, 0.55 + v * 0.5)
    if 10 <= h < 60:                                    # soil -> slate rock
        return 222, 0.2 + s * 0.15, v * 0.55
    return 215, s * 0.6, v


def _buzul_metal(h, s, v):
    if 40 <= h < 70 and s > 0.5:                        # hazard yellow -> signal orange
        return 22, s, v
    if 10 <= h < 40:                                    # rust, wood -> frozen grey wood
        return 214, s * 0.3, v * 0.95
    if 80 <= h < 170:                                   # toxic green -> ice blue
        return 196, s * 0.7, v
    return 212, max(s, 0.12) * 1.1, min(1, v * 1.04)


def _col_zemin(h, s, v):
    if 60 <= h < 170 and s > 0.2:                      # grass -> dry scrub
        return 42, s * 0.55, v * 0.95
    if 10 <= h < 60:                                    # soil -> sandstone
        return 26 + (h - 30) * 0.3, s * 0.85, min(1, v * 1.12)
    return None


def _col_metal(h, s, v):
    if s < 0.16:                                        # steel -> warm rusty grey
        return 20, 0.18 + s, v * 0.95
    if 80 <= h < 170:
        return 30, s * 0.8, v                           # toxic green -> amber
    return None


def _orman_zemin(h, s, v):
    if 60 <= h < 170 and s > 0.2:                      # lush dark moss
        return 105 + (h - 110) * 0.3, min(1, s * 1.1), v * 0.72
    if 10 <= h < 60:                                    # black swamp mud
        return 30, s * 0.6, v * 0.55
    return None


def _orman_metal(h, s, v):
    if s < 0.16:
        return 150, 0.12 + s, v * 0.85                  # green-grey lab steel
    if 10 <= h < 40:
        return 85, s * 0.5, v * 0.7                     # rotten wood
    return None


def _tren_zemin(h, s, v):
    if 60 <= h < 170 and s > 0.2:                      # weeds on the gravel
        return 70, s * 0.4, v * 0.7
    if 10 <= h < 60:                                    # gravel embankment
        return 30, s * 0.25, v * 0.75
    return None


def _tren_metal(h, s, v):
    if s < 0.16:
        return 222, 0.25 + s, v * 0.85                  # navy armour
    if 40 <= h < 70 and s > 0.5:
        return 2, s, v * 0.95                           # hazard yellow -> red band
    if 10 <= h < 40:
        return 215, s * 0.3, v * 0.7
    return None


def _uzay_zemin(h, s, v):
    if 60 <= h < 170 and s > 0.2:
        return 190, s * 0.6, v                          # plants -> cyan lights
    if 10 <= h < 60:
        return 220, 0.1 + s * 0.1, min(1, 0.25 + v * 0.8)   # soil -> light hull plating
    return None


def _uzay_metal(h, s, v):
    if s < 0.16:
        return 225, 0.08 + s * 0.6, min(1, v * 1.12)    # bright station steel
    if 40 <= h < 70 and s > 0.5:
        return 195, s * 0.9, v                          # hazard -> cyan
    if 10 <= h < 40:
        return 220, s * 0.3, v
    return None


def _cekirdek_zemin(h, s, v):
    if 60 <= h < 170 and s > 0.2:
        return 352, s, v                                # plants -> red glow
    if 10 <= h < 60:
        return 250, 0.25, v * 0.42                      # black machine floor
    return None


def _cekirdek_metal(h, s, v):
    if s < 0.16:
        return 248, 0.2 + s, v * 0.65
    if 40 <= h < 70 and s > 0.5:
        return 352, s, v
    if 10 <= h < 40:
        return 250, s * 0.4, v * 0.5
    return None


THEMES = {
    'buzul': {
        'zemin': _buzul_zemin, 'metal': _buzul_metal,
        'kapak': (['f4fbff', 'd8e8f6', 'a8c0dc', '4a5a7c'], 8, 'kar'),
        'su': lambda h, s, v: (200, s * 0.7, v * 0.65),
        'lav': ['ffffff', 'c8f4ff', '70d8ff', '2a90e0', '1450a0', '0a2050'],
        'titrek': (150, 230, 255),
        'buz': ['f2fcff', 'b8e8fa', '6ab8e8', '2a5a8c'],
        'metal_kar': True,
    },
    'col': {
        'zemin': _col_zemin, 'metal': _col_metal,
        'kapak': (['ffe6a8', 'f0c878', 'd09a50', '8a5a2a'], 6, 'kum'),
        'su': lambda h, s, v: (28 + (h % 20), 0.45, 0.1 + v * 0.3),
        'lav': ['ffffd0', 'ffd860', 'ff9a20', 'e04a10', '901a08', '400a04'],
        'titrek': (255, 190, 90),
        'buz': ['fff4d8', 'f0d8a0', 'c8a060', '6a4a20'],
    },
    'orman': {
        'zemin': _orman_zemin, 'metal': _orman_metal,
        'kapak': (['a8e070', '6ab03c', '3a7a22', '1a3a12'], 5, 'yosun'),
        'su': lambda h, s, v: (95, s * 0.75, v * 0.62),
        'lav': ['f0ffd0', 'c0ff60', '80e020', '40a010', '1a6008', '0a3004'],
        'titrek': (160, 255, 120),
        'buz': ['e0fff0', 'a0e8c8', '60b090', '205040'],
    },
    'tren': {
        'zemin': _tren_zemin, 'metal': _tren_metal,
        'kapak': (['b8b0a4', '948a80', '6a625a', '3a3430'], 3, 'cakil'),
        'su': lambda h, s, v: (205, s * 0.6, v * 0.7),
        'lav': ['ffffff', 'ffe0a0', 'ffa040', 'e05010', '902008', '400a04'],
        'titrek': (255, 210, 90),
        'buz': ['f0f6ff', 'c0d4ec', '8098c0', '303c58'],
    },
    'uzay': {
        'zemin': _uzay_zemin, 'metal': _uzay_metal,
        'kapak': (['ffffff', 'dce4f0', 'aab6cc', '5a6680'], 3, 'panel'),
        'su': lambda h, s, v: (190, s, v),
        'lav': ['ffffff', 'c0ffff', '60f0ff', '20a8e0', '1060a0', '082850'],
        'titrek': (120, 240, 255),
        'buz': ['f0faff', 'c0e4f8', '80b0d8', '304868'],
    },
    'cekirdek': {
        'zemin': _cekirdek_zemin, 'metal': _cekirdek_metal,
        'kapak': (['ff8a9a', 'c03050', '601830', '200a14'], 3, 'devre'),
        'su': lambda h, s, v: (350, s * 0.8, v * 0.5),
        'lav': ['ffffff', 'ffc0c8', 'ff5070', 'e01040', '900820', '400410'],
        'titrek': (255, 80, 110),
        'buz': ['ffe8f0', 'f0a0b8', 'c05070', '501020'],
    },
}


# -------------------------------------------------------------- painters --

def cap(soil, pal, thick, desen, rnd, edge=None):
    """Paints the ground's top layer over a soil tile. `edge`: 'sol' / 'sag'
    rounds it off at that side (a cliff edge)."""
    im = soil.copy()
    px = im.load()
    light, mid, dark, line = [hexc(c) for c in pal]
    for x in range(T):
        t = thick + (1 if rnd.random() < 0.35 else 0) - (1 if rnd.random() < 0.2 else 0)
        if desen == 'kar':
            t += round(math.sin(x * 0.9 + rnd.random()) * 0.8)
        if edge == 'sol' and x < 2:
            t -= 2 - x
        if edge == 'sag' and x > 13:
            t -= x - 13
        top = 0 if not edge else (1 if (edge == 'sol' and x == 0) or (edge == 'sag' and x == 15) else 0)
        for y in range(top, max(top + 1, t)):
            if y == top:
                c = light
            elif y < t - 1:
                c = light if desen in ('kar', 'panel') and y <= 2 else mid
            else:
                c = dark
            if desen == 'kum' and (x + y * 3) % 7 == 0 and y > top:
                c = dark
            if desen == 'yosun' and y == t - 1 and rnd.random() < 0.4:
                c = line
            if desen == 'cakil' and rnd.random() < 0.3 and y > top:
                c = rnd.choice([dark, line, light])
            if desen == 'devre' and y == 1:
                c = light if x % 4 != 3 else dark
            if desen == 'panel' and x in (0, 15) and y > 0:
                c = dark
            px[x, y] = c + (255,)
        if t < T:
            px[x, t] = line + (255,)
        # sparkle / drip details
        if desen == 'kar' and rnd.random() < 0.12 and t + 1 < T:
            px[x, t + 1] = mid + (255,)
        if desen == 'yosun' and rnd.random() < 0.15:
            for y in range(t, min(T, t + rnd.randint(2, 4))):
                px[x, y] = dark + (255,)
    if desen == 'panel':
        # blue running lights in the plating
        for x in (4, 11):
            px[x, 1] = (90, 200, 255, 255)
    return im


def ice(pal, kind):
    light, mid, dark, line = [hexc(c) for c in pal]
    im = Image.new('RGBA', (T, T), mid + (255,))
    d = ImageDraw.Draw(im)
    if kind != 'blok':
        d.line([0, 0, 15, 0], fill=line + (255,))
        d.line([0, 1, 15, 1], fill=light + (255,))
        d.line([0, 2, 15, 2], fill=mix(light, mid, 0.5) + (255,))
    for k in range(-16, 16, 7):
        d.line([k, 15, k + 12, 3], fill=mix(mid, light, 0.55) + (255,))
    d.line([0, 15, 15, 15], fill=dark + (255,))
    d.point((5, 7), fill=(255, 255, 255, 255))
    d.point((12, 11), fill=light + (255,))
    if kind == 'sol':
        d.line([0, 1, 0, 15], fill=line + (255,))
        d.line([1, 2, 1, 14], fill=light + (255,))
        im.putpixel((0, 0), (0, 0, 0, 0))
    if kind == 'sag':
        d.line([15, 1, 15, 15], fill=line + (255,))
        d.line([14, 2, 14, 14], fill=dark + (255,))
        im.putpixel((15, 0), (0, 0, 0, 0))
    return im


def lava(pal, frame, top):
    pal = [hexc(c) for c in pal]
    im = Image.new('RGBA', (T, T), (0, 0, 0, 0))
    px = im.load()
    for y in range(T):
        for x in range(T):
            surf = 5 + 1.0 * math.sin((x + frame * 4) * math.tau / 16) if top else -1
            if y < surf:
                continue
            depth = y - surf
            heat = 0.5 + 0.3 * math.sin(x * 0.8 + y * 0.5 + frame * 1.6) + 0.2 * math.sin(x * 0.31 - frame * 2)
            if (x * 3 + y * 5 + frame * 7) % 23 == 0:
                heat += 0.6
            if top and depth < 1.2:
                c = pal[0]
            elif top and depth < 2.4:
                c = pal[1]
            else:
                c = pal[min(5, 2 + int((1 - min(1, heat)) * 3.99))]
            px[x, y] = c + (255,)
    return im


def hologram(col):
    im = Image.new('RGBA', (T, T), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    dark = tuple(int(c * 0.35) for c in col)
    d.rectangle([0, 5, 15, 11], fill=dark + (200,))
    d.line([0, 5, 15, 5], fill=tuple(int(c * 0.6) for c in col) + (255,))
    d.line([0, 6, 15, 6], fill=mix(col, (255, 255, 255), 0.6) + (255,))
    for y in (8, 10):
        d.line([0, y, 15, y], fill=col + (230,))
    d.line([0, 11, 15, 11], fill=tuple(int(c * 0.6) for c in col) + (255,))
    return im


def snow_on(im, pal, rnd, rows=3):
    """A thin layer of snow on top of a metal / bridge tile."""
    im = im.copy()
    px = im.load()
    light, mid = hexc(pal[0]), hexc(pal[1])
    for x in range(T):
        top = None
        for y in range(T):
            if px[x, y][3]:
                top = y
                break
        if top is None:
            continue
        n = rows - (1 if rnd.random() < 0.3 else 0)
        for y in range(top, min(T, top + n)):
            px[x, y] = (light if y == top else mid) + (255,)
    return im


# --------------------------------------------------------------- build --

def build_theme(name):
    cfg = THEMES[name]
    out_dir = os.path.join(ASSETS, name)
    os.makedirs(out_dir, exist_ok=True)
    gb = Image.open(os.path.join(ASSETS, 'tiles.png')).convert('RGBA')
    fab = Image.open(os.path.join(ASSETS, 'fabrika', 'tiles.png')).convert('RGBA')
    index = json.load(open(os.path.join(ASSETS, 'tiles.json')))
    sheet = Image.new('RGBA', (256, 80), (0, 0, 0, 0))
    rnd = random.Random(hash(name) & 0xffff)

    def tile(src, nm, k=0):
        t = index[nm]
        return src.crop(((t['x'] + k) * T, t['y'] * T, (t['x'] + k + 1) * T, (t['y'] + 1) * T))

    def put(nm, im, k=0):
        t = index[nm]
        sheet.paste(Image.new('RGBA', (T, T), (0, 0, 0, 0)), ((t['x'] + k) * T, t['y'] * T))
        sheet.paste(im, ((t['x'] + k) * T, t['y'] * T))

    outdoor = ('ot_', 'toprak', 'rampa', 'cali', 'cam_', 'tas', 'kaya')
    for nm, t in index.items():
        for k in range(t['frames']):
            if nm.startswith(outdoor):
                im = hsv_map(tile(gb, nm, k), cfg['zemin'])
            elif nm.startswith('su'):
                im = hsv_map(tile(gb, nm, k), lambda h, s, v: cfg['su'](h, s, v))
            else:
                im = hsv_map(tile(fab, nm, k), cfg['metal'])
            sheet.paste(im, ((t['x'] + k) * T, t['y'] * T))

    # the ground's top layer
    pal, thick, desen = cfg['kapak']
    soil = {v: hsv_map(tile(gb, 'toprak_' + v), cfg['zemin']) for v in 'abc'}
    put('ot_a', kapak_detay.isle(cap(soil['a'], pal, thick, desen, rnd), soil['a'], pal, thick, desen, rnd))
    put('ot_b', kapak_detay.isle(cap(soil['b'], pal, thick, desen, rnd), soil['b'], pal, thick, desen, rnd))
    put('ot_c', kapak_detay.isle(cap(soil['c'], pal, thick, desen, rnd), soil['c'], pal, thick, desen, rnd))
    ts = hsv_map(tile(gb, 'toprak_sol'), cfg['zemin'])
    put('ot_sol', kapak_detay.isle(cap(ts, pal, thick, desen, rnd, 'sol'), ts, pal, thick, desen, rnd, 'sol'))
    ts = hsv_map(tile(gb, 'toprak_sag'), cfg['zemin'])
    put('ot_sag', kapak_detay.isle(cap(ts, pal, thick, desen, rnd, 'sag'), ts, pal, thick, desen, rnd, 'sag'))
    for k, nm in enumerate(('metal_ust', 'metal_ust_sol', 'metal_ust_sag')):    # v3.6 wear
        t = index[nm]
        im = sheet.crop((t['x'] * T, t['y'] * T, t['x'] * T + T, t['y'] * T + T))
        put(nm, kapak_detay.metal(im, sum(map(ord, name)) * 7 + k))
    if cfg.get('metal_kar'):
        for nm in ('metal_ust', 'metal_ust_sol', 'metal_ust_sag', 'kopru', 'kopru_sol', 'kopru_sag',
                   'sandik_us', 'sandik_ss'):
            t = index[nm]
            im = sheet.crop((t['x'] * T, t['y'] * T, t['x'] * T + T, t['y'] * T + T))
            put(nm, snow_on(im, pal, rnd, 2 if nm.startswith('kopru') else 3))

    new = {}
    for f in range(4):
        sheet.paste(lava(cfg['lav'], f, True), (f * T, 4 * T))
        sheet.paste(lava(cfg['lav'], f, False), ((4 + f) * T, 4 * T))
    new['lav_ust'] = {'x': 0, 'y': 4, 'col': 0, 'frames': 4}
    new['lav'] = {'x': 4, 'y': 4, 'col': 0, 'frames': 4}
    sheet.paste(hologram(cfg['titrek']), (8 * T, 4 * T))
    new['titrek'] = {'x': 8, 'y': 4, 'col': 1, 'frames': 1}
    for i, kind in enumerate(('ust', 'sol', 'sag', 'blok')):
        sheet.paste(ice(cfg['buz'], kind), ((9 + i) * T, 4 * T))
    new['buz_ust'] = {'x': 9, 'y': 4, 'col': 2, 'frames': 1}
    new['buz_ust_sol'] = {'x': 10, 'y': 4, 'col': 2, 'frames': 1}
    new['buz_ust_sag'] = {'x': 11, 'y': 4, 'col': 2, 'frames': 1}
    new['buz_blok'] = {'x': 12, 'y': 4, 'col': 2, 'frames': 1}
    index.update(new)
    sheet.save(os.path.join(out_dir, 'tiles.png'))
    with open(os.path.join(out_dir, 'tiles.json'), 'w') as f:
        json.dump(index, f, sort_keys=True)
    return sheet


def build(names=None):
    for n in names or THEMES:
        build_theme(n)
    print('karolar_v2:', ', '.join(names or THEMES))


if __name__ == '__main__':
    names = sys.argv[1:] or list(THEMES)
    build(names)
    out = Image.new('RGBA', (256, 86 * len(names)), (52, 60, 84, 255))
    for i, n in enumerate(names):
        out.alpha_composite(Image.open(os.path.join(ASSETS, n, 'tiles.png')).convert('RGBA'), (0, i * 86))
    out.resize((out.width * 3, out.height * 3), Image.NEAREST).save(
        os.path.join(os.environ.get('TMPDIR', '/tmp'), 'karolar_v2.png'))
