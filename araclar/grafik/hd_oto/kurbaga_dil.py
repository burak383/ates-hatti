"""12.26: Kurbağa Kral'ın dil saldırısı. Kullanıcının üç karelik çiziminden (nano1226/kurbaga_dil.jpg)
   python3 araclar/grafik/hd_oto/kurbaga_dil.py  (torch gerekir, bkz. sr.py)
-> assets/hd/kurbaga_kafa.png: 3 kafa (şiş boğaz, açık ağız, dönüş), 400 px kare, 10 px = 1 çizim birimi, taç ortası (200, 100)
-> assets/hd/kurbaga_dil.png: düz şerit; solda kök, sağda uç."""
import math, os
import cv2
import numpy as np

Y = os.path.dirname(os.path.abspath(__file__))
HD = os.path.join(Y, '..', '..', '..', 'assets/hd')
P, W, O = 10, 400, 3.42                      # O: çizimde bir birimin pikseli
KAFA = [                                      # taç ortası, eğim, gövde çokgeni (400 px karede)
    (249, 301, 0, [(92, 94), (122, 184), (106, 205), (100, 240), (106, 272), (108, 296), (112, 318), (124, 344), (150, 364), (196, 374), (244, 366), (284, 338), (306, 300), (330, 280),
                   (352, 262), (356, 244), (346, 222), (326, 200), (298, 180), (304, 150), (318, 104), (300, 84), (250, 84), (190, 80)]),
    (707.4, 304.7, -16.6, [(82, 86), (116, 170), (110, 186), (110, 216), (122, 226), (122, 286), (150, 300), (176, 326), (200, 344), (226, 332), (270, 312), (308, 288), (344, 250), (352, 228),
                           (338, 202), (304, 178), (286, 164), (302, 112), (314, 96), (296, 68), (232, 70), (176, 70)]),
    (1125.6, 307, -13, [(74, 90), (104, 168), (90, 190), (90, 222), (112, 236), (116, 258), (94, 268), (96, 290), (118, 306), (150, 330), (186, 362), (208, 346), (260, 320), (310, 298), (338, 272), (338, 236),
                        (314, 200), (290, 178), (284, 164), (290, 116), (308, 102), (290, 76), (240, 74), (170, 74)]),
]


def main():
    import sr
    im = cv2.imread(os.path.join(Y, 'nano1226/kurbaga_dil.jpg'))
    m = sr.model('RealESRGAN_x4plus_anime_6B')

    def al(M, w, h, kutu):
        x0, y0, x1, y1 = kutu
        b = sr.buyut(m, im[y0:y1, x0:x1, ::-1].copy())[..., ::-1]
        M = M * 4 - np.float32([[0, 0, x0 * 4], [0, 0, y0 * 4]])
        return cv2.warpAffine(b, M.astype(np.float32), (w, h), flags=cv2.INTER_AREA | cv2.WARP_INVERSE_MAP)

    kareler = []
    for cx, cy, aci, cok in KAFA:
        c, s, o = math.cos(math.radians(aci)), math.sin(math.radians(aci)), O / P
        M = np.float32([[o * c, -o * s, cx - o * (c * 200 - s * 100)], [o * s, o * c, cy - o * (s * 200 + c * 100)]])
        k = al(M, W, W, (max(0, int(cx) - 85), 265, int(cx) + 85, 440))
        a = np.zeros((W, W), np.uint8)
        cv2.fillPoly(a, [np.int32(cok)], 255, cv2.LINE_AA)
        # Tacın dişleri arasındaki deniz: mavi, kırmızıdan baskın.
        f = k.astype(np.int16)
        yy, xx = np.mgrid[0:W, 0:W]
        deniz = ((f[..., 0] - f[..., 2] > 4) & ((yy < 178) | (yy < 245) & ((xx > 285) | (xx < 116)) & (f[..., 0] > f[..., 1] + 6))).astype(np.uint8) * 255
        deniz = cv2.morphologyEx(deniz, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
        a = np.minimum(a, 255 - cv2.GaussianBlur(cv2.dilate(deniz, np.ones((3, 3), np.uint8)), (0, 0), 1.0))
        n, e, st, _ = cv2.connectedComponentsWithStats((a > 60).astype(np.uint8))
        for i in range(1, n):                       # arkada kalan ışıklı pencere kırıntıları
            b = f[e == i]
            if st[i, 4] < 4000 and (b[:, 2] - b[:, 1]).mean() < 40:
                a[cv2.dilate((e == i).astype(np.uint8), np.ones((5, 5), np.uint8)) > 0] = 0
        yum = cv2.GaussianBlur(a, (0, 0), 4.0).astype(np.float32)          # boyun yakaya yumuşak geçer
        g = np.clip((np.arange(W)[:, None] - 280) / 40.0, 0, 1)
        a = a * (1 - g) + np.clip(yum * 2 - 255, 0, 255) * g
        kareler.append(np.dstack([k, a.astype(np.uint8)]))
    cv2.imwrite(os.path.join(HD, 'kurbaga_kafa.png'), np.hstack(kareler))

    # Dil: kökten (741, 359) uca (424, 432) düzleştirilir; 1 piksel = 1/8 birim.
    k0, k1 = np.float32([741, 359]), np.float32([419, 432])
    yon = (k1 - k0) / np.linalg.norm(k1 - k0)
    dik = np.float32([-yon[1], yon[0]])                 # ekranda yukarı
    o, w, h = O / 8, int(np.linalg.norm(k1 - k0) * 8 / O), 168
    M = np.float32([[yon[0] * o, -dik[0] * o, k0[0] + dik[0] * o * h / 2], [yon[1] * o, -dik[1] * o, k0[1] + dik[1] * o * h / 2]])
    d = al(M, w, h, (405, 320, 760, 470))
    f = d.astype(np.float32)
    B, G, R = f[..., 0], f[..., 1], f[..., 2]
    g = ((R - G > 34) & (R > 70)).astype(np.uint8)
    g = cv2.morphologyEx(g, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
    yy, xx = np.mgrid[0:h, 0:w]                         # yaka ve zıpkın dilin dışında kalsın
    g[(np.abs(yy - 76 - (xx - 300) * 0.034) > 26 + np.maximum(0, xx - 300) * 0.055) | (xx < 34)] = 0
    n, e, st, _ = cv2.connectedComponentsWithStats(g)
    g = (e == 1 + np.argmax(st[1:, 4])).astype(np.uint8)
    kon, _ = cv2.findContours(g, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    g = cv2.drawContours(np.zeros_like(g), kon, -1, 255, -1)
    gov = cv2.GaussianBlur(cv2.dilate(g, np.ones((5, 5), np.uint8)), (0, 0), 1.2).astype(np.float32) / 255
    # Uçtaki su: parlak, renksiz; dilden uzaklaştıkça ve köke doğru söner.
    uz = cv2.distanceTransform(255 - g, cv2.DIST_L2, 5)
    su = np.clip((f.min(2) - 70) / 110, 0, 1) * np.clip(1 - uz / 46, 0, 1) * np.clip((np.arange(w)[None] / w - 0.45) / 0.2, 0, 1)
    cv2.imwrite(os.path.join(HD, 'kurbaga_dil.png'), np.dstack([d, (np.maximum(gov, su) * 255).astype(np.uint8)]))


main()
