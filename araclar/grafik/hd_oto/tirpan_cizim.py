"""12.57: Tırpan'ın çizilmiş pozları (poz/kaynak/tr_a, tr_b, tr_h.jpg) HD şeritlerdeki kareleri değiştirir.

   python3 araclar/grafik/hd_oto/tirpan_cizim.py KLASOR       KLASOR: sr.py ile büyütülmüş tr_*.png

Kutular ve vuruş kareleri özgün şeritten okunur, burada yalnız görüntü değişir. Her çizim ön ayağının ucundan yerine
oturur. Kareler arası hareket haritası (akis.py ile aynı biçim) iki kareden DIS ile ölçülür; çok farklı karelerde 0."""
import os
import sys

import cv2
import numpy as np

HD = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'assets', 'hd', 'serit', 'tirpan')
KARE, OLCEK = 1152, 0.4665                          # kare boyu; 4096'lık sayfadan kareye
AYAK = {'at': (227, 485), 'zirve': (690, 485), 'on': (176, 995), 'hazir': (688, 995),       # tr_a: ön ayağın ucu (1024'lük)
        'indi': (176, 483), 'surt': (687, 483), 'kalkti': (176, 995), 'bekle': (687, 995),  # tr_b
        'cek': (176, 484), 'uzan': (690, 485), 'sarsil': (192, 996), 'yikil': (688, 995)}   # tr_h
SERIT = {'Prepare': ['kalkti', 'at', 'at'], 'Attack': ['zirve', 'on', 'indi', 'surt', 'kalkti', 'bekle'],
         'WalkAttack': ['zirve', 'on', 'indi', 'surt', 'kalkti', 'bekle'], 'Prepare3': ['bekle', 'cek', 'cek'],
         'Attack3': ['cek', 'uzan', 'uzan', 'uzan', 'uzan', 'cek'], 'Hasar': ['sarsil', 'sarsil', 'kalkti', 'bekle'],
         'Death': ['sarsil', 'sarsil', 'yikil', 'yikil', 'yikil']}
N, HESAP, ARALIK, KOPUK = 72, 256, 0.125, 0.12


def ayikla(c):
    p = c.astype(np.float32)
    fark = p[..., 1] - np.maximum(p[..., 0], p[..., 2])
    a = np.where(fark < 28, 1, np.clip(1 - (fark - 28) / 150, 0, 1))
    renk = np.where(a[..., None] > .03, (p - np.float32([0, 255, 0]) * (1 - a[..., None])) / np.maximum(a[..., None], .03), 0)
    renk[..., 1] = np.minimum(renk[..., 1], np.maximum(renk[..., 0], renk[..., 2]))
    _, et, ist, _ = cv2.connectedComponentsWithStats((a > .3).astype(np.uint8))
    a *= cv2.dilate((et == 1 + np.argmax(ist[1:, 4])).astype(np.float32), np.ones((9, 9)))
    return np.dstack([renk.clip(0, 255) * a[..., None], a * 255])           # renk alfayla çarpılı


def kucuk(k):
    p = cv2.resize(k.astype(np.float32), (HESAP, HESAP), interpolation=cv2.INTER_AREA)
    return cv2.cvtColor((p[..., :3] * p[..., 3:] / 255 + 120 * (1 - p[..., 3:] / 255)).clip(0, 255).astype(np.uint8), cv2.COLOR_BGR2GRAY), p[..., 3]


def main(klasor):
    im = cv2.imread(os.path.join(HD, 'Idle.webp'), -1)[:, :KARE, 3] > 100
    y, x = np.where(im)
    taban = y.max()
    sira = np.where(im[taban - 12])[0]
    ayak = np.median(sira[np.abs(sira - 400) < 90]) if (np.abs(sira - 400) < 90).any() else 405     # özgün karede aynı ayak
    poz = {}
    for i, (ad, (ax, ay)) in enumerate(AYAK.items()):
        s = cv2.imread(os.path.join(klasor, 'tr_%s.png' % 'abh'[i // 4]))
        x0, y0 = i % 2 * 2048, i // 2 % 2 * 2048
        T = np.float32([[OLCEK, 0, ayak - (ax * 4 - x0) * OLCEK], [0, OLCEK, taban - (ay * 4 - y0) * OLCEK]])
        c = cv2.warpAffine(ayikla(s[y0:y0 + 2048, x0:x0 + 2048]), T, (KARE, KARE), flags=cv2.INTER_AREA)
        c[..., :3] *= 255 / np.maximum(c[..., 3:], 1)
        poz[ad] = c.clip(0, 255).astype(np.uint8)
        kenar = max(c[0, :, 3].max(), c[:, 0, 3].max(), c[:, -1, 3].max())
        print(ad, 'KENARA TAŞIYOR' if kenar > 60 else 'tamam')
    cv2.imwrite(os.path.join(HD, 'Savur_ara.webp'), poz['hazir'], [cv2.IMWRITE_WEBP_QUALITY, 92])      # savurmada 1. ve 2. kare arası
    dis = cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM)
    dis.setFinestScale(0)
    my, mx = np.mgrid[0:HESAP, 0:HESAP].astype(np.float32)
    for ad, L in SERIT.items():
        yol = os.path.join(HD, ad + '.webp')
        s = cv2.imread(yol, -1)
        for i, p in enumerate(L):
            s[:, i * KARE:(i + 1) * KARE] = poz[p]
        cv2.imwrite(yol, s, [cv2.IMWRITE_WEBP_QUALITY, 92])
        k = [kucuk(s[:, i * KARE:(i + 1) * KARE]) for i in range(s.shape[1] // KARE)]
        son = []
        for i, (a, aa) in enumerate(k):
            b, ba = k[(i + 1) % len(k)]
            f = dis.calc(a, b, None) / 2
            g = [cv2.remap(v, mx + yon * f[..., 0], my + yon * f[..., 1], cv2.INTER_LINEAR) for v, yon in ((aa, -1), (ba, 1))]
            f = np.dstack([-f, f]) / HESAP / ARALIK
            f = cv2.resize(cv2.GaussianBlur(f, (0, 0), 2), (N, N), interpolation=cv2.INTER_AREA)
            uyar = (abs(g[0] - g[1]) > 128).sum() <= KOPUK * (np.maximum(*g) > 60).sum() and abs(f).max() < 1
            son.append((f * 127 + 128).clip(1, 255).astype(np.uint8) if uyar else np.zeros((N, N, 4), np.uint8))
        print(ad, ''.join('~' if q.any() else '|' for q in son))
        cv2.imwrite(yol[:-5] + '_akis.png', np.hstack(son)[..., [2, 1, 0, 3]])


main(sys.argv[1])
