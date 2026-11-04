"""v3.0 (retro review G5): the armoured train's sky was one flat pink. Two
layers of pixel-art clouds (tileable, 512 px wide) drift past at their own
speeds above the hills: assets/tren/bg/tren_bulut_uzak.png, tren_bulut.png.

    python3 bulut_v3.py
"""
import os
import random
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'tren', 'bg')
W = 512


def bulutlar(ad, h, sayi, renkler, tohum, boy):
    rnd = random.Random(tohum)
    im = Image.new('RGBA', (W, h), (0, 0, 0, 0))
    px = im.load()
    for _ in range(sayi):
        cx = rnd.randrange(W)
        cy = rnd.randrange(h // 3, h - h // 4)
        parcalar = [(cx + rnd.randint(-boy * 2, boy * 2), cy + rnd.randint(-boy // 2, boy // 3),
                     rnd.randint(boy // 2, boy)) for _ in range(rnd.randint(4, 7))]
        for y in range(h):
            for x0 in range(cx - boy * 4, cx + boy * 4):
                x = x0 % W
                best = 99.0
                for (bx, by, r) in parcalar:
                    dx = min(abs(x0 - bx), W - abs(x0 - bx))
                    d = ((dx / (r * 1.8)) ** 2 + ((y - by) / r) ** 2) ** 0.5
                    best = min(best, d)
                if best > 1.0:
                    continue
                # flat bottoms: cut below the cloud's base line
                if y > cy + boy // 3:
                    continue
                # light from above-right: lighter top, darker underside
                up = (cy - y) / float(boy)
                if best > 0.86 and (x + y) % 2 == 0:
                    continue          # dithered edge
                if up > 0.35:
                    c = renkler[2]
                elif up > -0.05:
                    c = renkler[1]
                else:
                    c = renkler[0]
                px[x, y] = c
    im.save(os.path.join(OUT, ad + '.png'))
    print(ad, im.size)


bulutlar('tren_bulut_uzak', 70, 9, [(196, 70, 110, 150), (214, 96, 128, 160), (232, 128, 146, 170)], 3, 9)
bulutlar('tren_bulut', 90, 6, [(150, 52, 96, 230), (190, 82, 118, 240), (240, 150, 150, 250)], 7, 14)
