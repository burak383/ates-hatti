"""Level 3 mid-boss "Ağır Muhafız" (heavy guard): a squat two-legged robot
behind a tall ballistic shield. A gun is mounted on the shield (KALKAN TOPU),
its reactor core glows on its back (ÇEKİRDEK). Both can be shot to pieces.

Strips of 96x96 frames, facing right, origin = between the feet (48, 95),
drawn at 1x. Written for every combination of broken parts into
../../assets/magma/muhafiz/<'' | hasar_t | hasar_c | hasar_tc>/<Strip>.png
  Idle (2)  Walk (4)  Prepare (1, crouched)  Jump (1)  Ates (2, firing)

    python3 muhafiz.py
"""
import os

from PIL import Image, ImageDraw

from piksel import hexc, outlined

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'assets', 'magma', 'muhafiz')
F = 96
OX, OY = 48, 94

C = {
    'hl': hexc('d8d0d8'), 'm1': hexc('9a8c98'), 'm2': hexc('6a5c6a'), 'm3': hexc('463a48'),
    'm4': hexc('2a2030'), 'bk': hexc('140e18'),
    'ye': hexc('ffcc3a'), 'or': hexc('ff8a30'), 'red': hexc('ff3a2a'),
    'c0': hexc('fff4c0'), 'c1': hexc('ffb040'), 'c2': hexc('ff6020'), 'c3': hexc('8a2010'),
    'sh': hexc('5a5060'), 'sh2': hexc('3a3242'),
}


def P(x, y):
    return (OX + x, OY + y)


def rect(d, x0, y0, x1, y1, c):
    d.rectangle([P(x0, y0), P(x1, y1)], fill=C[c] + (255,))


def leg(d, hip_x, hip_y, foot_x, lift, shade):
    m = 'm3' if shade else 'm2'
    rect(d, hip_x - 4, hip_y, hip_x + 4, hip_y + 8, m)                     # thigh
    rect(d, foot_x - 4, hip_y + 8, foot_x + 4, -6 - lift, m)               # shin
    rect(d, foot_x - 8, -5 - lift, foot_x + 9, -lift, 'm4' if shade else 'm3')   # foot
    d.line([P(foot_x - 8, -5 - lift), P(foot_x + 9, -5 - lift)], fill=C['m1' if not shade else 'm2'] + (255,))
    d.point(P(foot_x + 1, hip_y + 12), fill=C['ye'] + (255,))


def body(d, dy, gun, core, fire, crouch):
    top = -62 + dy
    # reactor core pack on the back (left)
    if core:
        rect(d, -27, top + 10, -17, top + 34, 'm3')
        rect(d, -25, top + 13, -19, top + 31, 'c3')
        rect(d, -24, top + 14, -20, top + 30, 'c2')
        rect(d, -23, top + 16, -21, top + 28, 'c1')
        for y in range(top + 15, top + 31, 4):
            d.line([P(-25, y), P(-19, y)], fill=C['m4'] + (255,))
        d.point(P(-22, top + 18), fill=C['c0'] + (255,))
    else:
        rect(d, -27, top + 10, -17, top + 34, 'm4')
        rect(d, -25, top + 13, -19, top + 31, 'bk')
        for x, y, c in ((-24, top + 16, 'c3'), (-21, top + 22, 'c2'), (-23, top + 27, 'c3'), (-20, top + 14, 'or')):
            d.point(P(x, y), fill=C[c] + (255,))
        d.line([P(-27, top + 20), P(-24, top + 23), P(-26, top + 26)], fill=C['bk'] + (255,))
    # torso
    rect(d, -18, top + 4, 16, top + 38, 'm2')
    rect(d, -18, top + 4, 16, top + 7, 'm1')
    d.line([P(-18, top + 4), P(16, top + 4)], fill=C['hl'] + (255,))
    for i in range(4):
        x = -14 + i * 7
        d.polygon([P(x, top + 30), P(x + 3, top + 30), P(x + 1, top + 34), P(x - 2, top + 34)], fill=C['ye'] + (255,))
    rect(d, -18, top + 35, 16, top + 38, 'm3')
    # head with a red eye
    rect(d, -8, top - 4, 8, top + 4, 'm2')
    d.line([P(-8, top - 4), P(8, top - 4)], fill=C['hl'] + (255,))
    rect(d, 1, top - 1, 7, top + 1, 'red')
    d.point(P(6, top - 1), fill=C['c0'] + (255,))
    # arm holding the shield
    rect(d, 10, top + 14, 22, top + 20, 'm3')
    # shield (front, right)
    s0, s1 = top - 6, -4 - (6 if crouch else 0)
    rect(d, 20, s0, 33, s1, 'sh')
    rect(d, 21, s0 + 1, 22, s1 - 1, 'm1')
    rect(d, 31, s0 + 1, 32, s1 - 1, 'sh2')
    rect(d, 24, s0 + 8, 30, s0 + 10, 'bk')                 # viewing slit
    d.point(P(28, s0 + 9), fill=C['red'] + (255,))
    for y in range(s0 + 16, s1 - 6, 10):
        d.point(P(23, y), fill=C['hl'] + (255,))
        d.point(P(30, y), fill=C['hl'] + (255,))
    for x in range(20, 34):
        d.point(P(x, s1 - 2), fill=C['ye' if (x // 2) % 2 else 'bk'] + (255,))
        d.point(P(x, s1 - 3), fill=C['ye' if ((x + 1) // 2) % 2 else 'bk'] + (255,))
    # gun on the shield (front, top)
    gy = s0 + 4
    if gun:
        rect(d, 30, gy - 3, 38, gy + 4, 'm3')
        rect(d, 38, gy - 2, 46 + (0 if not fire else -2), gy - 1, 'm2')
        rect(d, 38, gy + 2, 46 + (0 if not fire else -2), gy + 3, 'm2')
        d.line([P(30, gy - 3), P(38, gy - 3)], fill=C['m1'] + (255,))
        rect(d, 32, gy, 35, gy + 1, 'or')
        if fire:
            for x, y, c in ((46, gy - 2, 'c0'), (47, gy - 1, 'c1'), (46, gy + 2, 'c0'), (47, gy + 3, 'c1'),
                            (48, gy, 'c1'), (49, gy + 1, 'c2')):
                d.point(P(x, y), fill=C[c] + (255,))
    else:
        rect(d, 30, gy - 3, 35, gy + 4, 'm4')
        for y, c in ((gy - 3, 'or'), (gy - 1, 'c2'), (gy + 1, 'ye'), (gy + 3, 'c2')):
            d.point(P(36 if y % 2 else 35, y), fill=C[c] + (255,))
        d.line([P(33, gy + 4), P(34, gy + 7)], fill=hexc('1a88b0') + (255,))


def frame(pose, i, gun, core):
    im = Image.new('RGBA', (F, F), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    dy, crouch, fire = 0, False, False
    feet = [(-12, 0, 6, 0), (10, 0, 8, 0)]          # (hip x, lift, foot x, ...) back, front
    if pose == 'Idle':
        dy = 1 if i == 1 else 0
        lb, lf, fb, ff = 0, 0, -12, 10
    elif pose == 'Walk':
        step = [(0, 4, -14, 12), (0, 0, -10, 8), (4, 0, -8, 12), (0, 0, -12, 10)][i]
        lb, lf, fb, ff = step
        dy = 1 if i % 2 else 0
    elif pose == 'Prepare':
        dy, crouch = 8, True
        lb, lf, fb, ff = 0, 0, -15, 13
    elif pose == 'Jump':
        dy = -2
        lb, lf, fb, ff = 6, 8, -10, 8
    else:   # Ates
        dy, fire = 0, i == 0
        lb, lf, fb, ff = 0, 0, -12, 10
    hip = -26 + dy
    leg(d, -10, hip, fb, lb, True)
    body(d, dy, gun, core, fire, crouch)
    leg(d, 6, hip, ff, lf, False)
    return outlined(im, C['bk'])


STRIPS = {'Idle': 2, 'Walk': 4, 'Prepare': 1, 'Jump': 1, 'Ates': 2}


def build():
    made = 0
    for folder, gun, core in (('', True, True), ('hasar_t', False, True), ('hasar_c', True, False),
                              ('hasar_tc', False, False)):
        d = os.path.join(OUT, folder) if folder else OUT
        os.makedirs(d, exist_ok=True)
        for name, n in STRIPS.items():
            strip = Image.new('RGBA', (F * n, F), (0, 0, 0, 0))
            for i in range(n):
                fr = frame(name, i, gun, core).crop((1, 1, F + 1, F + 1))
                strip.alpha_composite(fr, (i * F, 0))
            strip.save(os.path.join(d, name + '.png'))
            made += 1
    print('muhafiz:', made, 'strips')


if __name__ == '__main__':
    build()
