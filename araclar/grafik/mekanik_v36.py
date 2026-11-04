"""v3.6: pictures of the new level mechanics (assets/v36/mekanik/):

  merdiven.png   a ladder cell ("|"), 16x16, repeats downwards
  ip.png         a rope cell (":"), 16x16
  asansor.png    the lift / moving platform, 48x16 (3 cells), from the
                 CraftPix "Industrial Zone" catwalk plates
  bant.png       conveyor belt ("<" ">"): 4 frames (rows) of 4 cells:
                 left end, middle a, middle b, right end
  pres_kolon.png the press's piston (repeats), pres_bas.png its head
                 (from the pack's "Hammer")

    python3 mekanik_v36.py
"""
import os

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, 'kaynak', 'v36', 'endustri')
OUT = os.path.join(HERE, '..', '..', 'assets', 'v36', 'mekanik')
T = 16


def tile(n):
    return Image.open(os.path.join(SRC, '1 Tiles', 'IndustrialTile_%02d.png' % n)).convert('RGBA')


def anim(n):
    return Image.open(os.path.join(SRC, '4 Animated objects', n + '.png')).convert('RGBA')


def merdiven():
    im = Image.new('RGBA', (T, T), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    koyu, orta, acik, parla = (24, 22, 40), (88, 104, 140), (150, 170, 205), (210, 225, 245)
    for x in (2, 12):                       # rails with a lit left edge
        d.rectangle([x - 1, 0, x + 2, 15], fill=koyu)
        d.rectangle([x, 0, x + 1, 15], fill=orta)
        d.line([x, 0, x, 15], fill=acik)
    for y in (3, 11):                       # rungs
        d.rectangle([3, y - 1, 12, y + 1], fill=koyu)
        d.line([4, y, 11, y], fill=acik)
        d.point((5, y), fill=parla)
    return im


def ip():
    im = Image.new('RGBA', (T, T), (0, 0, 0, 0))
    px = im.load()
    renk = [(70, 46, 30), (150, 110, 64), (200, 160, 100), (110, 76, 44)]
    for y in range(T):
        for x in range(6, 10):
            k = (x + y) % 4                 # a twisted strand
            px[x, y] = renk[k] + (255,)
        px[5, y] = (30, 20, 16, 255)
        px[10, y] = (30, 20, 16, 255)
    return im


def asansor():
    im = Image.new('RGBA', (48, T), (0, 0, 0, 0))
    for i, (n, half) in enumerate(((77, 0), (78, 0), (79, 1))):
        im.alpha_composite(tile(n).crop((half * T, 0, half * T + T, T)), (i * T, 0))
    # warning lights at both ends
    d = ImageDraw.Draw(im)
    for x in (4, 43):
        d.rectangle([x, 3, x + 1, 4], fill=(255, 190, 60, 255))
    return im


def bant():
    l, m, r = anim('Transporter1'), anim('Transporter2'), anim('Transporter3')
    out = Image.new('RGBA', (4 * T, 4 * T), (0, 0, 0, 0))
    for f in range(4):
        out.alpha_composite(l.crop((f * 32, 0, f * 32 + T, T)), (0, f * T))
        out.alpha_composite(m.crop((f * 32, 0, f * 32 + T, T)), (T, f * T))
        out.alpha_composite(m.crop((f * 32 + T, 0, f * 32 + 32, T)), (2 * T, f * T))
        out.alpha_composite(r.crop((f * 32 + T, 0, f * 32 + 32, T)), (3 * T, f * T))
    return out


def pres():
    h = anim('Hammer').crop((0, 0, 32, 64))
    return h.crop((0, 0, 32, 8)), h.crop((0, 10, 32, 32))


def build():
    os.makedirs(OUT, exist_ok=True)
    merdiven().save(os.path.join(OUT, 'merdiven.png'))
    ip().save(os.path.join(OUT, 'ip.png'))
    asansor().save(os.path.join(OUT, 'asansor.png'))
    bant().save(os.path.join(OUT, 'bant.png'))
    k, b = pres()
    k.save(os.path.join(OUT, 'pres_kolon.png'))
    b.save(os.path.join(OUT, 'pres_bas.png'))
    print('mekanik_v36: tamam')


if __name__ == '__main__':
    build()
