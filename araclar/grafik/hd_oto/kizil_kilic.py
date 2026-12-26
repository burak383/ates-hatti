"""Kızıl'ın sırtındaki kılıcın altı: kılıç savrulurken görünen yamalar (assets/hd/kahraman/kizil_<atlas>_kilicsiz.png).

   python3 araclar/grafik/hd_oto/kizil_kilic.py [DENETIM.jpg]      kahraman_atlas.py kizil'dan sonra

Kılıcın ekseni parlak namlusundan bulunur, kabzası eksen boyunca izlenir. Örttüğü yer çevresinden doldurulur; ardında bir şey yoksa
siyah yazılır, hd_komando.gdshader siyahı siler. Yama yarı ölçüdedir ve yalnız kılıcın yerinde doludur."""
import sys

import cv2
import numpy as np
from kahraman_atlas import ATLAS, HD, ice_aktar, tablo

# kabza ucu ve siper (atlas pikseli): namlusu görünmeyen ya da kabzası eksenden sapan kareler
SADECE_KABZA = {('k', 8), ('k', 9), ('k', 10), ('k', 15), ('t', 15)}
ELLE = {('k', 8): ((202, 1290), (236, 1366)), ('k', 9): ((805, 1316), (840, 1390)), ('k', 10): ((1410, 1365), (1452, 1436)),
        ('k', 15): ((1903, 2290), (1990, 2290)), ('t', 15): ((1890, 2330), (1978, 2334)),
        ('t', 0): ((401, 97), (362, 187)), ('t', 1): ((1028, 90), (997, 195)), ('t', 2): ((1651, 97), (1620, 187)), ('t', 3): ((2278, 121), (2243, 202)),
        ('t', 4): ((290, 784), (238, 859)), ('t', 5): ((925, 823), (878, 886)), ('t', 6): ((1552, 796), (1513, 862)), ('t', 7): ((2187, 828), (2147, 893)),
        ('t', 8): ((249, 1419), (230, 1507)), ('t', 9): ((888, 1452), (868, 1538)), ('t', 10): ((1515, 1484), (1503, 1577)), ('t', 11): ((2136, 1419), (2116, 1507)),
        ('t', 12): ((113, 1980), (179, 2058)), ('t', 13): ((720, 1982), (783, 2056)), ('t', 14): ((1277, 2105), (1343, 2175)),
        ('n', 12): ((1428, 1298), (1424, 1376)), ('n', 13): ((2052, 1292), (2052, 1376)), ('n', 14): ((2646, 1292), (2644, 1376)), ('n', 15): ((242, 1904), (240, 1984)),
        ('n', 16): ((852, 1890), (852, 1972)), ('n', 17): ((1456, 1880), (1454, 1964)), ('n', 18): ((2092, 1880), (2092, 1964)), ('n', 19): ((2656, 1892), (2654, 1976)),
        ('n', 20): ((226, 2562), (228, 2644)), ('n', 21): ((804, 2508), (804, 2596)), ('n', 22): ((1440, 2560), (1440, 2644)),
        ('a', 0): ((344, 58), (304, 134)), ('a', 1): ((957, 60), (918, 134)), ('a', 2): ((283, 682), (246, 755)), ('a', 3): ((910, 682), (873, 755))}
OLCEK = {'k': 1.0, 't': 1.0, 'n': .82, 'a': 1.0}      # kılıcın atlastaki boyu (komando = 1)


def kutular(h):
    return [r[:4] for r in tablo('RECTS' if h == 'k' else 'ARA')] if h in 'ka' else [[i % 5 * 600, i // 5 * 600, 600, 600] for i in range(23)] if h == 'n' else [[i % 4 * 627, i // 4 * 627, 627, 627] for i in range(16)]


def maske(c, q, elle, o, yalniz):
    """c: karenin BGRA resmi. Kılıcın maskesi."""
    h, w = c.shape[:2]
    b, g, r, a = [c[..., i].astype(int) for i in range(4)]
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    m = np.zeros((h, w), bool)
    if not yalniz:
        p = ((r > 215) & (g > 95) & (b > 80) & (r - g > 14) & (r - g < 150) & (a > 200)).astype(np.uint8)
        p = cv2.morphologyEx(p, cv2.MORPH_CLOSE, np.ones((9, 9)))
        n, et, ist, _ = cv2.connectedComponentsWithStats(p)
        en = 0
        for i in range(1, n):                      # en uzun, en ince parlak parça namludur
            ys, xs = np.where(et == i)
            if len(xs) < 150 * o:
                continue
            (_, _), (e1, e2), _ = cv2.minAreaRect(np.stack([xs, ys], 1).astype(np.float32))
            puan = max(e1, e2) * min(1, max(e1, e2) / max(min(e1, e2), 1) / 3)
            if puan > en:
                en, secili = puan, i
        ys, xs = np.where(et == secili)
        (vx, vy, cx, cy) = cv2.fitLine(np.stack([xs, ys], 1).astype(np.float32), cv2.DIST_HUBER, 0, .01, .01).ravel()
        if vy > 0:
            vx, vy = -vx, -vy                      # yukarı: kabzaya doğru
        t = (xs - cx) * vx + (ys - cy) * vy
        s, uc = np.float32([cx + vx * t.max(), cy + vy * t.max()]), np.float32([cx + vx * t.min(), cy + vy * t.min()])
        d = np.abs((x - cx) * vy - (y - cy) * vx)
        tt = (x - cx) * vx + (y - cy) * vy
        parlak = (r > 150) & (g > 58) & (r - g > 8) & (a > 60)
        m |= cv2.dilate((parlak & (d < 21 * o) & (tt > t.min() - 16) & (tt < t.max() + 14)).astype(np.uint8), np.ones((9, 9))) > 0
        # kabza: eksen boyunca, boşluğa kadar
        son, bos = 0, 0
        for k in range(8, int(190 * o)):
            px, py = int(s[0] + vx * k), int(s[1] + vy * k)
            if not (0 <= px < w and 0 <= py < h):
                break
            bos = bos + 1 if a[py, px] < 90 else 0
            if bos > 5:
                break
            son = k
        u = s + np.float32([vx, vy]) * son
    if elle:
        u, s = [np.float32(p) - q[:2] for p in elle]
    v = u - s
    L = max(np.linalg.norm(v), 1)
    v /= L
    d, tt = np.abs((x - s[0]) * v[1] - (y - s[1]) * v[0]), (x - s[0]) * v[0] + (y - s[1]) * v[1]
    m |= (d < 17 * o) & (tt > -4) & (tt < L + 16 * o) & (a > 8)                # sap
    m |= (d < 34 * o) & (np.abs(tt - 30 * o * (not elle)) < 20 * o) & (a > 8) & (elle is None)      # siper
    if elle:
        m |= (d < 26 * o) & (tt > -14) & (tt < 16) & (a > 8)
    # gövdeden kopuk kalan kırıntı da kılıcındır
    n, et, ist, _ = cv2.connectedComponentsWithStats(((a > 60) & ~m).astype(np.uint8))
    for i in range(1, n):
        if ist[i, 4] < 3000 * o and i != 1 + np.argmax(ist[1:, 4]) and (cv2.dilate((et == i).astype(np.uint8), np.ones((9, 9))).astype(bool) & m).any():
            m |= cv2.dilate((et == i).astype(np.uint8), np.ones((7, 7))).astype(bool) & (a > 8)
    return m


def main(cikti=''):
    goz = []
    for h, dosya in ATLAS.items():
        im = cv2.imread(HD + 'kahraman/kizil_' + dosya, -1)
        yama = np.zeros_like(im)
        for no, (x, y, w, b) in enumerate(kutular(h)):
            c = im[y:y + b, x:x + w]
            m = maske(c, (x, y), ELLE.get((h, no)), OLCEK[h], (h, no) in SADECE_KABZA)
            dolu = c[..., 3] > 90
            # maskenin her noktası en yakın sağlam noktaya bakar: boşluksa silinir, çizimse doldurulur
            _, et = cv2.distanceTransformWithLabels(m.astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
            tab = np.zeros(et.max() + 1, bool)
            tab[et[~m]] = dolu[~m]
            var = cv2.medianBlur((tab[et] * 255).astype(np.uint8), 15) > 127
            var |= ~m & dolu
            # kılıcın saydam kenar çizgisi de gider
            m |= (cv2.dilate((m & ~var).astype(np.uint8), np.ones((11, 11))) > 0) & (c[..., 3] < 200)
            kay = c[..., :3].copy()
            bozuk = (m | ~dolu).astype(np.uint8)
            k = cv2.inpaint(kay, cv2.dilate(bozuk, np.ones((3, 3))), 7, cv2.INPAINT_TELEA)
            k = np.maximum(k, 26)
            cizgi = var & (cv2.erode(var.astype(np.uint8), np.ones((7, 7))) == 0) & m     # yeni kenara koyu çizgi
            k[cizgi] = (26, 26, 34)
            z = np.dstack([np.where(var[..., None], k, 0), m * 255]).astype(np.uint8)
            hedef = yama[y:y + b, x:x + w]
            hedef[m] = z[m]
            if cikti:
                t = im[y:y + b, x:x + w].copy()
                t[m] = np.dstack([k, var * 255])[m]
                al = t[..., 3:] / 255.
                t = (t[..., :3] * al + 120 * (1 - al)).astype(np.uint8)
                f = 260 / max(t.shape[:2])
                t = cv2.resize(t, None, fx=f, fy=f, interpolation=cv2.INTER_AREA)
                goz.append(cv2.copyMakeBorder(t, 0, 260 - t.shape[0], 0, 260 - t.shape[1], cv2.BORDER_CONSTANT))
        # renk maskenin dışına da taşar ki küçülürken kenarı kararmasın
        p = yama.astype(np.float32)
        G = im.shape[0] // 2
        kucuk = cv2.resize(p * (p[..., 3:] / 255), (G, G), interpolation=cv2.INTER_AREA)
        a = cv2.resize(p[..., 3], (G, G), interpolation=cv2.INTER_AREA)
        kucuk[..., :3] /= np.maximum(a[..., None] / 255, 1e-3)
        kucuk[..., 3] = a
        yol = HD + 'kahraman/kizil_%s_kilicsiz.png' % dosya[:-4]
        cv2.imwrite(yol, kucuk.clip(0, 255).astype(np.uint8))
        ice_aktar(yol, HD + 'komando.png.import')
    if cikti:
        n = 8
        goz += [np.zeros_like(goz[0])] * (-len(goz) % n)
        cv2.imwrite(cikti, np.vstack([np.hstack(goz[i:i + n]) for i in range(0, len(goz), n)]))


main(*sys.argv[1:])
