"""Kahramanın kendi çizim sayfalarını oyunun atlaslarına çevirir.

kahraman_atlas.py KİMLİK [KLASÖR]    örnek: kahraman_atlas.py hayalet /tmp/poz
Dört sayfa (kahraman/KİMLİK_A..D.jpg) komandonun atlasıyla aynı kadrajda, düz pembe zeminde çizilmiştir: A komando, B tirman05,
C kosu10, D nisan12. KLASÖR'de sr.py ile büyütülmüşü (KİMLİK_A.png) varsa o kullanılır. Atlasın ölçüsüne indirilir, zemini silinir,
karesinin dışına taşan susturucu ya da kule kareye sığacak kadar sıkıştırılır. Çıktı: assets/hd/kahraman/<kimlik>_<atlas>.png;
oyun dosyayı görünce ek parçalar yerine onu kullanır (dördü birden bulunmalı).
C sayfasının ayakta duran karesinden menünün resmi (assets/hd/menu/asker_<kimlik>.webp) ve portre de çıkar."""
import ast
import os
import sys

import cv2
import numpy as np

KOK = os.path.dirname(os.path.abspath(__file__)) + '/../../../'
HD = KOK + 'assets/hd/'
ATLAS = {'k': 'komando.png', 'a': 'kosu10.png', 'n': 'nisan12.png', 't': 'tirman05.png'}      # hd_komando.gd ATLAS

SAYFA = {'A': 'k', 'B': 't', 'C': 'a', 'D': 'n'}
SIK = 90                                             # taşan ucun sıkıştırıldığı pay (piksel)


def tablo(ad):
    """hd_komando.gd içindeki kare kutuları."""
    s = open(KOK + 'oyun/oyuncu/hd_komando.gd').read()
    return ast.literal_eval(s[s.index(ad + ' := [') + len(ad) + 4:].split(']]')[0] + ']]')


def ayikla(im, pay=15):
    p = im.astype(np.float32)
    fark = np.minimum(p[..., 0], p[..., 2]) - p[..., 1]
    zemin = (fark > 95).astype(np.uint8)
    yakin = cv2.dilate(zemin, np.ones((pay, pay))) > 0              # pembe yalnız zeminin kıyısına sızar
    a = np.where(yakin, np.clip(1 - (fark - 10) / 230, 0, 1), 1)
    k = a[..., None]
    renk = np.where(k > .03, (p - np.float32([253, 2, 252]) * (1 - k)) / np.maximum(k, .03), 0)
    kiyi = yakin & (np.minimum(renk[..., 0], renk[..., 2]) > renk[..., 1])
    renk[..., 0] = np.where(kiyi, np.maximum(renk[..., 1], 0), renk[..., 0])
    n, et, ist, _ = cv2.connectedComponentsWithStats((a > .3).astype(np.uint8))
    leke = np.isin(et, [i for i in range(1, n) if ist[i, 4] < 150])
    return np.dstack([renk.clip(0, 255), a * 255 * ~leke]).astype(np.uint8)


# Kızıl'ın B sayfasında baldırlıkların yeri (1600 piksellik sayfada: soldan, üstten, sağdan, alttan)
BALDIR = [(165, 300, 225, 392), (222, 215, 300, 322), (562, 300, 622, 392), (628, 215, 700, 312), (965, 300, 1025, 392), (1035, 235, 1102, 362),
          (1372, 300, 1430, 392), (1440, 225, 1510, 328), (215, 695, 295, 802), (598, 695, 690, 800), (985, 700, 1065, 818), (1392, 695, 1490, 806),
          (145, 1470, 370, 1585), (625, 1470, 730, 1560), (690, 1395, 775, 1480), (1060, 1340, 1170, 1425), (1060, 1440, 1165, 1520), (1480, 1440, 1590, 1540)]


def celik(im):
    """Kızıl'ın B sayfasında kızıl çizilmiş baldırlık ve çizmeler öteki sayfalardaki çelik rengine döner; pelerin kızıl kalır."""
    h, w = im.shape[:2]
    m = np.zeros((h, w), np.float32)
    for x0, y0, x1, y1 in BALDIR:
        m[y0 * h // 1600:y1 * h // 1600, x0 * w // 1600:x1 * w // 1600] = 1
    m = cv2.GaussianBlur(m, (0, 0), 4)[..., None]
    g = im[..., :3].astype(np.float32)
    pelerin = cv2.GaussianBlur(cv2.dilate((g[..., 2] - g[..., 1] > 105).astype(np.float32), np.ones((9, 9))), (0, 0), 2)[..., None]
    m = m * (1 - pelerin)
    c = (g @ np.float32([.2, .4, .4]))[..., None] * np.float32([1.12, 1.08, 1.06]) * 1.25
    im[..., :3] = (g * (1 - m) + c * m).clip(0, 255)
    return im


RENK = {'hayalet': (0xdf, 0xdd, 0x27), 'muhendis': (0x2c, 0xa9, 0xff), 'kizil': (0x2a, 0x25, 0xfa)}      # hd_komando.gd COLOURS (BGR)


def ice_aktar(yol, ornek):
    s = open(ornek).read()
    if not os.path.exists(yol + '.import'):
        open(yol + '.import', 'w').write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n' + s[s.index('[params]'):])


def menu(kim, im):
    """im: C sayfası (4096)."""
    c = ayikla(im[2048:, :2048], 41).astype(np.float32)
    c[..., :3] *= c[..., 3:] / 255
    y, x = np.where(c[..., 3] > 60)
    w, h = 862, 894                                       # menü askerinin tuvali
    k = min((h - 10) / (y.max() - y.min()), (w - 6) / (x.max() - x.min()))
    z = cv2.warpAffine(cv2.GaussianBlur(c, (0, 0), .35 / k), np.float32([[k, 0, 3 - x.min() * k], [0, k, h - 4 - y.max() * k]]), (w, h))[:, ::-1]
    z[..., :3] *= 255 / np.maximum(z[..., 3:], 1)
    yol = HD + 'menu/asker_%s.webp' % kim
    cv2.imwrite(yol, z.clip(0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 94])
    ice_aktar(yol, HD + 'menu/asker.webp.import')
    gx, gy = np.meshgrid(np.linspace(0, 1, 384), np.linspace(0, 1, 384))
    t = np.clip(np.hypot(gx - .55, gy - .42) / .77, 0, 1)[..., None]
    fon = (np.float32([0x5a, 0x40, 0x24]) * .75 + np.float32(RENK[kim]) * .25) * (1 - t) + np.float32([0x14, 0x0b, 0x06]) * t
    p = cv2.resize(c[90:720, 800:1430], (384, 384), interpolation=cv2.INTER_AREA)
    cv2.imwrite(HD + 'kahraman/portre_%s.webp' % kim, (p[..., :3] * 1.08 + fon * (1 - p[..., 3:] / 255)).clip(0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 94])


def main(kim, klasor=''):
    for s, harf in SAYFA.items():
        ad = '%s_%s' % (kim, s)
        yol = os.path.join(klasor, ad + '.png')
        im = cv2.imread(yol if klasor and os.path.exists(yol) else os.path.join(KOK, 'araclar/grafik/hd_oto/kahraman', ad + '.jpg'))
        if s == 'C':
            menu(kim, cv2.resize(im, (4096, 4096), interpolation=cv2.INTER_CUBIC) if im.shape[0] < 4096 else im)
        G = cv2.imread(HD + ATLAS[harf], -1).shape[0]
        o = ayikla(cv2.resize(im, (G, G), interpolation=cv2.INTER_AREA if im.shape[0] > G else cv2.INTER_CUBIC))
        if ad in ('hayalet_A', 'hayalet_D'):          # bu iki sayfanın zırhı ötekilerden mor: çelik mavisine yaklaşır
            o[..., 2] = np.where(o[..., 0] > o[..., 2], o[..., 2] * .87, o[..., 2]).astype(np.uint8)
        g = o[..., :3].astype(np.int16)                # gri metale sinen pembe: yeşil kanal ötekilerin ortasına gelir
        orta = (g[..., 0] + g[..., 2]) // 2
        w = np.clip((.27 - (g.max(2) - g.min(2)) / np.maximum(g.max(2), 1)) / .1, 0, 1)
        o[..., 1] = np.maximum(g[..., 1], g[..., 1] * (1 - w) + orta * w)
        if ad == 'kizil_B':
            o = celik(o)
        if harf in 'ka':
            _, et, ist, _ = cv2.connectedComponentsWithStats((o[..., 3] > 60).astype(np.uint8))      # kareler sıkışık kutulardan okunur
            for no, (x, y, w, h, *_) in enumerate(tablo('RECTS' if harf == 'k' else 'ARA')):
                i = 1 + np.argmax(np.bincount(et[y:y + h, x:x + w].ravel(), minlength=len(ist))[1:])
                X, Y, W, H = ist[i, :4]
                tas = [x - X + 4, y - Y + 4, X + W - x - w + 4, Y + H - y - h]      # kenarda 4 piksel boşluk kalır
                for yan, t in enumerate(tas):
                    if t <= 0:
                        continue
                    # yanın son SIK pikseli, taşma kadar kısalır
                    d = yan % 2
                    kes = o[Y:Y + H, X:X + W] if d == 0 else o[Y:Y + H, X:X + W].transpose(1, 0, 2)
                    kes = kes[:, ::-1] if yan < 2 else kes
                    p = kes.astype(np.float32)
                    p[..., :3] *= p[..., 3:] / 255
                    uc = cv2.resize(p[:, -SIK - t:], (SIK, p.shape[0]), interpolation=cv2.INTER_AREA)
                    uc[..., :3] *= 255 / np.maximum(uc[..., 3:], 1)
                    kes[:, -SIK - t:] = 0
                    kes[:, -SIK - t:-t] = uc.clip(0, 255)
                    print(ad, no, 'sıkıştı', 'sol üst sağ alt'.split()[yan], int(t))
        yol = HD + 'kahraman/%s_%s' % (kim, ATLAS[harf])
        cv2.imwrite(yol, o)
        ice_aktar(yol, HD + 'komando.png.import')


if __name__ == '__main__':
    main(*sys.argv[1:])
