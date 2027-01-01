#!/usr/bin/env python3
"""13.1 yardımcı dron gövdeleri: nano131/{dron,saldiri,mermi}.jpg -> assets/hd/dron/<ad>.webp ve mermi.webp.
Atlas: 6 sütun, 2 satır (uçuş, saldırı), hücre 300x280. Kanat, pervane ve ışık hareketi burada pişirilir."""
import os, sys
import cv2, numpy as np
B = os.path.dirname(os.path.abspath(__file__)); K = B + '/nano131/'; C = B + '/../../../assets/hd/dron/'
AD = ['gozcu', 'sahin', 'ari', 'kure', 'ejder', 'ufo']
H, W, KAT = 280, 300, 0.8
TAU = 2 * np.pi

def oku(ad): return cv2.imread(K + ad + '.jpg').astype(np.float32) / 255
def hucre(im, i): return im[i // 3 * 416:i // 3 * 416 + 416, i % 3 * 416:i % 3 * 416 + 416]

def anahtar(z):
    """Pembe zemin -> saydamlık; yarı saydam kanat ve camın rengi zeminden ayrılır."""
    b, g, r = cv2.split(z); m = np.minimum(b, r) - g
    a = 1 - np.clip((m - .1) / .82, 0, 1); a[a < .06] = 0
    renk = (z - (1 - a[..., None]) * np.array([1, 0, 1], np.float32)) / np.maximum(a, .05)[..., None]
    renk = np.clip(renk, 0, 1); fazla = np.maximum(0, np.minimum(renk[..., 0], renk[..., 2]) - renk[..., 1] - .1)
    renk[..., 0] -= fazla; renk[..., 2] -= fazla
    return np.dstack([renk * a[..., None], a])           # önceden çarpılmış

def maske(cok, yumusak=1.0):
    m = np.zeros((416, 416), np.float32); cv2.fillPoly(m, [np.array(cok, np.int32)], 1, cv2.LINE_AA)
    return cv2.GaussianBlur(m, (0, 0), yumusak)[..., None]

def ust(alt, k): return k + alt * (1 - k[..., 3:])

def cevir(k, eksen, aci=0.0, boy=1.0):
    """Eksen çevresinde dikey ezme ve dönüş."""
    if abs(boy) < .9: k = cv2.GaussianBlur(k, (0, 0), sigmaX=.3, sigmaY=.42 / abs(boy))     # ezilince basamaklanmasın
    x, y = eksen; c, s = np.cos(np.radians(aci)), np.sin(np.radians(aci))
    M = np.array([[c, -s * boy], [s, c * boy]]); t = np.array([x, y]) - M @ np.array([x, y])
    return cv2.warpAffine(k, np.hstack([M, t[:, None]]).astype(np.float32), (416, 416), flags=cv2.INTER_AREA if abs(boy) < .7 else cv2.INTER_CUBIC, borderValue=(0, 0, 0, 0)).clip(0, 1)

# ad: (uzak kanat, ekseni, yakın kanat, ekseni, kökte kalan daire yarıçapı)
KANAT = {
    'sahin': ([(205, 40), (265, 50), (305, 150), (295, 180), (276, 202), (214, 204), (216, 172), (205, 130)], (278, 200),
              [(30, 50), (140, 95), (205, 132), (220, 170), (212, 190), (252, 216), (252, 252), (200, 252), (165, 262), (100, 235), (50, 190)], (232, 232), 22),
    'ari': ([(172, 78), (205, 78), (246, 160), (200, 172), (178, 130)], (242, 170),
            [(60, 90), (112, 94), (170, 132), (212, 172), (203, 193), (150, 192), (96, 168), (62, 122)], (212, 186), 0),
    'ejder': ([(140, 74), (200, 84), (238, 130), (234, 160), (226, 170), (233, 192), (214, 196), (198, 175), (192, 118), (150, 106)], (226, 192),
              [(45, 95), (130, 98), (192, 116), (199, 145), (195, 178), (214, 196), (198, 216), (170, 208), (122, 206), (84, 170)], (207, 203), 9)}
CIRP = [1.0, .72, .28, -.42, .3, .75]

def kanatli(ad, k):
    um, ue, ym, ye, kok = KANAT[ad]; y = maske(ym); u = maske(um)
    u = u * (1 - y)
    yakin, uzak = k * y, k * u; govde = k * (1 - y) * (1 - u)
    iz = cv2.dilate(np.maximum(u, y)[..., 0], np.ones((11, 11))); iz[min(ue[1], ye[1]) - 14:] = 0      # kesimin kıyısında kalan iz
    govde = govde * (1 - iz[..., None])
    if kok:                                              # kanat kökünün altında kalan gövde
        d = np.zeros((416, 416), np.uint8); cv2.circle(d, ye, kok + 14, 255, -1); d &= ((y[..., 0] > .02) * 255).astype(np.uint8)
        d[:ye[1] - kok] = 0
        dol = cv2.inpaint((k[..., :3] * 255).astype(np.uint8), d, 7, cv2.INPAINT_TELEA).astype(np.float32) / 255
        m = cv2.GaussianBlur(d.astype(np.float32) / 255, (0, 0), 1)[..., None] * k[..., 3:]
        govde = ust(govde, np.dstack([dol * m, m]) * (1 - govde[..., 3:]))
        d2 = np.zeros((416, 416), np.float32); cv2.circle(d2, ye, kok, 1, -1, cv2.LINE_AA); mafsal = k * d2[..., None]
    n, et, ist, _ = cv2.connectedComponentsWithStats((govde[..., 3] > .02).astype(np.uint8))      # kesim çizgisinde kalan kırıntılar
    govde = govde * np.isin(et, [j for j in range(1, n) if ist[j, 4] > 900]).astype(np.float32)[..., None]
    cikti = []
    for i in range(6):
        if ad == 'ari':                                  # vızıltı: hızlı titreşim, iki konumun izi üst üste
            f = lambda p, e, a, b: cevir(p, e, a, b) * .62 + cevir(p, e, a - 13, b) * .38
            a = [-12, 14, -4, 18, -9, 8][i]; b = [1, .72, .92, .6, 1, .8][i]
            cikti.append(ust(ust(f(uzak, ue, a, b), govde), f(yakin, ye, a, b)))
        else:
            z = ust(cevir(uzak, ue, 0, CIRP[i]), govde)
            z = ust(z, cevir(yakin, ye, (1 - CIRP[i]) * -9, CIRP[i])); cikti.append(ust(z, mafsal))
    return cikti

def pervane(k, i, merkez, rx, ry):
    """Fanın içi daireye açılır, döndürülür, geri ezilir; göbek yerinde kalır."""
    x, y = merkez; n = 200; yy, xx = np.mgrid[0:416, 0:416].astype(np.float32)
    u, v = (xx - x) / rx, (yy - y) / ry; r = np.hypot(u, v)
    top = 0
    for j in range(4):
        t = np.radians(60 * i + j * 7); uu, vv = u * np.cos(t) - v * np.sin(t), u * np.sin(t) + v * np.cos(t)
        top = top + cv2.remap(k, (x + uu * rx).astype(np.float32), (y + vv * ry).astype(np.float32), cv2.INTER_LINEAR) / 4
    gobek = np.hypot((xx - x) / (rx * .27), (yy - y + ry * .28) / (ry * .72))
    m = (np.clip((.97 - r) * 12, 0, 1) * np.clip((gobek - 1) * 6, 0, 1))[..., None]
    return k * (1 - m) + top * m

def isilti(k, kat, renk):
    """Camgöbeği ya da yeşil ışıklı yerleri parlatır (kat: sayı ya da harita)."""
    b, g, r = k[..., 0], k[..., 1], k[..., 2]
    m = np.clip(((np.minimum(b, g) if renk == 'mavi' else g - b * .55) - r - .12) * 4, 0, 1)
    if renk != 'mavi': m = np.clip((g - np.maximum(r, b) - .12) * 6, 0, 1)
    z = k.copy(); z[..., :3] = np.minimum(z[..., :3] * (1 + (m * kat)[..., None]) + (m * np.maximum(kat, 0) * .12)[..., None], k[..., 3:])
    return z

def kareler(ad, k):
    if ad in KANAT: return kanatli(ad, k)
    xx = np.mgrid[0:416, 0:416][1].astype(np.float32); c = []
    for i in range(6):
        if ad == 'gozcu': z = isilti(pervane(pervane(k, i, (120, 200), 59, 19), -i, (306, 154), 51, 16), .25 * np.sin(TAU * i / 6), 'mavi')
        elif ad == 'kure': z = isilti(k, .15 + .4 * np.sin(TAU * i / 6), 'mavi')
        else: z = isilti(k, .55 * np.sin(xx / 24 - TAU * i / 6) - .1, 'yesil')
        c.append(z)
    return c

def main():
    os.makedirs(C, exist_ok=True); ucus, sal, mer = oku('dron'), oku('saldiri'), oku('mermi')
    for n, ad in enumerate(AD):
        if len(sys.argv) > 1 and ad not in sys.argv[1:]: continue
        atlas = np.zeros((2 * H, 6 * W, 4), np.float32); ka = [anahtar(hucre(s, n)) for s in (ucus, sal)]
        ys, xs = np.nonzero(ka[0][..., 3] > .3); ox, oy = (xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2
        for s in range(2):
            for i, z in enumerate(kareler(ad, ka[s])):
                M = np.float32([[KAT, 0, W / 2 - ox * KAT], [0, KAT, H / 2 - oy * KAT]])
                atlas[s * H:s * H + H, i * W:i * W + W] = cv2.warpAffine(cv2.GaussianBlur(z, (0, 0), .35), M, (W, H), flags=cv2.INTER_AREA)
        yaz(ad, atlas); print(ad, 'merkez', ox, oy)
    if len(sys.argv) == 1 or 'mermi' in sys.argv:       # siyah zemin: ışıklılar parlaklıktan, çelikler dolgudan saydamlaşır
        at = np.zeros((160, 6 * 240, 4), np.float32)
        for n in range(6):
            z = hucre(mer, n); p = z.max(2)
            if n in (1, 2):
                m = np.full((418, 418), 0, np.uint8); dol = (cv2.GaussianBlur(p, (0, 0), 1) < .035).astype(np.uint8)
                cv2.floodFill(dol, m, (0, 0), 2); a = cv2.GaussianBlur((dol != 2).astype(np.float32), (0, 0), .8)
            else: a = np.clip((p - .03) * 1.6, 0, 1)
            k = np.dstack([np.minimum(z, a[..., None]), a]); ys, xs = np.nonzero(a > .4)
            M = np.float32([[.58, 0, 120 - (xs.min() + xs.max()) / 2 * .58], [0, .58, 80 - (ys.min() + ys.max()) / 2 * .58]])
            at[:, n * 240:n * 240 + 240] = cv2.warpAffine(k, M, (240, 160), flags=cv2.INTER_AREA)
        yaz('mermi', at)

def yaz(ad, z):
    a = z[..., 3:]; z = np.dstack([z[..., :3] / np.maximum(a, 1e-3), a])
    from PIL import Image
    Image.fromarray((z.clip(0, 1)[..., [2, 1, 0, 3]] * 255).astype(np.uint8)).save(C + ad + '.webp', quality=93, alpha_quality=100, method=6)

main()
