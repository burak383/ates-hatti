"""The boss of level 6, KUM SOLUCANI (a machine worm under the desert),
drawn here pixel by pixel:

  solucan_bas_0..2     the head facing right (jaws shut, open, wide open)
  solucan_bas_x        the head with the jaw shot off
  solucan_govde_0..1   an armoured body ring (two shades, alternating)
  solucan_kuyruk       the tail tip
  kum_0..3             a burst of sand where it breaks the surface

    import solucan; solucan.frames() -> {key: (image, ox, oy)}
"""
import math
import os
import random

from PIL import Image, ImageDraw

K = (30, 16, 12, 255)
SAND = [(250, 222, 160), (224, 182, 112), (184, 136, 76), (128, 88, 48), (78, 52, 30)]
STEEL = [(196, 190, 186), (150, 142, 140), (102, 94, 98), (62, 56, 64)]


def _c(t):
    return t + (255,)


def ring(shade):
    """A body ring 40x40: a steel band round a sand-coloured plate."""
    im = Image.new('RGBA', (40, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    base = SAND if shade == 0 else [SAND[1], SAND[2], SAND[3], SAND[4], SAND[4]]
    d.ellipse([1, 1, 38, 38], fill=_c(base[2]), outline=K)
    d.ellipse([4, 3, 35, 33], fill=_c(base[1]))
    d.ellipse([8, 5, 26, 18], fill=_c(base[0]))
    # plate seams and rivets
    d.arc([1, 1, 38, 38], 200, 340, fill=_c(STEEL[1]), width=3)
    d.arc([1, 1, 38, 38], 20, 160, fill=_c(STEEL[3]), width=2)
    for a in range(0, 360, 45):
        x = 20 + math.cos(math.radians(a)) * 15
        y = 20 + math.sin(math.radians(a)) * 15
        d.point((x, y), fill=_c(STEEL[0]))
    d.line([20, 6, 20, 34], fill=_c(base[3]))
    return im


def tail():
    im = Image.new('RGBA', (30, 30), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(28, 15), (6, 3), (1, 15), (6, 27)], fill=_c(SAND[2]), outline=K)
    d.polygon([(26, 15), (8, 7), (5, 15)], fill=_c(SAND[1]))
    d.line([2, 15, 28, 15], fill=_c(STEEL[2]))
    return im


def head(mouth, jaw=True):
    """Head 64x52 facing right; mouth 0 shut .. 2 wide; origin at its neck."""
    im = Image.new('RGBA', (64, 52), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    open_ = [2, 9, 16][mouth]
    # skull / upper jaw
    d.polygon([(4, 8), (34, 2), (58, 12), (62, 24 - open_ // 2), (36, 26 - open_ // 2), (4, 30)],
              fill=_c(SAND[2]), outline=K)
    d.polygon([(8, 9), (32, 4), (52, 12), (34, 16), (10, 18)], fill=_c(SAND[1]))
    d.polygon([(14, 8), (30, 5), (40, 9), (24, 12)], fill=_c(SAND[0]))
    # armour ridges
    for x in (16, 26, 36):
        d.line([x, 4, x + 4, 22 - open_ // 3], fill=_c(STEEL[1]), width=2)
    # eye
    d.ellipse([38, 9, 46, 16], fill=_c((255, 220, 60)), outline=K)
    d.point((43, 12), fill=_c((255, 255, 230)))
    # mouth inside
    if open_ > 2:
        d.polygon([(30, 25 - open_ // 2), (62, 24 - open_ // 2), (60, 26 + open_ // 2), (30, 28 + open_ // 2)],
                  fill=_c((150, 24, 30)))
        d.polygon([(34, 26), (58, 25), (56, 27 + open_ // 3), (34, 28)], fill=_c((90, 10, 18)))
        # teeth
        for x in range(36, 60, 5):
            d.polygon([(x, 24 - open_ // 2), (x + 3, 24 - open_ // 2), (x + 1, 28 - open_ // 2)],
                      fill=_c((250, 240, 220)))
            d.polygon([(x, 27 + open_ // 2), (x + 3, 27 + open_ // 2), (x + 1, 23 + open_ // 2)],
                      fill=_c((250, 240, 220)))
    # lower jaw
    if jaw:
        y0 = 26 + open_ // 2
        d.polygon([(6, 30), (36, y0), (60, y0 + 2), (56, y0 + 10), (30, y0 + 14), (6, 44)],
                  fill=_c(SAND[2]), outline=K)
        d.polygon([(10, 33), (34, y0 + 3), (52, y0 + 4), (32, y0 + 9), (10, 40)], fill=_c(SAND[3]))
        d.line([12, 42, 34, y0 + 12], fill=_c(STEEL[2]), width=2)
    else:
        # torn wires and sparks where the jaw was
        y0 = 26 + open_ // 2
        for k in range(5):
            x = 14 + k * 8
            d.line([x, 30, x + 3, 38 + (k % 3) * 2], fill=_c(STEEL[3]), width=2)
        d.point((28, 40), fill=_c((255, 200, 60)))
        d.point((44, 36), fill=_c((255, 240, 120)))
    # neck collar
    d.rectangle([0, 10, 8, 40], fill=_c(STEEL[2]), outline=K)
    d.line([3, 12, 3, 38], fill=_c(STEEL[0]))
    return im


def sand_burst(f):
    rnd = random.Random(f * 7 + 3)
    im = Image.new('RGBA', (72, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    k = (f + 1) / 4
    for _ in range(40):
        a = rnd.uniform(math.pi * 1.05, math.pi * 1.95)
        r = rnd.uniform(4, 34) * k
        x = 36 + math.cos(a) * r
        y = 46 + math.sin(a) * r * 1.2
        s = rnd.randint(1, 3)
        d.rectangle([x, y, x + s, y + s], fill=_c(rnd.choice(SAND[:4])))
    return im


def frames():
    f = {}
    for m in range(3):
        f['solucan_bas_%d' % m] = (head(m), 4, 26)
    f['solucan_bas_x'] = (head(1, jaw=False), 4, 26)
    for s in range(2):
        f['solucan_govde_%d' % s] = (ring(s), 20, 20)
    f['solucan_kuyruk'] = (tail(), 15, 15)
    for i in range(4):
        f['kum_%d' % i] = (sand_burst(i), 36, 47)
    return f


if __name__ == '__main__':
    fr = frames()
    out = Image.new('RGBA', (len(fr) * 72, 70), (52, 60, 84, 255))
    for i, (k, (im, ox, oy)) in enumerate(sorted(fr.items())):
        out.alpha_composite(im, (i * 72 + 4, 4))
    out.resize((out.width * 2, out.height * 2), Image.NEAREST).save(
        os.path.join(os.environ.get('TMPDIR', '/tmp'), 'solucan.png'))
    print(len(fr))
