"""12.27: kullanıcının Nano Banana ile çizdiği bitkiler (nano1227/bitki.jpg) -> assets/hd/dekor/*.png (8 px = 1 birim, tabanı altta).
   python3 araclar/grafik/hd_oto/bitki.py   (torch gerekir, bkz. sr.py)"""
import os
import cv2
import numpy as np
from scipy import ndimage as nd
import sr

Y = os.path.dirname(os.path.abspath(__file__))
KOK = os.path.join(Y, '..', '..', '..')
# ad: (kutu, oyundaki en büyük boy, bundan küçük kapalı boşluk doldurulur)
BITKI = {'kaktus_incir': ((24, 60, 396, 372), 66, 260), 'kaktus': ((506, 30, 740, 390), 120, 1e9), 'agav': ((850, 74, 1226, 372), 81, 260),
         'cam': ((76, 434, 340, 800), 119, 260), 'kuru_agac': ((444, 436, 802, 802), 110, 1e9), 'mercan': ((868, 474, 1208, 770), 58, 260)}


def main():
    im = cv2.imread(os.path.join(Y, 'nano1227/bitki.jpg'))
    m = sr.model('RealESRGAN_x4plus_anime_6B')
    for ad, ((x0, y0, x1, y1), boy, bosluk) in BITKI.items():
        k = sr.buyut(m, im[y0:y1, x0:x1, ::-1].copy())[..., ::-1].astype(np.float32)
        z = np.median(np.concatenate([k[:20].reshape(-1, 3), k[:, :20].reshape(-1, 3), k[:, -20:].reshape(-1, 3)]), 0)
        # Gri zemin renksizdir ve parlaklığı bellidir: iki ölçüden biri bile uzaksa bitkidir.
        d = k - z
        renk = (k.max(2) - k.min(2)) - (z.max() - z.min())
        fark = np.maximum(np.abs(d).max(2), renk * 1.3)
        a = np.clip((cv2.GaussianBlur(fark, (0, 0), 1.0) - 15) / 16, 0, 1)
        g = a > 0.5
        e, n = nd.label(nd.binary_dilation(g, iterations=3))
        b = nd.sum(g, e, range(1, n + 1))
        a *= np.isin(e, 1 + np.flatnonzero(b > 0.004 * b.max()))
        dolu = nd.binary_fill_holes(g)
        delik = dolu & ~g
        e, n = nd.label(delik)                      # gölgeli gövde zemin grisine yakındır, dal araları açık kalır
        b = nd.sum(delik, e, range(1, n + 1))
        a = np.maximum(a, np.isin(e, 1 + np.flatnonzero(b < bosluk)))
        c = z + d / np.maximum(a, 0.35)[..., None]  # kenardaki gri sızıntı
        y, x = np.where(a > 0.5)
        s = slice(y.min(), y.max() + 1), slice(x.min(), x.max() + 1)
        r = np.dstack([np.clip(np.where(a[..., None] > 0.98, k, c), 0, 255) * a[..., None], a * 255])[s]
        h = boy * 8
        p = cv2.resize(r.astype(np.float32), (round(r.shape[1] * h / r.shape[0]), h), interpolation=cv2.INTER_AREA)
        q = p[..., 3:]
        cv2.imwrite(os.path.join(KOK, f'assets/hd/dekor/{ad}.png'), np.dstack([np.clip(p[..., :3] * 255 / np.maximum(q, 1), 0, 255), q]).astype(np.uint8))


main()
