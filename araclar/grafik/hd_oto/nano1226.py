"""12.26: kullanıcının Nano Banana ile yeniden çizdiği saldırı ve mermi atlası (nano1226/hamle.jpg) -> assets/hd/hamle.png.
   python3 araclar/grafik/hd_oto/nano1226.py   (önce hamle.py: hücrelerin yeri ve ölçüsü ondan alınır; torch gerekir, bkz. sr.py)
Ayrıca nano1226/buyuk.jpg -> assets/hd/saldiri/*.png (dokunaç, bacak, dalga, ateş, zehir birikintisi, kara delik; 8 px = 1 oyun birimi).
Gri zemin gerçek alfaya çevrilir: gövde dolu, ışıma yarı saydam. Her çizim hamle.py hücresindeki yerine ve boyuna oturur."""
import os
import cv2
import numpy as np
from scipy import ndimage as nd

B, SUTUN, SATIR = 240, 5, 9
SAYDAM = {14, 27}               # nişan ve balon: gövdesi doldurulmaz
GENIS = {3: 0.45, 13: 0.42, 22: 0.25}      # kaya, dil ucu ve tümsek: yüzeyi zemine yakın renkte; gövdenin en az payı
MERMI = {9, 10, 12, 15, 16, 30, 31, 32, 35, 41}      # ince uzun mermiler: boyları eşit
Y = os.path.dirname(os.path.abspath(__file__))
KOK = os.path.join(Y, '..', '..', '..')


def alfa(h, dolu):
    """Zemin rengini saydamlığa çevirir; dolu > 0 ise kontürün içi opak kalır (dolu: gövdenin hücredeki en az payı)."""
    z = np.median(np.concatenate([h[:12].reshape(-1, 3), h[-12:].reshape(-1, 3), h[:, :12].reshape(-1, 3), h[:, -12:].reshape(-1, 3)]), 0)
    d = h - z
    a = np.where(d > 0, d / (255 - z), -d / z).max(2)
    a = np.clip((a - 0.05) / 0.95, 0, 1)
    if dolu:
        # Gövde: koyu kontürün çevrelediği alan (kontür ışımadan ayrılır, çünkü yalnız o zeminden koyudur).
        # Kontür açık kalmışsa kapanana kadar daha geniş boşluklar doldurulur.
        L = np.array([0.114, 0.587, 0.299])
        belli = np.abs(d).max(2) > 95
        for esik, n in ((16, 5), (10, 9), (6, 14), (4, 24)):
            g = nd.binary_closing(np.pad(h @ L < z @ L - esik, 60), iterations=n)[60:-60, 60:-60]
            g = nd.binary_opening(nd.binary_fill_holes(g), iterations=3)
            e, n = nd.label(g)
            b = nd.sum(g, e, range(1, n + 1)) if n else np.zeros(1)
            g = np.isin(e, 1 + np.flatnonzero(b > 0.05 * b.max())) if n else g
            if (g & belli).sum() > 0.9 * belli.sum() and g.sum() > dolu * g.size:
                break
        g = nd.binary_fill_holes(g | nd.binary_opening(belli, iterations=3))
        yum = cv2.GaussianBlur(g.astype(np.float32), (0, 0), 2.0)
        a = np.maximum(a, np.clip(yum * 2 - 0.9, 0, 1))
    else:
        g = a > 0.25
    # Kenara gelen ışıma hücre sınırında kesik durmasın.
    H, W = a.shape
    yy, xx = np.mgrid[0:H, 0:W]
    a = a * np.clip(np.minimum.reduce([yy, xx, H - 1 - yy, W - 1 - xx]) / (0.07 * W), 0, 1)
    renk = np.clip(z + d / np.maximum(a, 0.02)[..., None], 0, 255)
    return np.dstack([renk, a * 255]), g


def sinir(m):
    y, x = np.where(m)
    return np.percentile(x, 0.5), np.percentile(y, 0.5), np.percentile(x, 99.5), np.percentile(y, 99.5)


def main(im):
    H, W = im.shape[:2]
    yol = os.path.join(KOK, 'assets/hd/hamle.png')
    eski = cv2.imread(yol, -1)
    cikti = np.zeros_like(eski)
    for i in range(44):
        s, k = divmod(i, SUTUN)
        h = im[round(s * H / SATIR):round((s + 1) * H / SATIR), round(k * W / SUTUN):round((k + 1) * W / SUTUN)]
        r, g = alfa(h, 0 if i in SAYDAM else GENIS.get(i, 0.05))
        e = eski[s * B:(s + 1) * B, k * B:(k + 1) * B]
        x0, y0, x1, y1 = sinir(e[..., 3] > 225)
        a0, b0, a1, b1 = sinir(g)
        o = (x1 - x0) / (a1 - a0) if i in MERMI else min((x1 - x0) / (a1 - a0), (y1 - y0) / (b1 - b0)) * 1.04
        alt = i in (20, 21, 22, 23)      # tabanı yere oturanlar alttan hizalanır
        M = np.float32([[o, 0, (x0 + x1) / 2 - o * (a0 + a1) / 2], [0, o, y1 - o * b1 if alt else (y0 + y1) / 2 - o * (b0 + b1) / 2]])
        r[..., :3] *= r[..., 3:] / 255
        p = cv2.warpAffine(cv2.GaussianBlur(r.astype(np.float32), (0, 0), max(0.1, 0.35 / o)), M, (B, B), flags=cv2.INTER_AREA)
        a = p[..., 3:]
        if alt:
            a[int(y1) + 3:] = 0
        c = np.where(a > 0.5, p[..., :3] * 255 / np.maximum(a, 0.5), 0)
        cikti[s * B:(s + 1) * B, k * B:(k + 1) * B] = np.dstack([np.clip(c, 0, 255), a]).astype(np.uint8)
    cv2.imwrite(yol, cikti)
    p = cv2.resize(cikti.astype(np.float32) * np.dstack([np.repeat(cikti[..., 3:] / 255., 3, 2), np.ones(cikti.shape[:2])]), (32 * SUTUN, 32 * SATIR), interpolation=cv2.INTER_AREA)
    a = p[..., 3:]
    p[..., :3] = np.where(a > 150, p[..., :3] * 255 / np.maximum(a, 1), 0)
    p[..., 3] = np.where(a[..., 0] > 150, 255, 0)
    cv2.imwrite(os.path.join(KOK, 'assets/v57/hamle_piksel.png'), np.clip(p, 0, 255).astype(np.uint8))


# ad: (kutu, oyundaki boy, dolgu: 0 yok, 1 kontür, 2 renk farkı, (kanal, kanal, eşik, parlaklık), yanları eriyen pay)
BUYUK = {
    'dokunac': ((118, 40, 304, 404), 92, 1, 0), 'bacak': ((524, 40, 730, 412), 142, 1, 0), 'dalga': ((870, 104, 1212, 362), 58, 2, 0.13),
    'ates': ((30, 494, 390, 732), 30, (2, 0, 125, 150), 0), 'zehir': ((430, 550, 818, 744), 24, (1, 0, 62, 96), 0), 'karadelik': ((876, 462, 1210, 780), 86, 0, 0),
}


def buyukler(m):
    import sr
    im = cv2.imread(os.path.join(Y, 'nano1226/buyuk.jpg'))
    os.makedirs(os.path.join(KOK, 'assets/hd/saldiri'), exist_ok=True)
    for ad, ((x0, y0, x1, y1), boy, dolgu, erit) in BUYUK.items():
        k = sr.buyut(m, im[y0 - 12:y1 + 12, x0 - 12:x1 + 12, ::-1].copy())[..., ::-1].astype(np.float32)
        z = np.median(k[:12].reshape(-1, 3), 0)
        if dolgu not in (0, 1):
            r, _ = alfa(k, 0)
            fark = np.abs(k - z).max(2) - 46 if dolgu == 2 else np.minimum(k[..., dolgu[0]] - k[..., dolgu[1]] - dolgu[2], k[..., dolgu[0]] - dolgu[3])
            fark = np.maximum(fark, k.sum(2) - 560) if dolgu != 2 else fark
            g = nd.binary_closing(fark > 0, iterations=3)
            bos = nd.binary_opening(~g, iterations=4) if dolgu != 2 else np.zeros_like(g)
            g = nd.binary_fill_holes(g) & ~bos
            g = nd.binary_opening(g, iterations=2)
            r[..., 3] = np.maximum(r[..., 3] * 0.8, 255 * np.clip(cv2.GaussianBlur(g.astype(np.float32), (0, 0), 1.6) * 2 - 0.9, 0, 1))
            r[..., :3] = np.where(g[..., None], k, r[..., :3])
        else:
            r, _ = alfa(k, 0.05 * dolgu)
            bos = nd.binary_opening(np.abs(k - z).max(2) < 12, iterations=5)      # kıvrımın içinde kalan zemin
            r[..., 3] *= 1 - cv2.GaussianBlur(nd.binary_dilation(bos, iterations=4).astype(np.float32), (0, 0), 1.5) * dolgu
        r = r[48:-48, 48:-48]
        if erit:
            u = np.linspace(0, 1, r.shape[1])[None]
            r[..., 3] *= np.clip(np.minimum(u, 1 - u) / erit, 0, 1)
        h = boy * 8
        w = round(r.shape[1] * h / r.shape[0])
        r[..., :3] *= r[..., 3:] / 255
        p = cv2.resize(r.astype(np.float32), (w, h), interpolation=cv2.INTER_AREA)
        a = p[..., 3:]
        c = np.where(a > 0.5, p[..., :3] * 255 / np.maximum(a, 0.5), 0)
        cv2.imwrite(os.path.join(KOK, f'assets/hd/saldiri/{ad}.png'), np.dstack([np.clip(c, 0, 255), a]).astype(np.uint8))


if __name__ == '__main__':
    import sys
    sys.path.insert(0, Y)
    import sr
    m = sr.model('RealESRGAN_x4plus_anime_6B')
    k = cv2.imread(os.path.join(Y, 'nano1226/hamle.jpg'))[..., ::-1].copy()
    if '--yalniz-buyuk' not in sys.argv:
        main(sr.buyut(m, k)[..., ::-1].astype(np.float32))
    buyukler(m)
