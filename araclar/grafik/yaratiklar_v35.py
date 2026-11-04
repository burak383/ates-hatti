"""v3.5, 2. aşama: the hive's creatures (game/enemies/yaratik.gd) for the
sprite atlas. Sources in kaynak/v35/yaratik (credits in KAYNAKLAR.txt):

  yengec    "Warped Caves" crab (ansimuz, CC0)            yengec_0..3
  sicrayan  "Warped Caves" jumper (ansimuz, CC0)          sicrayan_dur_0..3, sicrayan_zipla
  ahtapot   "Warped Caves" octopus (ansimuz, CC0)         ahtapot_0..3
  salyangoz spit-snail (surt / Emcee Flesher, CC0/CC-BY)  salyangoz_dur_0..3, salyangoz_tukur_0..9
  solucan   worm (Calciumtrice / Emcee Flesher, CC-BY)    tsolucan_cik_0..9, tsolucan_isir_0..5
  kurbaga   frogman (Redshrike, Evert, Puffalotti, CC-BY) kurbaga_yuru_0..5, kurbaga_atak_0..3
  balik     "Underwater Diving" fish (ansimuz, CC0)       balik_0..3, mayin
  spor      drawn here: a floating spore that bursts      spor_0..3
  yumurta   drawn here: an egg cluster that hatches       yumurta_0..3, yumurta_acik

Every creature stands (or is centred, for the floating ones) like the other
enemies: the bottom row at pos.y + 15.

    import yaratiklar_v35; yaratiklar_v35.frames() -> {key: (image, ox, oy)}
"""
import math
import os

from PIL import Image, ImageDraw

import piksel_cila

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, 'kaynak', 'v35', 'yaratik')
FOOT = 15


def _img(n):
    return Image.open(os.path.join(SRC, n)).convert('RGBA')


def _kes(im, x, y, w, h):
    f = im.crop((x, y, x + w, y + h))
    b = f.getbbox()
    return f, b


def _ayak(f, flip=False):
    """(frame, ox, oy) with the frame's lowest opaque row on the feet line."""
    if flip:
        f = f.transpose(Image.FLIP_LEFT_RIGHT)
    b = f.getbbox() or (0, 0, f.width, f.height)
    return f, f.width // 2, b[3] - 1 - FOOT


def _orta(f, flip=False):
    if flip:
        f = f.transpose(Image.FLIP_LEFT_RIGHT)
    return f, f.width // 2, f.height // 2


def spor(i):
    im = Image.new('RGBA', (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    r = 5 + (1 if i in (1, 2) else 0)
    d.ellipse([8 - r - 1, 8 - r - 1, 8 + r + 1, 8 + r + 1], fill=(30, 8, 40, 255))
    d.ellipse([8 - r, 8 - r, 8 + r, 8 + r], fill=(150, 60, 190, 255))
    d.ellipse([8 - r + 2, 8 - r + 1, 8 + r - 2, 8 + r - 3], fill=(200, 110, 230, 255))
    for k in range(6):
        a = k / 6 * math.tau + i * 0.4
        d.point((8 + math.cos(a) * (r + 1), 8 + math.sin(a) * (r + 1)), fill=(240, 180, 255, 255))
    d.point((6, 6), fill=(255, 240, 255, 255))
    return im


def yumurta(i, acik=False):
    im = Image.new('RGBA', (34, 26), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([2, 18, 32, 26], fill=(50, 14, 50, 255))          # the slime it sits in
    puls = [0, 1, 2, 1][i]
    for k, (cx, cy, r) in enumerate(((10, 15, 7), (24, 15, 7), (17, 10, 8))):
        rr = r + (puls if k == 2 else 0)
        d.ellipse([cx - rr - 1, cy - rr - 1, cx + rr + 1, cy + rr + 1], fill=(40, 10, 40, 255))
        if acik and k == 2:
            d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=(90, 20, 60, 255))
            d.ellipse([cx - 3, cy - 3, cx + 3, cy + 3], fill=(255, 120, 200, 255))
            continue
        d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=(130, 70, 130, 255))
        d.ellipse([cx - rr + 2, cy - rr + 1, cx + rr - 3, cy + rr - 4], fill=(170, 110, 170, 255))
        d.ellipse([cx - 2, cy - 1, cx + 2, cy + 3], fill=(255, 150, 230, 255 if puls else 180))
    return piksel_cila.isle(im, 'organik', 0.9, seed=3, dis_hat=False)   # v3.6 pixel finish


def frames():
    f = {}
    crab = _img('magara_crab-walk.png')
    for i in range(4):
        f['yengec_%d' % i] = _ayak(crab.crop((i * 48, 0, i * 48 + 48, 32)))
    jd = _img('magara_jumper-idle.png')
    for i in range(4):
        f['sicrayan_dur_%d' % i] = _ayak(jd.crop((i * 47, 0, i * 47 + 47, 32)))
    f['sicrayan_zipla'] = _ayak(_img('magara_jumper-jump.png'))
    oc = _img('magara_octopus.png')
    for i in range(4):
        f['ahtapot_%d' % i] = _orta(oc.crop((i * 28, 0, i * 28 + 28, 37)))
    sn = _img('surt-emceeflesher-spitsnail-alpha_0.png')
    for i in range(4):
        f['salyangoz_dur_%d' % i] = _ayak(sn.crop((i * 32, 0, i * 32 + 32, 32)), True)
    for i in range(10):
        f['salyangoz_tukur_%d' % i] = _ayak(sn.crop((i * 32, 32, i * 32 + 32, 64)), True)
    w = _img('calciumtrice-emceeflesher-worm-alpha.png')
    for i in range(10):
        f['tsolucan_cik_%d' % i] = _ayak(w.crop((i * 32, 0, i * 32 + 32, 32)))
    for i in range(6):
        f['tsolucan_isir_%d' % i] = _ayak(w.crop((i * 32, 32, i * 32 + 32, 64)))
    fr = _img('redshrike-evert-pufalotti-frogman-pal2-alpha.png')
    for i in range(6):
        f['kurbaga_yuru_%d' % i] = _ayak(fr.crop((i * 80, 0, i * 80 + 80, 40)), True)
    for i in range(4):
        f['kurbaga_atak_%d' % i] = _ayak(fr.crop((i * 80, 40, i * 80 + 80, 80)), True)
    fish = _img('deniz_fish.png')
    for i in range(4):
        f['balik_%d' % i] = _orta(fish.crop((i * 32, 0, i * 32 + 32, 32)))
    f['mayin'] = _orta(_img('deniz_mine.png'))
    for i in range(4):
        f['spor_%d' % i] = _orta(spor(i))
        f['yumurta_%d' % i] = _ayak(yumurta(i))
    f['yumurta_acik'] = _ayak(yumurta(0, True))
    return f


if __name__ == '__main__':
    fr = frames()
    out = Image.new('RGBA', (12 * 90, (len(fr) // 12 + 1) * 70), (52, 60, 84, 255))
    d = ImageDraw.Draw(out)
    for i, (k, (im, ox, oy)) in enumerate(sorted(fr.items())):
        cx, cy = (i % 12) * 90 + 45, (i // 12) * 70 + 40
        out.alpha_composite(im, (cx - ox, cy - oy))
        d.line([cx - 20, cy + FOOT, cx + 20, cy + FOOT], fill=(255, 255, 0, 120))
    out.resize((out.width * 2, out.height * 2), Image.NEAREST).save(
        os.path.join(os.environ.get('TMPDIR', '/tmp'), 'yaratiklar_v35.png'))
    print(len(fr), 'kare')
