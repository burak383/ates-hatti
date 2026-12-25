"""12.28: kare kare çizilmiş patronların hareket haritası (assets/hd/serit/<ad>/*.webp -> <şerit>_akis.png).

   python3 araclar/grafik/hd_oto/akis.py RIFE_MODEL_DIZINI

Ara kare saklamak yerine iki kare arasındaki hareket saklanır: RIFE ortadaki kareyi üretir, DIS ortadan iki yana akışı
ölçer. game/serit_akis.gdshader bu haritayla iki kareyi tam çözünürlükte birbirine doğru kaydırır; her ekran hızında
akıcıdır. RG: ortadan bu kareye, BA: ortadan sonraki kareye, 128 = 0, tam ölçek = hücrenin ARALIK katı.
Kaydırılan iki kare birbirini tutmuyorsa (kol bir karede çok uzağa gider) hücre 0 yazılır: orada kareler eskisi gibi
doğrudan değişir."""
import glob
import os

import cv2
import numpy as np

import ara_kare as K

HD = K.HD
N, HESAP, ARALIK, KOPUK = 72, 256, 0.125, 0.1
ZEMIN = np.float32([120, 120, 120])

dis = cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM)
dis.setFinestScale(0)
dis.setPatchSize(12)
dis.setPatchStride(3)
dis.setVariationalRefinementIterations(8)


def kucuk(c):
    p = c.astype(np.float32)
    p[..., :3] *= p[..., 3:] / 255
    p = cv2.resize(p, (HESAP, HESAP), interpolation=cv2.INTER_AREA)
    return (p[..., :3] + ZEMIN * (1 - p[..., 3:] / 255)).clip(0, 255).astype(np.uint8)


def akis(a, b):
    g = [cv2.cvtColor(x, cv2.COLOR_BGR2GRAY) for x in (a, b)]
    return dis.calc(g[0], g[1], None)


def tutuyor(a, b, f):
    """a, b: kareler (RGBA); f: haritadaki hareket (0..255). İki yandan kaydırılan siluetler örtüşüyor mu?"""
    y, x = np.mgrid[0:HESAP, 0:HESAP].astype(np.float32)
    f = cv2.resize((f.astype(np.float32) - 128) / 127 * ARALIK * HESAP, (HESAP, HESAP))
    a, b = [cv2.remap(cv2.resize(k[..., 3], (HESAP, HESAP), interpolation=cv2.INTER_AREA).astype(np.float32),
                      x + f[..., j], y + f[..., j + 1], cv2.INTER_LINEAR) for j, k in ((0, a), (2, b))]
    return (abs(a - b) > 128).sum() <= KOPUK * (np.maximum(a, b) > 60).sum()


def main():
    for yol in sorted(glob.glob(os.path.join(HD, 'serit', '*', '*.webp'))):
        im = cv2.imread(yol, -1)
        c = im.shape[0]
        ham = [im[:, i * c:(i + 1) * c] for i in range(im.shape[1] // c)]
        kare = [kucuk(k) for k in ham]
        son = []
        for i, a in enumerate(kare):
            b = kare[(i + 1) % len(kare)]
            m = K.ara(a, b, 0.5)
            f = np.dstack([akis(m, a), akis(m, b)])
            f = cv2.resize(cv2.GaussianBlur(f, (0, 0), 1.2), (N, N), interpolation=cv2.INTER_AREA) / HESAP / ARALIK
            f = np.clip(np.round(128 + f * 127), 1, 255).astype(np.uint8)
            son.append(f if tutuyor(ham[i], ham[(i + 1) % len(ham)], f) else f * 0)
        s = np.hstack(son)
        cv2.imwrite(yol[:-5] + '_akis.png', s[..., [2, 1, 0, 3]])          # OpenCV BGRA yazar: R=f0.x G=f0.y B=f1.x A=f1.y
        print(yol.split('serit/')[1], len(kare))


if __name__ == '__main__':
    main()
