"""Level 2 boss: "Çelik Dev", a two-legged walker with backward-bending
(bird) legs, an arm cannon, a rocket pod on its back and a reactor core in
its chest (the only weak point). Drawn from polygons per pose and outlined.

Origin of every frame: the ground point between the feet. Facing left.
Keys: mech_yuru_0..3 (walk), mech_ezme (one foot raised to stomp),
mech_comel (crouch before a leap), mech_zipla (in the air), mech_x (wreck),
mech_core_0..2 (core glow / hit flash / dead), sok_0..1 (shockwave).
"""
import math

from PIL import Image, ImageDraw
from piksel import hexc, outlined

C = {
    'hl': hexc('c8ccd8'), 'm1': hexc('8a90a2'), 'm2': hexc('5a6074'), 'm3': hexc('3a3e50'),
    'm4': hexc('24273a'), 'bk': hexc('15131e'),
    'or': hexc('ff8a30'), 'or2': hexc('c0501a'), 'ye': hexc('ffd040'),
    'cy': hexc('6af0ff'), 'cy2': hexc('1a88b0'),
    'c0': hexc('fff6c0'), 'c1': hexc('ffb040'), 'c2': hexc('ff5020'), 'c3': hexc('8a1a10'),
}
W, H = 150, 136
OX, OY = 80, 128

THIGH = 26
SHIN = 28


def _p(x, y):
    return (OX + x, OY + y)


def seg(d, a, b, w, fill, edge=None):
    """Thick segment from a to b as a quad."""
    ax, ay = a
    bx, by = b
    dx, dy = bx - ax, by - ay
    L = math.hypot(dx, dy) or 1
    nx, ny = -dy / L * w / 2, dx / L * w / 2
    pts = [(ax + nx, ay + ny), (bx + nx, by + ny), (bx - nx, by - ny), (ax - nx, ay - ny)]
    d.polygon([_p(*q) for q in pts], fill=fill + (255,))
    if edge:
        d.line([_p(*pts[0]), _p(*pts[1])], fill=edge + (255,))


def joint(d, c, r, fill, hi=None):
    x, y = c
    d.ellipse([_p(x - r, y - r), _p(x + r, y + r)], fill=fill + (255,))
    if hi:
        d.point(_p(x - r // 2, y - r // 2), fill=hi + (255,))


def knee_of(hip, foot):
    """Backward-bending knee (bird leg) between hip and foot."""
    hx, hy = hip
    fx, fy = foot
    dx, dy = fx - hx, fy - hy
    L = min(math.hypot(dx, dy), THIGH + SHIN - 1)
    a = math.atan2(dy, dx)
    c = (THIGH ** 2 + L ** 2 - SHIN ** 2) / (2 * THIGH * L)
    b = math.acos(max(-1, min(1, c)))
    ang = a - b          # bend toward +x (backwards when facing left)
    return (hx + math.cos(ang) * THIGH, hy + math.sin(ang) * THIGH)


def leg(d, hip, foot, shade):
    knee = knee_of(hip, foot)
    m = C['m2'] if shade else C['m1']
    m_dark = C['m3'] if shade else C['m2']
    seg(d, hip, knee, 9, m_dark, C['m1'] if not shade else None)
    seg(d, knee, foot, 8, m, C['hl'] if not shade else None)
    joint(d, knee, 5, C['m4'], C['m1'])
    fx, fy = foot
    # wedge foot with toes
    d.polygon([_p(fx - 11, fy), _p(fx + 8, fy), _p(fx + 6, fy - 5), _p(fx - 6, fy - 6)],
              fill=(C['m3'] if shade else C['m2']) + (255,))
    d.line([_p(fx - 11, fy), _p(fx + 8, fy)], fill=C['m4'] + (255,))
    d.line([_p(fx - 6, fy - 6), _p(fx + 6, fy - 5)], fill=(C['m2'] if shade else C['hl']) + (255,))
    # hazard band on the shin
    sx, sy = (knee[0] + foot[0]) / 2, (knee[1] + foot[1]) / 2
    d.point(_p(sx - 1, sy), fill=C['ye'] + (255,))
    d.point(_p(sx + 1, sy), fill=C['ye'] + (255,))


def body(d, by, gun_dy=0, wreck=False):
    """Torso, head, rocket pod and arm cannon; by = torso bottom y."""
    top = by - 40
    # rocket pod on the back (right)
    d.rectangle([_p(18, top - 10), _p(34, top + 8)], fill=C['m3'] + (255,))
    for i in range(3):
        d.rectangle([_p(21 + i * 4, top - 8), _p(23 + i * 4, top - 4)], fill=C['or2'] + (255,))
    d.line([_p(18, top - 10), _p(34, top - 10)], fill=C['m1'] + (255,))
    # torso
    d.polygon([_p(-30, top), _p(26, top), _p(22, by), _p(-24, by)], fill=C['m2'] + (255,))
    d.polygon([_p(-30, top), _p(26, top), _p(24, top + 4), _p(-28, top + 4)], fill=C['m1'] + (255,))
    d.line([_p(-30, top), _p(26, top)], fill=C['hl'] + (255,))
    # shoulder hazard stripes
    for i in range(5):
        x = -28 + i * 5
        d.polygon([_p(x, top + 5), _p(x + 3, top + 5), _p(x + 1, top + 9), _p(x - 2, top + 9)],
                  fill=C['ye'] + (255,))
    # chest grille around the core
    d.rectangle([_p(-11, top + 11), _p(9, top + 31)], fill=C['m4'] + (255,))
    d.rectangle([_p(-10, top + 12), _p(8, top + 30)], fill=C['bk'] + (255,))
    # belly plates
    for y in range(by - 7, by, 3):
        d.line([_p(-22, y), _p(20, y)], fill=C['m3'] + (255,))
    # hips
    joint(d, (-12, by), 6, C['m3'], C['m1'])
    joint(d, (12, by), 6, C['m3'], C['m1'])
    # head / cockpit
    d.polygon([_p(-12, top - 12), _p(6, top - 12), _p(9, top), _p(-14, top)], fill=C['m2'] + (255,))
    d.line([_p(-12, top - 12), _p(6, top - 12)], fill=C['hl'] + (255,))
    visor = C['m4'] if wreck else C['cy']
    d.rectangle([_p(-12, top - 8), _p(-1, top - 5)], fill=visor + (255,))
    if not wreck:
        d.point(_p(-11, top - 8), fill=hexc('ffffff') + (255,))
    # arm cannon (front, left)
    gy = top + 14 + gun_dy
    seg(d, (-26, top + 6), (-34, gy), 7, C['m3'])
    d.rectangle([_p(-58, gy - 5), _p(-30, gy + 5)], fill=C['m2'] + (255,))
    d.line([_p(-58, gy - 5), _p(-30, gy - 5)], fill=C['m1'] + (255,))
    d.rectangle([_p(-64, gy - 3), _p(-58, gy + 3)], fill=C['m3'] + (255,))
    d.rectangle([_p(-66, gy - 2), _p(-64, gy + 2)], fill=C['bk'] + (255,))
    for x in range(-54, -34, 6):
        d.line([_p(x, gy - 4), _p(x, gy + 4)], fill=C['m4'] + (255,))
    d.rectangle([_p(-50, gy + 1), _p(-40, gy + 3)], fill=C['or'] + (255,))


POSES = {
    # name: (body bottom y, back foot, front foot, gun dy)
    'yuru_0': (-44, (16, 0), (-20, 0), 0),
    'yuru_1': (-46, (8, -9), (-14, 0), -1),
    'yuru_2': (-44, (-4, 0), (6, 0), 0),
    'yuru_3': (-46, (14, 0), (-8, -9), -1),
    'ezme': (-48, (16, 0), (-26, -22), -3),
    'comel': (-34, (18, 0), (-20, 0), 2),
    'zipla': (-52, (12, -14), (-14, -16), -2),
    'x': (-26, (22, 0), (-24, 0), 6),
}


def frame(pose, wreck=False):
    by, back, front, gdy = POSES[pose]
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    leg(d, (12, by), back, True)
    body(d, by, gdy, wreck)
    leg(d, (-12, by), front, False)
    if wreck:
        px = im.load()
        for y in range(H):
            for x in range(W):
                r, g, b, a = px[x, y]
                if a:
                    px[x, y] = (int(r * 0.5), int(g * 0.45), int(b * 0.45), a)
    return outlined(im, C['bk'])


def core(stage):
    """Reactor core in the chest grille (origin = its centre)."""
    im = Image.new('RGBA', (18, 18), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if stage == 2:
        d.ellipse([2, 2, 15, 15], fill=C['m4'] + (255,))
        d.ellipse([5, 5, 12, 12], fill=C['c3'] + (255,))
        return im
    outer = C['c2'] if stage == 0 else C['c0']
    d.ellipse([1, 1, 16, 16], fill=C['c3'] + (255,))
    d.ellipse([3, 3, 14, 14], fill=outer + (255,))
    d.ellipse([6, 6, 11, 11], fill=(C['c1'] if stage == 0 else hexc('ffffff')) + (255,))
    d.point((7, 6), fill=hexc('ffffff') + (255,))
    # cross bars of the grille in front of it
    for y in (5, 12):
        d.line([1, y, 16, y], fill=C['m4'] + (255,))
    return im


def shockwave(f):
    im = Image.new('RGBA', (20, 12), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    h = 9 if f == 0 else 7
    d.polygon([(0, 11), (6, 11 - h), (10, 11 - h - 1), (14, 11 - h), (19, 11)], fill=C['c2'] + (255,))
    d.polygon([(3, 11), (7, 11 - h + 3), (10, 11 - h + 2), (13, 11 - h + 3), (16, 11)], fill=C['c1'] + (255,))
    d.line([(6, 11), (13, 11)], fill=C['c0'] + (255,))
    return outlined(im, C['c3'])


def frames():
    """key -> (image, ox, oy)"""
    f = {}
    for i in range(4):
        f['mech_yuru_%d' % i] = (frame('yuru_%d' % i), OX + 1, OY + 1)
    for p in ('ezme', 'comel', 'zipla'):
        f['mech_' + p] = (frame(p), OX + 1, OY + 1)
    f['mech_x'] = (frame('x', True), OX + 1, OY + 1)
    for s in range(3):
        f['mech_core_%d' % s] = (core(s), 9, 9)
    for i in range(2):
        f['sok_%d' % i] = (shockwave(i), 11, 12)
    return f


# chest core centre relative to the origin for a pose (body bottom by)
def core_offset(pose):
    by = POSES[pose][0]
    return (-1, by - 40 + 21)


if __name__ == '__main__':
    fr = frames()
    keys = ['mech_yuru_0', 'mech_yuru_1', 'mech_yuru_2', 'mech_yuru_3', 'mech_ezme', 'mech_comel',
            'mech_zipla', 'mech_x']
    out = Image.new('RGBA', (4 * 160, 2 * 150), (40, 30, 34, 255))
    for i, k in enumerate(keys):
        im, ox, oy = fr[k]
        bx, byy = (i % 4) * 160 + 80, (i // 4) * 150 + 140
        out.alpha_composite(im, (bx - ox, byy - oy))
        c, cx, cy = fr['mech_core_0' if k != 'mech_x' else 'mech_core_2']
        dx, dy = core_offset(k[5:])
        out.alpha_composite(c, (bx + dx - cx, byy + dy - cy))
    s, sx, sy = fr['sok_0']
    out.alpha_composite(s, (40 - sx, 140 - sy))
    out.resize((out.size[0] * 2, out.size[1] * 2), Image.NEAREST).save(
        '/tmp/claude-0/-home-claude/8bde4b43-c482-52a6-8885-4cf5aa82d887/scratchpad/boss2.png')
    print(core_offset('yuru_0'))
