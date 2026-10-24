"""Level 4 boss "Kara Akbaba": a black attack helicopter with magenta trim,
drawn for this game. Facing left; origin = middle of the cabin. Every piece
is drawn on the same canvas with the same origin, so the game puts them all
at the boss's position:

  akbaba_govde_0..1     fuselage, tail boom, engine, stub wing, skids
                        (the two frames blink the navigation lights)
  akbaba_pervane_0..3   main rotor (blurred blades)
  akbaba_kuyruk_0..2    tail rotor
  akbaba_top / _x       chin gun (whole / blown off)       weapon TOP
  akbaba_fuze / _x      rocket pod under the stub wing      weapon FÜZE
  akbaba_isik / _x      searchlight under the belly         weapon PROJEKTÖR
  akbaba_roket_0..1     its rocket (pointing right, flame flickers)

    import akbaba; akbaba.frames() -> {key: (image, ox, oy)}
"""
import math
import os

from PIL import Image, ImageDraw

from piksel import hexc, outlined

W, H = 220, 90
OX, OY = 96, 46
C = {
    'bk': hexc('0c0812'), 'b1': hexc('221a2e'), 'b2': hexc('362c46'), 'b3': hexc('4c405e'),
    'b4': hexc('6a5c84'), 'hl': hexc('9a8cb8'),
    'mg': hexc('ff2a9a'), 'mg2': hexc('a01868'), 'cy': hexc('5ae8ff'), 'cy2': hexc('1a7890'),
    'gl': hexc('2a5070'), 'gl2': hexc('4a90b0'),
    'red': hexc('ff3030'), 'grn': hexc('40ff80'), 'ye': hexc('ffd040'),
    'or': hexc('ff8a30'), 'c0': hexc('fff6c0'), 'c1': hexc('ffb040'), 'c2': hexc('ff5020'),
}


def P(x, y):
    return (OX + x, OY + y)


def canvas():
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def poly(d, pts, c):
    d.polygon([P(x, y) for x, y in pts], fill=C[c] + (255,))


def line(d, pts, c, w=1):
    d.line([P(x, y) for x, y in pts], fill=C[c] + (255,), width=w)


def rect(d, x0, y0, x1, y1, c):
    d.rectangle([P(x0, y0), P(x1, y1)], fill=C[c] + (255,))


def body(blink):
    im, d = canvas()
    # tail boom and fin
    poly(d, [(28, -10), (98, -6), (98, 0), (28, 8)], 'b2')
    line(d, [(30, -9), (97, -5)], 'b3')
    line(d, [(30, 7), (97, 0)], 'b1')
    for x in range(40, 96, 10):
        line(d, [(x, -8 + (x - 28) * 4 // 70), (x, 6 - (x - 28) * 8 // 70)], 'b1')
    poly(d, [(88, -6), (94, -26), (102, -26), (102, -4), (98, 4)], 'b2')
    line(d, [(94, -25), (101, -25)], 'b4')
    poly(d, [(92, -2), (108, -1), (108, 2), (94, 2)], 'b3')       # stabiliser
    line(d, [(96, -18), (101, -18)], 'mg')
    # engine housing on top with intakes and exhaust
    poly(d, [(-12, -16), (-6, -26), (28, -26), (34, -16)], 'b2')
    line(d, [(-5, -25), (27, -25)], 'b4')
    rect(d, -2, -22, 6, -18, 'bk')
    rect(d, 10, -22, 18, -18, 'bk')
    rect(d, 26, -22, 32, -18, 'b1')
    line(d, [(33, -21), (36, -21)], 'b3')
    rect(d, 6, -32, 10, -26, 'b3')                                  # rotor mast
    rect(d, 3, -33, 13, -31, 'b4')
    # fuselage: long rounded cabin, nose to the left
    poly(d, [(-48, 0), (-44, -10), (-34, -16), (30, -16), (36, -8), (36, 10), (28, 16), (-30, 16), (-42, 10)],
         'b2')
    poly(d, [(-44, -10), (-34, -16), (30, -16), (32, -12), (-36, -12)], 'b3')
    line(d, [(-34, -15), (29, -15)], 'b4')
    poly(d, [(-30, 16), (28, 16), (34, 10), (-38, 11)], 'b1')
    # cockpit glass (two-seat, stepped)
    poly(d, [(-46, -1), (-41, -10), (-31, -14), (-22, -14), (-22, -1)], 'gl')
    poly(d, [(-42, -3), (-38, -9), (-31, -12), (-27, -12), (-27, -3)], 'gl2')
    line(d, [(-34, -12), (-34, -2)], 'b1')
    line(d, [(-40, -8), (-37, -10)], 'cy')
    # magenta trim and markings
    line(d, [(-20, 2), (34, 2)], 'mg')
    line(d, [(-20, 3), (34, 3)], 'mg2')
    for x in (4, 12, 20):
        poly(d, [(x, 6), (x + 4, 6), (x + 2, 10), (x - 2, 10)], 'mg2')
    rect(d, -18, -10, -12, -4, 'b1')                                 # door
    line(d, [(-18, -10), (-12, -10)], 'b4')
    # stub wing
    poly(d, [(-6, 4), (24, 4), (28, 8), (-4, 8)], 'b3')
    line(d, [(-6, 4), (24, 4)], 'hl')
    # skids
    for x in (-24, 16):
        line(d, [(x, 16), (x - 3, 26)], 'b3', 2)
    line(d, [(-36, 26), (26, 26)], 'b3', 2)
    line(d, [(-38, 25), (-35, 26)], 'b3')
    # navigation lights
    d.point(P(-44, 6), fill=(C['red'] if blink else C['mg2']) + (255,))
    d.point(P(101, -26), fill=(C['grn'] if not blink else C['b2']) + (255,))
    d.point(P(30, -16), fill=(C['red'] if blink else C['b3']) + (255,))
    return outlined(im, C['bk'])


def rotor(f):
    im, d = canvas()
    y = -34
    # blur disc: a thin light band
    for x in range(-86, 102):
        u = abs((x - 8) / 94)
        if (x + f) % 3 == 0 or u > 0.9:
            continue
        d.point(P(x, y), fill=C['b3'] + (150,))
    # two blades at this moment of the turn
    for k in range(2):
        a = math.radians(f * 45 + k * 180)
        ln = abs(math.cos(a)) * 92 + 6
        sx = 1 if math.cos(a) >= 0 else -1
        x1 = int(8 + sx * ln)
        line(d, [(8, y), (x1, y)], 'b4')
        line(d, [(8, y - 1), (int(8 + sx * ln * 0.9), y - 1)], 'b2')
    rect(d, 5, y - 1, 11, y + 1, 'b4')
    return im


def tail_rotor(f):
    im, d = canvas()
    cx, cy = 100, -12
    for k in range(2):
        a = math.radians(f * 60 + k * 90)
        dx, dy = math.cos(a) * 9, math.sin(a) * 9
        line(d, [(cx - dx, cy - dy), (cx + dx, cy + dy)], 'b4')
    d.ellipse([P(cx - 2, cy - 2), P(cx + 2, cy + 2)], fill=C['b3'] + (255,))
    return im


def chin_gun(broken):
    im, d = canvas()
    if not broken:
        d.ellipse([P(-40, 11), P(-28, 21)], fill=C['b3'] + (255,))
        d.ellipse([P(-38, 12), P(-31, 18)], fill=C['b4'] + (255,))
        for k, dy in enumerate((0, 3)):
            line(d, [(-38, 18 + dy), (-52, 24 + dy)], 'b2', 2)
        rect(d, -54, 23, -50, 28, 'bk')
        d.point(P(-35, 15), fill=C['mg'] + (255,))
    else:
        d.ellipse([P(-39, 12), P(-30, 19)], fill=C['b1'] + (255,))
        line(d, [(-38, 18), (-42, 22)], 'b1', 2)
        for x, y, c in ((-42, 22, 'c1'), (-41, 23, 'c2'), (-36, 19, 'or'), (-33, 18, 'c2')):
            d.point(P(x, y), fill=C[c] + (255,))
        line(d, [(-34, 19), (-33, 24)], 'cy2')
    return outlined(im, C['bk'])


def pod(broken):
    im, d = canvas()
    if not broken:
        rect(d, 0, 9, 24, 18, 'b2')
        line(d, [(0, 9), (24, 9)], 'b4')
        rect(d, -3, 10, 0, 17, 'b1')
        for k, y in enumerate((11, 14)):
            for x in (-3, 0):
                pass
            d.rectangle([P(-4, y), P(-2, y + 2)], fill=C['bk'] + (255,))
            d.point(P(-3, y + 1), fill=C['or'] + (255,))
        line(d, [(4, 13), (20, 13)], 'b1')
        line(d, [(4, 16), (20, 16)], 'mg2')
        line(d, [(8, 8), (8, 9)], 'b3')
        line(d, [(18, 8), (18, 9)], 'b3')
    else:
        poly(d, [(4, 9), (18, 9), (22, 13), (18, 17), (6, 16), (2, 12)], 'b1')
        for x, y, c in ((3, 12, 'c1'), (5, 15, 'c2'), (12, 17, 'or'), (19, 11, 'c2')):
            d.point(P(x, y), fill=C[c] + (255,))
        line(d, [(10, 17), (11, 22)], 'cy2')
    return outlined(im, C['bk'])


def light(broken):
    im, d = canvas()
    if not broken:
        rect(d, -16, 15, -6, 18, 'b3')
        d.ellipse([P(-17, 17), P(-5, 25)], fill=C['b2'] + (255,))
        d.ellipse([P(-15, 19), P(-7, 24)], fill=C['c0'] + (255,))
        line(d, [(-14, 22), (-8, 22)], 'ye')
    else:
        rect(d, -16, 15, -6, 18, 'b1')
        d.ellipse([P(-16, 17), P(-7, 23)], fill=C['b1'] + (255,))
        d.point(P(-12, 20), fill=C['c2'] + (255,))
        d.point(P(-10, 22), fill=C['or'] + (255,))
        line(d, [(-9, 23), (-8, 27)], 'cy2')
    return outlined(im, C['bk'])


def rocket(f):
    im = Image.new('RGBA', (22, 7), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([6, 2, 18, 4], fill=C['b4'] + (255,))
    d.polygon([(18, 2), (21, 3), (18, 4)], fill=C['mg'] + (255,))
    d.line([6, 2, 17, 2], fill=C['hl'] + (255,))
    d.polygon([(6, 1), (9, 2), (6, 2)], fill=C['b2'] + (255,))
    d.polygon([(6, 5), (9, 4), (6, 4)], fill=C['b2'] + (255,))
    fl = 5 if f == 0 else 3
    d.polygon([(6, 2), (6 - fl, 3), (6, 4)], fill=C['c1'] + (255,))
    d.point((5, 3), fill=C['c0'] + (255,))
    return outlined(im, C['bk'])


def frames():
    f = {}
    for i in range(2):
        f['akbaba_govde_%d' % i] = (body(i), OX + 1, OY + 1)
    for i in range(4):
        f['akbaba_pervane_%d' % i] = (rotor(i), OX, OY)
    for i in range(3):
        f['akbaba_kuyruk_%d' % i] = (tail_rotor(i), OX, OY)
    for name, fn in (('top', chin_gun), ('fuze', pod), ('isik', light)):
        f['akbaba_' + name] = (fn(False), OX + 1, OY + 1)
        f['akbaba_%s_x' % name] = (fn(True), OX + 1, OY + 1)
    for i in range(2):
        im = rocket(i)
        f['akbaba_roket_%d' % i] = (outlined(im, C['bk']) if False else im, 12, 3)
    return f


if __name__ == '__main__':
    fr = frames()
    out = Image.new('RGBA', (W * 2 + 20, H * 2 + 40), (42, 0, 63, 255))
    for k, keys in enumerate((['akbaba_govde_0', 'akbaba_pervane_0', 'akbaba_kuyruk_0', 'akbaba_top', 'akbaba_fuze',
                               'akbaba_isik'],
                              ['akbaba_govde_1', 'akbaba_pervane_2', 'akbaba_kuyruk_1', 'akbaba_top_x',
                               'akbaba_fuze_x', 'akbaba_isik_x'])):
        for key in keys:
            im, ox, oy = fr[key]
            out.alpha_composite(im, (10 + k * (W + 0) - 0 + OX - ox + 0, 10 + OY - oy + (H if k else 0)))
    im, ox, oy = fr['akbaba_roket_0']
    out.alpha_composite(im, (20, H * 2 + 10))
    out.resize((out.width * 3, out.height * 3), Image.NEAREST).save(
        os.path.join(os.environ.get('TMPDIR', '/tmp'), 'akbaba.png'))
    print(len(fr), 'frames')
