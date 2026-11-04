"""v3.6: level 2 "Demir Fabrika" in new clothes - the CraftPix "Industrial
Zone Tileset" (OGA-BY 3.0, araclar/grafik/kaynak/v36/endustri).

The pack's tiles are 32x32, the game's cells 16x16. Each 32-px tile is cut
into quarters and the level builder picks the quarter from the cell's
column parity and its depth under the surface (theme flag "karo32",
addons/bolum_araci/bolum_yapici.gd), so whole 32-px plates show:

  z{r}_{l|r|m0|m1}   ground "#":  r = 0 surface, 1 the cell under it,
                     2 / 3 the even / odd cells deeper down
  k{r}_{l|r|m0|m1}   metal "%":   riveted blocks
  <wall>_{xy}        background walls, x/y parity

The walkable surface is row 6 of a top cell (as in every set), so the
plates are sliced 6 px lower. Everything else of the old factory set
(ramps, acid, props) is recoloured to the pack's navy / purple.
Also writes the parallax layers (the pack's background, at dusk).

    python3 karolar_demir.py   -> assets/demir/tiles.png, tiles.json, bg/*.png
"""
import colorsys
import json
import os

import numpy as np
from PIL import Image, ImageEnhance

HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(HERE, '..', '..', 'assets')
SRC = os.path.join(HERE, 'kaynak', 'v36', 'endustri')
T = 16
SURF = 6


def tile(n):
    return Image.open(os.path.join(SRC, '1 Tiles', 'IndustrialTile_%02d.png' % n)).convert('RGBA')


def obj(n):
    return Image.open(os.path.join(SRC, '3 Objects', n + '.png')).convert('RGBA')


def strip(top, mid, n=4):
    """A 32-px-wide column: the top tile, then the middle tile repeated."""
    im = Image.new('RGBA', (32, 32 * (n + 1)), (0, 0, 0, 0))
    im.paste(tile(top), (0, 0))
    for k in range(n):
        im.paste(tile(mid), (0, 32 * (k + 1)))
    return im


def slice_row(col, r, half):
    """Cell of row class r (0 surface, 1, 2, 3) from a column strip; half 0/1
    = its left / right 16 px."""
    y0 = {0: -SURF, 1: T - SURF, 2: 2 * T - SURF, 3: 3 * T - SURF}[r]
    out = Image.new('RGBA', (T, T), (0, 0, 0, 0))
    src = col.crop((half * T, max(0, y0), half * T + T, y0 + T))
    out.paste(src, (0, max(0, -y0)))
    return out


def hsv_map(im, fn):
    im = im.copy()
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if not a:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            h, s, v = fn(h * 360, s, v)
            r, g, b = colorsys.hsv_to_rgb((h % 360) / 360, max(0, min(1, s)), max(0, min(1, v)))
            px[x, y] = (int(r * 255), int(g * 255), int(b * 255), a)
    return im


def lacivert(h, s, v):
    """Old factory colours -> the pack's palette: greys to navy, browns
    and rust to purple-red, the hazard yellow stays."""
    if s < 0.25:
        return 232, 0.35 + s, v * 0.95
    if 15 <= h < 45:
        return 350, s * 0.8, v
    return h, s, v


def build():
    out_dir = os.path.join(ASSETS, 'demir')
    os.makedirs(os.path.join(out_dir, 'bg'), exist_ok=True)
    fab = Image.open(os.path.join(ASSETS, 'fabrika', 'tiles.png')).convert('RGBA')
    index = json.load(open(os.path.join(ASSETS, 'fabrika', 'tiles.json')))
    sheet = Image.new('RGBA', (256, 16 * 12), (0, 0, 0, 0))
    sheet.paste(hsv_map(fab, lacivert), (0, 0))
    free = [(x, y) for y in range(5, 12) for x in range(16)]

    def put(name, im, col):
        x, y = free.pop(0)
        sheet.paste(Image.new('RGBA', (T, T), (0, 0, 0, 0)), (x * T, y * T))
        sheet.alpha_composite(im, (x * T, y * T))
        index[name] = {'x': x, 'y': y, 'col': col, 'frames': 1}

    def replace(name, im):
        t = index[name]
        sheet.paste(Image.new('RGBA', (T, T), (0, 0, 0, 0)), (t['x'] * T, t['y'] * T))
        sheet.alpha_composite(im, (t['x'] * T, t['y'] * T))

    # ground "#": recessed riveted plating; metal "%": stacked blocks
    for pre, (l, m, r) in (('z', ((4, 13), (5, 14), (6, 15))), ('k', ((55, 64), (56, 65), (57, 66)))):
        cl, cm, cr = strip(*l), strip(*m), strip(*r)
        for rc in range(4):
            put('%s%d_l' % (pre, rc), slice_row(cl, rc, 0), 2)
            put('%s%d_r' % (pre, rc), slice_row(cr, rc, 1), 2)
            put('%s%d_m0' % (pre, rc), slice_row(cm, rc, 0), 2)
            put('%s%d_m1' % (pre, rc), slice_row(cm, rc, 1), 2)
    # the old names point at the same pictures (fallbacks, editor)
    for old, new in (('ot_a', 'z0_m0'), ('ot_b', 'z0_m1'), ('ot_c', 'z0_m0'), ('ot_sol', 'z0_l'),
                     ('ot_sag', 'z0_r'), ('toprak_a', 'z2_m0'), ('toprak_b', 'z2_m1'), ('toprak_c', 'z3_m0'),
                     ('toprak_sol', 'z2_l'), ('toprak_sag', 'z2_r'), ('metal_ust', 'k0_m0'),
                     ('metal_ust_sol', 'k0_l'), ('metal_ust_sag', 'k0_r'), ('metal_blok', 'k2_m0')):
        t = index[new]
        replace(old, sheet.crop((t['x'] * T, t['y'] * T, t['x'] * T + T, t['y'] * T + T)))

    # thin platforms "=": the pack's catwalk plates; ledges "-": the girder
    def band(n, y_top, half):
        src = tile(n).crop((half * T, y_top, half * T + T, y_top + T - SURF))
        im = Image.new('RGBA', (T, T), (0, 0, 0, 0))
        im.paste(src, (0, SURF))
        return im
    replace('kopru_sol', band(77, 0, 0))
    replace('kopru', band(78, 0, 0))
    put('kopru_2', band(78, 0, 1), 1)
    replace('kopru_sag', band(79, 0, 1))
    g = tile(18)
    gy = next(y for y in range(32) if any(g.getpixel((x, y))[3] for x in range(32)))
    replace('kaya_sol', band(18, gy, 0))
    replace('kaya', band(18, gy, 0))
    put('kaya_2', band(18, gy, 1), 1)
    replace('kaya_sag', band(18, gy, 1))

    # crates "&" (2x2 cells): the pack's boxes, 26 px high (6 rows of the
    # middle taken out so the box sits on the floor's surface)
    box = obj('Box1')
    box = Image.fromarray(np.delete(np.asarray(box), range(13, 19), axis=0))
    for name, (cx, cy) in (('sandik_us', (0, 0)), ('sandik_ss', (1, 0)), ('sandik_as', (0, 1)),
                           ('sandik_sa', (1, 1))):
        im = Image.new('RGBA', (T, T), (0, 0, 0, 0))
        if cy == 0:
            im.paste(box.crop((cx * T, 0, cx * T + T, T - SURF)), (0, SURF))
        else:
            im.paste(box.crop((cx * T, T - SURF, cx * T + T, 26)), (0, 0))
        replace(name, im)

    # background walls (x/y parity): panelled bulkhead, vents, pipes...
    def dark(im, k=0.62):
        return ImageEnhance.Brightness(im).enhance(k)
    walls = {'duvar': 11, 'duvar_pencere': 47, 'duvar_izgara': 26, 'duvar_serit': 48, 'duvar_ust': 12,
             'duvar_boru': 61}
    for name, n in walls.items():
        src = dark(tile(n), 0.55 if name != 'duvar_boru' else 0.6)
        for qx in (0, 1):
            for qy in (0, 1):
                put('%s_%d%d' % (name, qx, qy), src.crop((qx * T, qy * T, qx * T + T, qy * T + T)), 0)
        replace(name, src.crop((0, 0, T, T)))
    # doors "D" (2 x 3 cells): the pack's sliding door
    door = Image.open(os.path.join(SRC, '4 Animated objects', 'Entry.png')).convert('RGBA').crop((0, 16, 32, 64))
    for name, (cx, cy) in (('kapi_tl', (0, 0)), ('kapi_tr', (1, 0)), ('kapi_ml', (0, 1)), ('kapi_mr', (1, 1)),
                           ('kapi_bl', (0, 2)), ('kapi_br', (1, 2))):
        replace(name, dark(door, 0.8).crop((cx * T, cy * T, cx * T + T, cy * T + T)))
    # acid "~" / "w": glowing toxic green with a moving surface and bubbles
    import math as _m
    su = index['su']
    for f in range(4):
        im = Image.new('RGBA', (T, T), (0, 0, 0, 0))
        for x in range(T):
            top = 1 + round(_m.sin((x + f * 4) * _m.tau / 16) * 1.0)
            for y in range(top, T):
                k = (y - top) / (T - top)
                c = (int(90 - 60 * k), int(230 - 120 * k), int(80 - 30 * k + 20 * k))
                if y == top:
                    c = (200, 255, 150)
                elif y == top + 1:
                    c = (120, 240, 90) if (x + f) % 3 else (170, 255, 120)
                elif (x * 5 + y * 3 + f) % 23 == 0:
                    c = (60, 170, 60)
                im.putpixel((x, y), c + (255,))
        for bx, by0 in ((3, 14), (11, 10), (7, 18)):        # bubbles rising
            by = by0 - f * 3
            if 2 < by < T - 1:
                im.putpixel((bx, by), (200, 255, 170, 255))
                im.putpixel((bx + 1, by), (90, 200, 80, 255))
        sheet.paste(Image.new('RGBA', (T, T), (0, 0, 0, 0)), ((su['x'] + f) * T, su['y'] * T))
        sheet.alpha_composite(im, ((su['x'] + f) * T, su['y'] * T))
    deep = Image.new('RGBA', (T, T))
    for y in range(T):
        for x in range(T):
            c = (30, 110, 60) if (x * 7 + y * 5) % 19 else (50, 150, 70)
            deep.putpixel((x, y), c + (255,))
    replace('su_derin', deep)
    sheet.save(os.path.join(out_dir, 'tiles.png'))
    with open(os.path.join(out_dir, 'tiles.json'), 'w') as f:
        json.dump(index, f, sort_keys=True)

    # parallax: the pack's industrial skyline at dusk
    bgd = os.path.join(SRC, '2 Background')
    gok = Image.open(os.path.join(bgd, 'Background.png')).convert('RGBA')
    w, h = gok.size
    # sky: a dusk gradient (violet above, ember orange at the horizon)
    sky = Image.new('RGBA', (w, h))
    for y in range(h):
        k = y / h
        top, mid, low = (22, 16, 44), (70, 34, 70), (190, 90, 70)
        c = [int(top[i] + (mid[i] - top[i]) * min(1, k * 1.6)) for i in range(3)] if k < 0.62 else \
            [int(mid[i] + (low[i] - mid[i]) * (k - 0.62) / 0.38) for i in range(3)]
        for x in range(w):
            sky.putpixel((x, y), tuple(c) + (255,))
    sky.save(os.path.join(out_dir, 'bg', 'gok.png'))
    renk = [(46, 30, 66), (38, 26, 58), (30, 22, 50), (24, 18, 42), (18, 14, 34)]
    for i in range(1, 6):
        im = Image.open(os.path.join(bgd, '%d.png' % i)).convert('RGBA')
        px = im.load()
        for y in range(h):
            for x in range(w):
                r, g, bb, a = px[x, y]
                if a:
                    v = (r + g + bb) / 765
                    c = renk[i - 1]
                    px[x, y] = (min(255, int(c[0] * (0.7 + v))), min(255, int(c[1] * (0.7 + v))),
                                min(255, int(c[2] * (0.75 + v))), a)
        im.save(os.path.join(out_dir, 'bg', '%d.png' % i))
    print('karolar_demir:', len(index), 'tiles')


if __name__ == '__main__':
    build()
