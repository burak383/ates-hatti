"""Level 3 ("Proje Magma") tiles: the same tile names (and collision codes)
as the other themes, at the same places in the sheet, so every level
character works:

  canyon ground, slopes, rock ledges, shrubs   outdoor set recoloured to red
                                               sandstone and dry scrub
  metal, walls, doors, lamps, signs, water     factory set, warmer light
  steel bridge "="                             new: girder catwalk with
                                               yellow-black hazard stripes
  crates                                       olive ammo crates

and new tiles in the rows below them:

  lav_ust (4 frames), lav (4 frames)    molten lava (drawn here; the level
                                         kills on touch, see game/level.gd)
  doku_*                                living tissue ground (ansimuz
                                         "Living Tissue" pack, kaynak/)
  titrek                                flickering metal platform

Writes ../../assets/magma/tiles.png and tiles.json.
"""
import colorsys
import json
import math
import os
import random

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(HERE, '..', '..', 'assets')
T = 16

CANYON = ['ot_a', 'ot_b', 'ot_c', 'ot_sol', 'ot_sag', 'toprak_a', 'toprak_b', 'toprak_c', 'toprak_sol',
          'toprak_sag', 'rampa_yukari_6', 'rampa_yukari_7', 'rampa_yukari_8', 'rampa_yukari_ust',
          'rampa_asagi_9', 'rampa_asagi_10', 'rampa_asagi_11', 'rampa_asagi_ust', 'kaya', 'kaya_sol',
          'kaya_sag', 'cali_a', 'cali_b', 'cali_c', 'tas', 'cam_alt', 'cam_ust', 'cit', 'varil']
CRATES = ['sandik_us', 'sandik_ss', 'sandik_as', 'sandik_sa', 'sandik_alt_sol', 'sandik_alt_sag']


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


def canyon(h, s, v):
    """Grass -> dry ochre scrub, soil -> red sandstone, sky-blue -> dusk."""
    if 60 <= h <= 170 and s > 0.15:           # greens
        return 32 + (h - 100) * 0.1, s * 0.75, v * 0.92
    if (h < 50 or h > 340) and s > 0.12:      # browns / soil
        return h - 12, min(1, s * 1.15 + 0.05), v * 0.98
    if 180 <= h <= 260:                       # cold greys / blues -> warm purple greys
        return 300 + (h - 220) * 0.2, s * 0.7, v * 0.9
    return h, s, v


def warm(h, s, v):
    """Factory steel under the red light of the reactor."""
    if 180 <= h <= 260:
        return h + 60, s * 0.8, v * 0.95
    return h, s, v


def olive(h, s, v):
    if (h < 60 or h > 340) and s > 0.15:      # wood -> olive drab
        return 70, s * 0.55, v * 0.85
    return h, s, v


def bridge(i):
    """Girder catwalk: steel deck with yellow-black hazard stripes, truss below."""
    im = Image.new('RGBA', (T, T), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    k = (17, 13, 22, 255)
    deck = [(196, 190, 204, 255), (138, 130, 150, 255), (88, 82, 100, 255)]
    yel, blk = (255, 200, 40, 255), (30, 24, 30, 255)
    # 6 px are air above the walkable surface (the player stands at y 6)
    d.rectangle([0, 5, 15, 5], fill=k)
    d.rectangle([0, 6, 15, 6], fill=deck[0])
    for x in range(T):
        d.point((x, 7), fill=yel if ((x + 2) // 3) % 2 == 0 else blk)
        d.point((x, 8), fill=yel if ((x + 3) // 3) % 2 == 0 else blk)
    d.rectangle([0, 9, 15, 9], fill=deck[1])
    d.rectangle([0, 10, 15, 10], fill=k)
    # truss
    for x in range(T):
        u = x / 15
        for y in (11 + round(u * 4), 15 - round(u * 4)):
            d.point((x, y), fill=deck[2])
    d.line([0, 15, 15, 15], fill=deck[2])
    if i == 0:
        d.line([0, 5, 0, 15], fill=k)
        d.line([1, 6, 1, 14], fill=deck[1])
    if i == 2:
        d.line([15, 5, 15, 15], fill=k)
        d.line([14, 6, 14, 14], fill=deck[1])
    return im


LAVA = [(255, 246, 180), (255, 208, 64), (255, 140, 32), (226, 74, 24), (160, 36, 20), (96, 20, 18), (52, 12, 14)]


def lava(frame, top):
    im = Image.new('RGBA', (T, T), (0, 0, 0, 0))
    px = im.load()
    rnd = random.Random(7)
    blobs = [(rnd.uniform(0, 16), rnd.uniform(4, 16), rnd.uniform(1.5, 3.5)) for _ in range(5)]
    for y in range(T):
        for x in range(T):
            # surface line moves in waves; the first rows of a surface tile are air
            surf = 5 + 1.2 * math.sin((x + frame * 4) * math.tau / 16) if top else -1
            if y < surf:
                continue
            depth = y - surf
            heat = 0.55 + 0.25 * math.sin((x * 0.9 + y * 0.6 + frame * 1.6)) + 0.2 * math.sin(x * 0.37 - frame)
            for bx, by, br in blobs:
                dx = ((x - bx - frame * 2) % 16) - 8
                dy = ((y - by + frame * 1.5) % 16) - 8
                if dx * dx + dy * dy < br * br:
                    heat += 0.35
            if top and depth < 1.2:
                c = LAVA[0]
            elif top and depth < 2.4:
                c = LAVA[1]
            else:
                i = 2 + int((1 - min(1, heat)) * 3.99)
                c = LAVA[min(5, i)]
            px[x, y] = c + (255,)
    if top:
        # dark crust floating on the surface
        for cx in ((frame * 3) % 16, (frame * 3 + 9) % 16):
            y = round(5 + 1.2 * math.sin((cx + frame * 4) * math.tau / 16))
            for dx in range(3):
                xx = (cx + dx) % 16
                px[xx, y] = LAVA[5] + (255,)
    return im


def flicker_platform():
    im = Image.new('RGBA', (T, T), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    k = (17, 13, 22, 255)
    d.rectangle([0, 5, 15, 11], fill=k)
    d.rectangle([1, 6, 14, 10], fill=(110, 100, 124, 255))
    d.line([1, 6, 14, 6], fill=(190, 180, 200, 255))
    for x in range(2, 14, 3):
        d.line([x, 7, x, 9], fill=(60, 52, 72, 255))
    d.rectangle([6, 8, 9, 9], fill=(255, 70, 50, 255))
    d.point((7, 8), fill=(255, 210, 160, 255))
    return im


def build():
    out_dir = os.path.join(ASSETS, 'magma')
    os.makedirs(out_dir, exist_ok=True)
    gb = Image.open(os.path.join(ASSETS, 'tiles.png')).convert('RGBA')
    fab = Image.open(os.path.join(ASSETS, 'fabrika', 'tiles.png')).convert('RGBA')
    index = json.load(open(os.path.join(ASSETS, 'tiles.json')))
    sheet = Image.new('RGBA', (256, 112), (0, 0, 0, 0))

    def tile(src, name, k=0):
        t = index[name]
        return src.crop(((t['x'] + k) * T, t['y'] * T, (t['x'] + k + 1) * T, (t['y'] + 1) * T))

    for name, t in index.items():
        for k in range(t['frames']):
            if name in CANYON:
                im = hsv_map(tile(gb, name, k), canyon)
            elif name in CRATES:
                im = hsv_map(tile(gb, name, k), olive)
            else:
                im = hsv_map(tile(fab, name, k), warm)
            sheet.paste(im, ((t['x'] + k) * T, t['y'] * T))
    for i, name in enumerate(('kopru_sol', 'kopru', 'kopru_sag')):
        t = index[name]
        sheet.paste(Image.new('RGBA', (T, T), (0, 0, 0, 0)), (t['x'] * T, t['y'] * T))
        sheet.paste(bridge(i), (t['x'] * T, t['y'] * T))

    new = {}
    # row 4: lava, 4 frames each
    for f in range(4):
        sheet.paste(lava(f, True), (f * T, 4 * T))
        sheet.paste(lava(f, False), ((4 + f) * T, 4 * T))
    new['lav_ust'] = {'x': 0, 'y': 4, 'col': 0, 'frames': 4}
    new['lav'] = {'x': 4, 'y': 4, 'col': 0, 'frames': 4}
    sheet.paste(flicker_platform(), (8 * T, 4 * T))
    new['titrek'] = {'x': 8, 'y': 4, 'col': 1, 'frames': 1}
    # rows 5-6: living tissue (tile set cells: top row 7, veins row 8, dark
    # rows 9-10; left edge column 2, right edge column 13)
    doku = Image.open(os.path.join(HERE, 'kaynak', 'doku_karolar.png')).convert('RGBA')

    def dk(cx, cy):
        return doku.crop((cx * T, cy * T, cx * T + T, cy * T + T))

    pick = [('doku_ust_sol', 2, 7), ('doku_ust_a', 4, 7), ('doku_ust_b', 7, 7), ('doku_ust_c', 10, 7),
            ('doku_ust_sag', 13, 7), ('doku_alt_sol', 2, 8), ('doku_alt_a', 5, 8), ('doku_alt_b', 8, 8),
            ('doku_alt_c', 11, 8), ('doku_alt_sag', 13, 8), ('doku_sol', 2, 9), ('doku_a', 6, 9),
            ('doku_b', 9, 10), ('doku_sag', 13, 9)]
    for i, (name, cx, cy) in enumerate(pick):
        x, y = i % 16, 5 + i // 16
        sheet.paste(dk(cx, cy), (x * T, y * T))
        new[name] = {'x': x, 'y': y, 'col': 2, 'frames': 1}
    # the bulb and the teeth as decoration (no collision)
    for i, (name, cx, cy) in enumerate([('doku_yumru_alt', 9, 6), ('doku_yumru_alt2', 10, 6),
                                        ('dis_a', 6, 4), ('dis_b', 7, 4)]):
        x, y = 14 + i % 2, 5 + i // 2
        sheet.paste(dk(cx, cy), (x * T, y * T))
        new[name] = {'x': x, 'y': y, 'col': 0, 'frames': 1}
    index.update(new)
    sheet.save(os.path.join(out_dir, 'tiles.png'))
    with open(os.path.join(out_dir, 'tiles.json'), 'w') as f:
        json.dump(index, f, sort_keys=True)
    print('karolar_magma:', len(index), 'tiles')


if __name__ == '__main__':
    build()
