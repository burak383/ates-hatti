"""v5.7: tek bir SD sprite'ından patron şeritleri (Idle, Walk, Attack; 6'şar
kare) üretir: kare kare hafif salınım, Attack'ta namlu parlaması.

    from serit_yap import serit_yap
    serit_yap('tank.png', 'assets/v57/patron/buzul_tanki', F=240, ofset=(12, 83),
              namlular=[(226, 145)], ucan=False)
"""
import os
from PIL import Image, ImageDraw


def serit_yap(kaynak, klasor, F, ofset, namlular=(), ucan=False, sabit=False):
    os.makedirs(klasor, exist_ok=True)
    art = Image.open(kaynak).convert('RGBA')
    for anim in ('Idle', 'Walk', 'Attack'):
        s = Image.new('RGBA', (F * 6, F), (0, 0, 0, 0))
        for i in range(6):
            dy = 0 if sabit else ([0, -1, -2, -1, 0, 1][i] if ucan else (1 if (i // 2) % 2 else 0))
            f = Image.new('RGBA', (F, F), (0, 0, 0, 0))
            f.alpha_composite(art, (ofset[0], ofset[1] + dy))
            if anim == 'Attack' and i % 3 == 0:
                d = ImageDraw.Draw(f)
                for (mx, my) in namlular:
                    d.ellipse((mx - 5, my - 5 + dy, mx + 5, my + 5 + dy), fill=(255, 214, 110, 255))
                    d.ellipse((mx - 2, my - 2 + dy, mx + 2, my + 2 + dy), fill=(255, 255, 255, 255))
            s.alpha_composite(f, (i * F, 0))
        s.save(os.path.join(klasor, anim + '.png'))
    # v5.9: ölüm şeridi (7 kare): sarsılarak kararır, son karelerde söner
    s = Image.new('RGBA', (F * 7, F), (0, 0, 0, 0))
    for i in range(7):
        f = Image.new('RGBA', (F, F), (0, 0, 0, 0))
        k = karart(art, 1.0 - i * 0.09, 1.0 if i < 4 else 1.0 - (i - 3) * 0.25)
        f.alpha_composite(k, (ofset[0] + [0, 2, -2, 3, -3, 1, 0][i], ofset[1] + i * 2))
        s.alpha_composite(f, (i * F, 0))
    s.save(os.path.join(klasor, 'Death.png'))
    print('şerit', klasor)


def karart(art, parlak, alfa=1.0):
    import numpy as np
    a = np.asarray(art).astype(np.float32)
    a[:, :, :3] *= parlak
    a[:, :, 3] *= alfa
    return Image.fromarray(a.clip(0, 255).astype('uint8'), 'RGBA')


def _elips(H, W, kutu):
    import numpy as np
    x, y, w, h = kutu
    yy, xx = np.mgrid[0:H, 0:W]
    cx, cy = x + w / 2.0, y + h / 2.0
    return ((xx - cx) / (w / 2.0)) ** 2 + ((yy - cy) / (h / 2.0)) ** 2


def hasar_yap(kaynak, cikis, sondur=(), parlat=(), kizart=(), catlak=8, tohum=1):
    """Hasarlı hali (kutular kaynak resmin koordinatlarında, elips olarak):
    `sondur` kömür karası, `kizart` yanık et (koyu kırmızı, kenarı yumuşak),
    `parlat` içindeki koyu yarıklar akkor parlar; gövdeye çatlaklar."""
    import random
    import numpy as np
    from scipy import ndimage
    rnd = random.Random(tohum)
    art = Image.open(kaynak).convert('RGBA')
    a = np.asarray(art).astype(np.float32)
    H, W = a.shape[:2]
    dolu = a[:, :, 3] > 0
    gurultu = np.random.RandomState(tohum).rand(H, W) * 0.35
    for kutu in sondur:
        m = (_elips(H, W, kutu) + gurultu * 0.5) < 1.0
        a[m, :3] = a[m, :3] * 0.2 + np.array([16, 12, 14]) * 0.8
    for kutu in kizart:
        e = _elips(H, W, kutu) + gurultu
        g = np.clip((1.15 - e) * 2.5, 0, 0.7)[:, :, None]
        a[:, :, :3] = a[:, :, :3] * (1 - g) + (a[:, :, :3] * np.array([0.45, 0.22, 0.24])) * g
    for kutu in parlat:
        m = _elips(H, W, kutu) < 1.0
        l = a[:, :, :3].mean(axis=2) / 255.0
        yarik = m & (l < 0.42) & dolu
        e = np.clip(_elips(H, W, kutu), 0, 1)
        renk = np.stack([np.full_like(e, 255), 235 - 110 * e, 170 - 140 * e], axis=2)
        a[yarik, :3] = renk[yarik]
    out = Image.fromarray(a.clip(0, 255).astype('uint8'), 'RGBA')
    d = ImageDraw.Draw(out)
    ic = ndimage.binary_erosion(dolu, iterations=4)
    ys, xs = np.nonzero(ic)
    for _ in range(catlak):
        i = rnd.randrange(len(xs))
        x, y = int(xs[i]), int(ys[i])
        for _ in range(rnd.randint(4, 8)):
            nx, ny = x + rnd.randint(-6, 6), y + rnd.randint(-6, 6)
            if 0 <= nx < W and 0 <= ny < H and ic[ny, nx]:
                d.line((x, y, nx, ny), fill=(14, 10, 14, 255))
                if rnd.random() < 0.4:
                    d.point((nx + 1, ny), fill=(255, 150, 60, 255))
                x, y = nx, ny
    out.save(cikis)


def parlat_goz(kaynak, cikis, kutular, renk=(255, 50, 40)):
    """Gözlerdeki kırmızımsı pikselleri parlatır (ortası açık)."""
    import numpy as np
    art = Image.open(kaynak).convert('RGBA')
    a = np.asarray(art).astype(np.float32)
    H, W = a.shape[:2]
    for kutu in kutular:
        e = _elips(H, W, kutu)
        m = (e < 1.0) & (a[:, :, 0] > a[:, :, 1] + 25) & (a[:, :, 3] > 0)
        t = np.clip(1.0 - e, 0, 1)[:, :, None]
        hedef = np.array(renk, np.float32) * (1 - t) + np.array([255, 230, 210], np.float32) * t
        a[m, :3] = hedef[m]
    Image.fromarray(a.clip(0, 255).astype('uint8'), 'RGBA').save(cikis)


def kutulari_ciz(kaynak, cikis, F, ofset, kutular, capa):
    art = Image.open(kaynak).convert('RGBA')
    f = Image.new('RGBA', (F, F), (40, 90, 80, 255))
    f.alpha_composite(art, ofset)
    d = ImageDraw.Draw(f)
    for ad, (x, y, w, h), (mx, my) in kutular:
        d.rectangle((x, y, x + w, y + h), outline=(255, 60, 60, 255))
        d.ellipse((mx - 2, my - 2, mx + 2, my + 2), fill=(255, 255, 0, 255))
        d.text((x, y - 10), ad, fill=(255, 255, 255, 255))
    d.line((capa[0] - 6, capa[1], capa[0] + 6, capa[1]), fill=(0, 255, 255, 255))
    d.line((capa[0], capa[1] - 6, capa[0], capa[1] + 6), fill=(0, 255, 255, 255))
    f.resize((F * 2, F * 2), Image.NEAREST).save(cikis)
