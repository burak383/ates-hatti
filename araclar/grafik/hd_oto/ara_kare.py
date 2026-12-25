"""12.28: HD düşman karelerinin arasına RIFE ile iki ara kare (yalnız HD görünüm; retro kareler değişmez).

   pip install rife-ncnn-vulkan-python-tntwise ; model: github.com/nihui/rife-ncnn-vulkan 20221029 paketindeki rife-v4.6
   python3 araclar/grafik/hd_oto/ara_kare.py MODEL_DIZINI

Çıktı: assets/hd/oto/<ad>_ara.webp (oto.json'a da yazılır), assets/hd/<atlas>_ara.webp ve tablo game/ara_kare.json:
  ad -> {"boy": [genişlik, yükseklik], "capa": [x, y], "cift": {"A>B": ilk hücre}}, satır başına SUTUN hücre.
oto dizilerinde ölçüler oyun birimidir; piyade, nobet ve mekanikte asıl atlasın pikselidir."""
import json
import os
import pathlib
import sys

import cv2
import numpy as np
import rife_ncnn_vulkan_python.rife_ncnn_vulkan as R

Y = os.path.dirname(os.path.abspath(__file__))
HD = os.path.join(Y, '..', '..', '..', 'assets', 'hd')
ORAN = (0.36, 0.7)       # ara karelerin yeri (yavaşlayarak varır)
SUTUN = 8


def zincir(ad, sira, dongu=True):
    s = list(sira) + ([sira[0]] if dongu else [])
    return [(f'{ad}_{a}', f'{ad}_{b}') for a, b in zip(s, s[1:]) if a != b]


OTO = {
    'yengec_yuru': zincir('yengec_yuru', range(8)), 'yengec_saldiri': zincir('yengec_saldiri', range(2, 8), False),
    'yengec_olum': zincir('yengec_olum', range(10), False),
    'uzayli_yuru': zincir('uzayli_yuru', range(6)), 'uzayli_dur': zincir('uzayli_dur', range(4)),
    'sicrayan_bekle': zincir('sicrayan_bekle', range(6)), 'sicrayan_isir': zincir('sicrayan_isir', range(6)),
    'sicrayan_ziplama': zincir('sicrayan_ziplama', range(1, 8), False), 'sicrayan_olum': zincir('sicrayan_olum', range(9), False),
    'ahtapot_bekle': zincir('ahtapot_bekle', range(6)), 'ahtapot_saldiri': zincir('ahtapot_saldiri', range(6), False),
    'ahtapot_olum': zincir('ahtapot_olum', range(8), False),
    'salyangoz_yuru': zincir('salyangoz_yuru', range(4)), 'salyangoz_saldiri': zincir('salyangoz_saldiri', range(8), False),
    'salyangoz_olum': zincir('salyangoz_olum', range(8), False),
    'kurbaga_hareket': zincir('kurbaga_hareket', [0, 1, 4, 5]) + zincir('kurbaga_hareket', [2, 3, 4], False),
    'kurbaga_ates': zincir('kurbaga_ates', range(6), False), 'kurbaga_olum': zincir('kurbaga_olum', range(8), False),
    'solucan_hareket': zincir('solucan_hareket', range(10), False) + zincir('solucan_hareket', [6, 5, 4], False),
    'balik_ziplama': zincir('balik_ziplama', range(9), False), 'spor_ucus': zincir('spor_ucus', range(4)),
    'spor_olum': zincir('spor_olum', range(6), False), 'yumurta_bekle': zincir('yumurta_bekle', range(4)),
    'yumurta_catla': zincir('yumurta_catla', range(6), False), 'yumurta_olum': zincir('yumurta_olum', range(6), False),
    'mayin_nabiz': zincir('mayin_nabiz', [0, 1, 2, 3, 2, 1]),
}
KOS = [0, 4, 6, 7, 2, 1, 3, 5]
ATLAS = {
    'piyade': [*zip(KOS, KOS[1:] + KOS[:1]), (8, 9), (9, 10), (10, 11), (11, 12), (13, 14), (14, 13), (13, 12), (12, 13),
               *[(k, j) for k in KOS for j in (8, 13)], *[(j, k) for k in KOS for j in (12, 13)]],
    'nobet': [*zip(range(7), range(1, 8)), (7, 0), (14, 15), (15, 14), (11, 14), (14, 11), (15, 11), (11, 13), (13, 11),
              (11, 10), (10, 11), (10, 9), (9, 10), (9, 8), (8, 9), (11, 12), (12, 11)],
    'mekanik': [(0, 1), (1, 2), (2, 3), (3, 0), (4, 5), (4, 6), (5, 6), (5, 7), (6, 7), (7, 0), (7, 1), (7, 2), (7, 3),
                (0, 4), (1, 4), (2, 4), (3, 4), (8, 9), (9, 10), (10, 11), (11, 8), (8, 12), (9, 12), (10, 12), (11, 12),
                (12, 13), (13, 14), (13, 15), (14, 15), (15, 8), (15, 9), (15, 10), (15, 11)],
}
NOBET = [(55, 117), (181, 117), (307, 117), (432, 117), (55, 242), (181, 242), (298, 242), (424, 242),
         (48, 370), (171, 370), (295, 370), (420, 370), (43, 493), (166, 493), (297, 493), (435, 493)]
MAKINE = [(55, 48), (180, 48), (305, 48), (430, 48), (56, 172), (183, 173), (308, 174), (431, 172),
          (60, 302), (184, 302), (309, 302), (434, 302), (60, 431), (184, 431), (309, 431), (434, 431)]
EKSEN = [140, 448, 770, 1090, 146, 459, 778, 1091, 133, 455, 764, 1083, 136, 428, 727, 1060]
TABAN = [302, 302, 302, 301, 613, 611, 613, 613, 932, 925, 886, 914, 1240, 1240, 1240, 1240]
KUCUK = 0.7              # ara kare 30-50 ms görünür, bellek için küçük (oto: 5 piksel = 1 birim)


class Rife(R.Rife):
    def _load(self, model, model_dir=None):
        super()._load(model, pathlib.Path(sys.argv[1]))


_r = {}


def ara(a, b, t):
    k = a.shape[:2]
    if k not in _r:
        _r[k] = Rife(gpuid=-1, model='rife-v4.6', width=k[1], height=k[0], num_threads=2)
    return _r[k].process_cv2(a.copy(), b.copy(), timestep=t)


Z1, Z2 = np.float32([215, 90, 50]), np.float32([60, 150, 235])


def karistir(a, b, t):
    """İki ayrı zemin üstünde ara kare üretir; aradaki fark saydamlığı verir, zemin renge sızmaz."""
    def uste(z):
        def k(c):
            al = c[..., 3:].astype(np.float32) / 255
            return (c[..., :3] * al + z * (1 - al)).astype(np.uint8)
        return ara(k(a), k(b), t).astype(np.float32)
    g1, g2 = uste(Z1), uste(Z2)
    z = Z1 - Z2
    al = 1 - np.clip(((g1 - g2) @ z) / (z @ z), 0, 1)
    al = np.clip((al - 0.06) / 0.88, 0, 1)
    k = al[..., None]
    p = np.clip((g1 - (1 - k) * Z1 + g2 - (1 - k) * Z2) / 2, 0, 255 * k)
    renk = np.clip(p / np.maximum(k, 1e-3), 0, 255)
    ic = (al > 0.85).astype(np.float32)          # yarı saydam ize gövdenin kendi rengi verilir
    yay = cv2.GaussianBlur(ic, (0, 0), 3)[..., None]
    govde = cv2.GaussianBlur(renk * ic[..., None], (0, 0), 3) / np.maximum(yay, 1e-3)
    pay = np.clip((0.8 - k) * 4, 0, 1) * np.clip(yay * 6, 0, 1)
    return np.dstack([renk * (1 - pay) + govde * pay, al * 255]).astype(np.uint8)


def kaydet(ad, kareler, ciftler, birim, kucuk=1.0):
    """kareler: ad -> (BGRA, çapa x, çapa y) piksel. Hepsi ortak çapalı tuvale oturur."""
    g = [v for k, v in kareler.items()]
    sol, ust = max(v[1] for v in g), max(v[2] for v in g)
    sag, alt = max(v[0].shape[1] - v[1] for v in g), max(v[0].shape[0] - v[2] for v in g)
    kat = birim
    W, H = [int(np.ceil((x + 6) / kat) * kat) for x in (sol + sag, ust + alt)]
    cx, cy = [int(np.ceil((v + 2) / kat) * kat) for v in (sol, ust)]
    W, H = max(W, cx + int(np.ceil((sag + 2) / kat) * kat)), max(H, cy + int(np.ceil((alt + 2) / kat) * kat))
    P = 32
    tw, th = -(-W // P) * P, -(-H // P) * P

    def tuval(v):
        im, ax, ay = v
        M = np.float32([[1, 0, cx - ax], [0, 1, cy - ay]])
        p = im.astype(np.float32)
        p[..., :3] *= p[..., 3:] / 255
        p = cv2.warpAffine(p, M, (tw, th), flags=cv2.INTER_LINEAR)
        p[..., :3] = np.where(p[..., 3:] > 0, p[..., :3] * 255 / np.maximum(p[..., 3:], 1), 0)
        return np.clip(p, 0, 255).astype(np.uint8)
    t = {k: tuval(v) for k, v in kareler.items()}
    hucre, cift = [], {}
    for a, b in ciftler:
        cift[f'{a}>{b}'] = len(hucre)
        hucre += [karistir(t[a], t[b], u)[:H, :W] for u in ORAN]
    hw, hh = round(W * kucuk), round(H * kucuk)
    if kucuk != 1.0:
        def kucult(c):
            p = c.astype(np.float32)
            p[..., :3] *= p[..., 3:] / 255
            p = cv2.resize(p, (hw, hh), interpolation=cv2.INTER_AREA)
            p[..., :3] = np.where(p[..., 3:] > 0, p[..., :3] * 255 / np.maximum(p[..., 3:], 1), 0)
            return np.clip(p, 0, 255).astype(np.uint8)
        hucre = [kucult(c) for c in hucre]
    satir = -(-len(hucre) // SUTUN)
    son = np.zeros((satir * hh, min(SUTUN, len(hucre)) * hw, 4), np.uint8)
    for i, c in enumerate(hucre):
        y, x = divmod(i, SUTUN)
        son[y * hh:(y + 1) * hh, x * hw:(x + 1) * hw] = c
    cv2.imwrite(os.path.join(HD, 'oto' if birim > 1 else '', ad + '_ara.webp'), son, [cv2.IMWRITE_WEBP_QUALITY, 92])
    print(f'{ad:18s} {len(ciftler):3d} geçiş  {son.shape[1]}x{son.shape[0]}')
    if birim > 1:
        oto[ad + '_ara'] = [0, 0, son.shape[1] // 5, son.shape[0] // 5]
        return {'boy': [W // birim, H // birim], 'capa': [cx // birim, cy // birim], 'cift': cift}
    return {'boy': [hw / kucuk, hh / kucuk], 'capa': [cx, cy], 'kat': kucuk, 'cift': cift}


OTO_YOL = os.path.join(HD, 'oto', 'oto.json')
oto = json.load(open(OTO_YOL))


def main():
    tablo = {}
    for ad, ciftler in OTO.items():
        kareler = {}
        for k in {x for c in ciftler for x in c}:
            if k not in oto:
                print('YOK', k)
                continue
            im = cv2.imread(os.path.join(HD, 'oto', k + '.png'), -1)
            ol = im.shape[1] / oto[k][2]
            if ol != 8:
                im = cv2.resize(im, (round(oto[k][2] * 8), round(oto[k][3] * 8)), interpolation=cv2.INTER_AREA)
            kareler[k] = (im, oto[k][0] * 8, oto[k][1] * 8)
        ciftler = [c for c in ciftler if c[0] in kareler and c[1] in kareler]
        if ciftler:
            tablo[ad] = kaydet(ad, kareler, ciftler, 8, 0.625)
    for ad, ciftler in ATLAS.items():
        im = cv2.imread(os.path.join(HD, ad + '.png'), -1)
        kareler = {}
        for n in range(16):
            if ad == 'piyade':
                x, y = int(n % 4 * 313.5), int(n // 4 * 313.5)
                w = h = 313
                ax, ay = EKSEN[n], TABAN[n]
            else:
                o = im.shape[0] / 500
                x, y, w, h = n % 4 * 125, n // 4 * 125, 125, 125
                if ad == 'nobet' and n == 6:
                    w = 107
                if ad == 'nobet' and n == 7:
                    x, w = x + 10, 115
                ax, ay = [v * o for v in (NOBET if ad == 'nobet' else MAKINE)[n]]
                x, y, w, h = [int(v * o) for v in (x, y, w, h)]
            kareler[f'{ad}_{n}'] = (im[y:y + h, x:x + w], ax - x, ay - y)
        tablo[ad] = kaydet(ad, kareler, [(f'{ad}_{a}', f'{ad}_{b}') for a, b in ciftler], 1, KUCUK)
    json.dump(oto, open(OTO_YOL, 'w'), separators=(',', ':'))
    json.dump(tablo, open(os.path.join(HD, '..', '..', 'game', 'ara_kare.json'), 'w'), separators=(',', ':'))


if __name__ == '__main__':
    main()
