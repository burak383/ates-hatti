"""Level 4 ("Neon Şehir") tiles: the same tile names (and collision codes) at
the same places as the other themes, so every level character works.

Made from the "Cyberpunk City 2" pack the player added (Luis Zuno / ansimuz,
kaynak/neon/karolar.png) where it fits:

  # ground       rooftops of concrete towers: the pack's purple roof floor
                 (seen a little from above), a light lip, the panel strip;
                 below it the tower's wall with lit windows
  % metal        industrial roofs: roof floor over the teal riveted band,
                 the circuit vents below
  = bridge       the pack's catwalk: roof floor, panel and teal pipe
  everything else (slopes, crates, walls, doors, lamps...) is the factory
  set recoloured to night neon (purple steel, teal, hot pink hazard stripes)

and in the row below them:
  lav_ust / lav (4 frames)   pink-white plasma (kills on touch, like lava)
  titrek                     hologram platform (flickers away, comes back)

Writes ../../assets/neon/tiles.png and tiles.json.
"""
import colorsys
import json
import math
import os
import random

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(HERE, '..', '..', 'assets')
SRC = os.path.join(HERE, 'kaynak', 'neon', 'karolar.png')
T = 16

BK = (26, 5, 33)
LIP = (185, 120, 203)
PANEL = [(77, 60, 144), (63, 37, 102)]
WALL = [(52, 30, 92), (63, 37, 102), (44, 24, 78), (34, 16, 60)]
WINDOWS = [(90, 240, 255), (255, 90, 190), (255, 214, 110), (120, 160, 255)]


def hsv_map(im, fn):
    im = im.copy()
    px = im.load()
    for y in range(im.size[1]):
        for x in range(im.size[0]):
            r, g, b, a = px[x, y]
            if not a:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            h, s, v = fn(h * 360, s, v)
            rr, gg, bb = colorsys.hsv_to_rgb((h % 360) / 360, max(0, min(1, s)), max(0, min(1, v)))
            px[x, y] = (round(rr * 255), round(gg * 255), round(bb * 255), a)
    return im


def neon(h, s, v):
    """Factory colours at night: steel -> purple, rust and wood -> magenta,
    hazard yellow -> hot pink, toxic green -> teal."""
    if s < 0.16:
        return 262, 0.32 + s, v * 0.92
    if 50 <= h < 72:
        return 322, min(1, s * 1.05), v
    if 72 <= h < 175:
        return 186 + (h - 120) * 0.1, s * 0.95, v * 0.9
    if 175 <= h < 265:
        return 205, s, v
    return 292 + (h % 60) * 0.25, s * 0.75, v * 0.9


class Pack:
    def __init__(self):
        self.im = Image.open(SRC).convert('RGBA')

    def crop(self, x, y, w=T, h=T):
        return self.im.crop((x, y, x + w, y + h))


def roof_top(pk, x, band):
    """A walkable roof cell: 6 rows of roof floor, the light lip at row 6
    (where feet stand), then `band` (a 16x9 strip) below it."""
    im = Image.new('RGBA', (T, T), (0, 0, 0, 0))
    im.paste(pk.crop(x, 26, T, 6), (0, 0))
    lip = pk.crop(x, 32, T, 1)
    im.paste(lip, (0, 6))
    im.paste(band, (0, 7))
    return im


def edge(im, left):
    """Close the open side of a roof / wall cell: dark outline, light rim."""
    im = im.copy()
    d = ImageDraw.Draw(im)
    x0, x1 = (0, 1) if left else (15, 14)
    top = 0
    d.line([x0, top, x0, 15], fill=BK + (255,))
    d.line([x1, top + 1, x1, 15], fill=(LIP if left else PANEL[1]) + (255,))
    return im


def wall(variant, rnd):
    """The wall of a tower below its roof: purple concrete, seams, windows."""
    im = Image.new('RGBA', (T, T), WALL[1] + (255,))
    d = ImageDraw.Draw(im)
    d.line([0, 15, 15, 15], fill=WALL[2] + (255,))
    d.line([0, 7, 15, 7], fill=WALL[2] + (255,))
    for _ in range(5):
        d.point((rnd.randint(0, 15), rnd.randint(0, 14)), fill=WALL[0] + (255,))
    if variant == 'a':
        # two dark windows
        for wx in (2, 9):
            d.rectangle([wx, 2, wx + 4, 5], fill=BK + (255,))
            d.line([wx, 2, wx + 4, 2], fill=WALL[3] + (255,))
    elif variant == 'b':
        # one lit window and one dark
        c = WINDOWS[rnd.randint(0, len(WINDOWS) - 1)]
        d.rectangle([2, 2, 6, 5], fill=c + (255,))
        d.point((3, 3), fill=(255, 255, 255, 255))
        d.line([2, 5, 6, 5], fill=tuple(int(v * 0.7) for v in c) + (255,))
        d.rectangle([9, 2, 13, 5], fill=BK + (255,))
        d.rectangle([9, 10, 13, 13], fill=BK + (255,))
    else:
        # a band of small lit squares (an office floor at night)
        c = WINDOWS[rnd.randint(0, len(WINDOWS) - 1)]
        for wx in range(1, 15, 3):
            col = c if rnd.random() < 0.6 else BK
            d.rectangle([wx, 10, wx + 1, 12], fill=col + (255,))
    return im


def plasma(frame, top):
    """Pink-white plasma (the level's 'lava'), 4 frames."""
    im = Image.new('RGBA', (T, T), (0, 0, 0, 0))
    px = im.load()
    pal = [(255, 250, 255), (255, 170, 240), (255, 70, 200), (190, 20, 160), (110, 10, 120), (50, 4, 70)]
    for y in range(T):
        for x in range(T):
            surf = 5 + 1.0 * math.sin((x + frame * 4) * math.tau / 16) if top else -1
            if y < surf:
                continue
            depth = y - surf
            heat = 0.5 + 0.3 * math.sin(x * 0.8 + y * 0.5 + frame * 1.6) + 0.2 * math.sin(x * 0.31 - frame * 2)
            # crackling arcs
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


def hologram():
    """A flickering hologram platform: cyan light bars with scan lines."""
    im = Image.new('RGBA', (T, T), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 5, 15, 11], fill=(20, 60, 90, 200))
    d.line([0, 5, 15, 5], fill=(30, 110, 140, 255))
    d.line([0, 6, 15, 6], fill=(150, 255, 255, 255))
    for y in (8, 10):
        d.line([0, y, 15, y], fill=(70, 200, 230, 230))
    d.line([0, 11, 15, 11], fill=(30, 110, 140, 255))
    for x in range(1, 16, 4):
        d.point((x, 7), fill=(200, 255, 255, 255))
    # a faint glow below
    for y in range(12, 16):
        for x in range(0, 16, 2):
            if (x + y) % 4 == 0:
                d.point((x, y), fill=(60, 220, 255, 70))
    return im


def build():
    out_dir = os.path.join(ASSETS, 'neon')
    os.makedirs(out_dir, exist_ok=True)
    fab = Image.open(os.path.join(ASSETS, 'fabrika', 'tiles.png')).convert('RGBA')
    gb = Image.open(os.path.join(ASSETS, 'tiles.png')).convert('RGBA')
    index = json.load(open(os.path.join(ASSETS, 'tiles.json')))
    sheet = Image.new('RGBA', (256, 80), (0, 0, 0, 0))
    pk = Pack()
    rnd = random.Random(44)

    def tile(src, name, k=0):
        t = index[name]
        return src.crop(((t['x'] + k) * T, t['y'] * T, (t['x'] + k + 1) * T, (t['y'] + 1) * T))

    def put(name, im):
        t = index[name]
        sheet.paste(Image.new('RGBA', (T, T), (0, 0, 0, 0)), (t['x'] * T, t['y'] * T))
        sheet.paste(im, (t['x'] * T, t['y'] * T))

    # everything recoloured first (slopes from the outdoor set: rooftop ramps)
    for name, t in index.items():
        for k in range(t['frames']):
            src = gb if name.startswith('rampa') else fab
            im = hsv_map(tile(src, name, k), neon)
            sheet.paste(im, ((t['x'] + k) * T, t['y'] * T))

    # "#" tower roofs and walls (floor samples where the roof has no stripes)
    put('ot_a', roof_top(pk, 80, pk.crop(72, 33, T, 9)))
    put('ot_b', roof_top(pk, 88, pk.crop(88, 33, T, 9)))
    put('ot_c', roof_top(pk, 208, pk.crop(200, 33, T, 9)))
    put('ot_sol', edge(roof_top(pk, 144, pk.crop(80, 33, T, 9)), True))
    put('ot_sag', edge(roof_top(pk, 96, pk.crop(96, 33, T, 9)), False))
    for v in 'abc':
        put('toprak_' + v, wall(v, rnd))
    put('toprak_sol', edge(wall('a', rnd), True))
    put('toprak_sag', edge(wall('a', rnd), False))
    # "%" industrial roofs: teal riveted band, circuit vents below
    teal = pk.crop(512, 34, T, 9)
    put('metal_ust', roof_top(pk, 80, teal))
    put('metal_ust_sol', edge(roof_top(pk, 144, teal), True))
    put('metal_ust_sag', edge(roof_top(pk, 208, teal), False))
    put('metal_blok', pk.crop(528, 88))
    # "=" catwalk: roof floor, lip, panel, teal pipe
    for name, x in (('kopru_sol', 144), ('kopru', 80), ('kopru_sag', 208)):
        im = Image.new('RGBA', (T, T), (0, 0, 0, 0))
        im.paste(pk.crop(x, 26, T, 6), (0, 0))
        im.paste(pk.crop(x - 8, 32, T, 5), (0, 6))
        im.paste(pk.crop(32, 49, T, 5), (0, 11))
        if name == 'kopru_sol':
            im = edge(im, True)
        elif name == 'kopru_sag':
            im = edge(im, False)
        put(name, im)

    new = {}
    # row 4: plasma (4 frames each), hologram platform
    for f in range(4):
        sheet.paste(plasma(f, True), (f * T, 4 * T))
        sheet.paste(plasma(f, False), ((4 + f) * T, 4 * T))
    new['lav_ust'] = {'x': 0, 'y': 4, 'col': 0, 'frames': 4}
    new['lav'] = {'x': 4, 'y': 4, 'col': 0, 'frames': 4}
    sheet.paste(hologram(), (8 * T, 4 * T))
    new['titrek'] = {'x': 8, 'y': 4, 'col': 1, 'frames': 1}
    index.update(new)
    sheet.save(os.path.join(out_dir, 'tiles.png'))
    with open(os.path.join(out_dir, 'tiles.json'), 'w') as f:
        json.dump(index, f, sort_keys=True)
    print('karolar_neon:', len(index), 'tiles')


if __name__ == '__main__':
    build()
