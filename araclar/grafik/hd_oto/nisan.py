"""Komandonun koşarken ve zıplarken yukarı ya da aşağı nişan alan kareleri: bacaklar ve pelerin koşu / zıplama karesinden,
gövde ve silah çapraz (9), dik (10) ya da ayakta (8) nişan karesinden. Aşağı nişanda kol ile silah omuzdan, baş boyundan döner.
komando.png -> assets/hd/nisan12.png (5x5 hücre, 600 piksel, 10 piksel/birim)."""
import ast, os, sys
import cv2, numpy as np
KOK = os.path.dirname(os.path.abspath(__file__))+'/../../../'; A = cv2.imread(KOK+'assets/hd/komando.png', -1).astype(np.float32); A[..., :3] *= A[..., 3:]/255
s = open(KOK+'oyun/oyuncu/hd_komando.gd').read(); RECTS = ast.literal_eval(s[s.index('RECTS := [')+9:s.index('const COLOURS')].strip()); S, H, SUTUN = 10, 600, 5; X0, Y0 = 300, 560
KEMER = {0: (-1.9, 24.4), 1: (.6, 24.8), 2: (-.3, 24.8), 3: (-.5, 23.9), 4: (.6, 25.1), 5: (.9, 26), 6: (4.4, 25.8), 7: (.6, 24.8), 12: (-1.3, 17.8), 13: (-3.5, 23.3), 9: (0, 26), 10: (.6, 26), 8: (0, 25.6)}
SIL = [(-6.5, 1.6), (-3.2, 8), (-1.4, 13.2), (-1, 30), (40, 30), (40, -.7), (7.5, -.7), (6, 1.2)]      # koşu karesinden çıkan gövde (kemere göre)
AL = {9: [(-5.2, -1.6), (-5, 6), (-7.2, 8), (-7, 13.5), (-9, 21), (30, 24), (30, 4), (5.4, -1.6)], 10: [(-5.2, -1.6), (-5, 6), (-7.2, 8), (-7, 13), (-11, 18), (30, 30), (30, 2), (5.4, -1.6)]}
AL[8] = AL[9]
# Ayakta nişan karesinin (8) katmanları, hücre pikseli.
KOL = [(236, 220), (262, 214), (290, 216), (340, 208), (440, 211), (456, 216), (487, 221), (487, 237), (458, 241), (450, 249), (436, 249), (430, 264), (400, 284), (380, 291), (360, 289), (340, 273), (325, 275), (300, 285), (272, 288), (250, 285), (238, 268), (235, 245)]
BAS = [(252, 86), (356, 86), (356, 150), (345, 183), (334, 187), (318, 179), (300, 166), (275, 158), (250, 158)]
ATKI = [(222, 180), (255, 156), (275, 157), (300, 165), (318, 178), (335, 186), (345, 184), (364, 201), (364, 207), (340, 207), (320, 206), (295, 191), (270, 180), (240, 184), (225, 196)]
OMUZ = [(226, 214), (232, 195), (250, 180), (270, 179), (289, 190), (297, 206), (286, 219), (262, 219), (240, 229), (234, 226)]
GOVDE = [(238, 215), (300, 200), (344, 200), (356, 216), (357, 246), (349, 276), (350, 300), (256, 300), (244, 285)]
def kare(n, M=None):
    r = RECTS[n]; k = (.086 if n < 8 else .08)*S; T = np.float32([[k, 0, X0+(r[0]-r[4])*k], [0, k, Y0+(r[1]-r[5])*k]]); T = T if M is None else (np.vstack([M, [0, 0, 1]])@np.vstack([T, [0, 0, 1]]))[:2]
    return cv2.warpAffine(A[r[1]:r[1]+r[3], r[0]:r[0]+r[2]], T.astype(np.float32), (H, H), flags=cv2.INTER_AREA)
def alan(q, y=1.2): m = np.zeros((H, H), np.uint8); cv2.fillPoly(m, [np.float32(q).round().astype(np.int32)], 255, cv2.LINE_AA); return cv2.GaussianBlur(m, (0, 0), y)[..., None]/255.
def maske(p, k, M=None): q = np.float32([(X0+(k[0]+a)*S, Y0-(k[1]+b)*S) for a, b in p]); return alan(q if M is None else q@M[:, :2].T+M[:, 2])
ust_uste = lambda alt, ust: ust+alt*(1-ust[..., 3:]/255)
dondur = lambda im, o, aci, kay=(0, 0): cv2.warpAffine(im, cv2.getRotationMatrix2D(o, -aci, 1)+[[0, 0, kay[0]], [0, 0, kay[1]]], (H, H), flags=cv2.INTER_CUBIC).clip(0, 255)
def cubuk(im, p, w, renk):
    """Yuvarlak uçlu, konturlu ve ışıklı kol parçası."""
    p = [np.int32(np.float32(q)*8) for q in p]
    for kal, r, d in ((w+5, (20, 15, 16), 0), (w, renk, 0), (w*.34, [min(255, c*1.55+14) for c in renk], -w*.2)):
        m = np.zeros((H, H), np.uint8); cv2.line(m, tuple(int(v) for v in p[0]+[int(d*-6), int(d*3)]), tuple(int(v) for v in p[1]+[int(d*-6), int(d*3)]), 255, int(round(kal)), cv2.LINE_AA, 3)
        m = cv2.GaussianBlur(m, (0, 0), .7 if d == 0 else 2.2)[..., None]/255.; im = im*(1-m)+np.float32([*r, 255])*m
    return im
def gogus():
    """Kol kalkınca görünen zırhlı göğüs: koyu kumaş, göğüs plakası, yan ışık."""
    y, x = np.mgrid[0:H, 0:H].astype(np.float32); v = 30+34*np.exp(-((x-322)/26)**2)-.10*(y-200); o = np.dstack([v*1.08, v, v*1.02, np.full((H, H), 255, np.float32)])
    for p, r in (([(296, 206), (338, 204), (352, 220), (350, 240), (322, 249), (298, 240)], (92, 84, 86)), ([(302, 210), (336, 208), (344, 218), (320, 224), (302, 220)], (150, 142, 146)), ([(306, 256), (344, 253), (341, 268), (308, 271)], (70, 64, 66)), ([(306, 275), (341, 272), (341, 287), (308, 289)], (62, 56, 58))):
        k = alan([(300+(a-322)*1.08+22, b+(1.5 if b > 230 else -1.5)) for a, b in p], 1.2); o[..., :3] = o[..., :3]*(1-k)+np.float32([18, 13, 14])*k; m = alan(p, 1); o[..., :3] = o[..., :3]*(1-m)+np.float32(r)*m
    return o
def asagi(aci, bas, kay):
    """Ayakta nişan karesinden aşağı nişan alan gövde: (gövde ile baş, kol ile silah)."""
    a = kare(8); kol, kafa = a*alan(KOL, .8), a*alan(BAS, .8); g = alan(KOL, 1.6)
    t = a*(1-g)*(1-alan(BAS, .8))*(1-alan([(362, 207), (510, 190), (510, 310), (359, 300)], .8))+gogus()*g*alan(GOVDE); t = ust_uste(ust_uste(t, dondur(kafa, (300, 180), bas)), a*alan(ATKI, .8))
    el = cv2.getRotationMatrix2D((262, 208), -aci, 1)@[412, 262, 1]+kay; dirsek = (np.float32([346, 226])+el)/2+[14, 4]
    uzak = cubuk(cubuk(np.zeros_like(a), ((346, 226), dirsek), 25, (58, 52, 54)), (dirsek, el), 21, (112, 104, 108)); return t, ust_uste(ust_uste(uzak, dondur(kol, (262, 208), aci, kay)), a*alan(OMUZ, .8))
def birlestir(alt, ust, egim, *nisan):
    a = kare(alt); a *= 1-maske(SIL, KEMER[alt]); u, v = KEMER[ust], KEMER[alt]; M = cv2.getRotationMatrix2D((X0+u[0]*S, Y0-u[1]*S), -egim, 1).astype(np.float32); M[:, 2] += ((v[0]-u[0])*S, (u[1]-v[1])*S)
    if not nisan: return ust_uste(a, kare(ust, M)*maske(AL[ust], u, M))
    g, kol = [cv2.warpAffine(x, M, (H, H), flags=cv2.INTER_CUBIC).clip(0, 255) for x in asagi(*nisan)]; return ust_uste(ust_uste(a, g*maske(AL[ust], u, M)), kol)
if __name__ == '__main__':
    CAPRAZ, DIK = (40, 16, (26, 4)), (78, 24, (72, 6)); L = [(i, 9, 6) for i in range(8)]+[(12, 9, 3), (13, 9, 3), (12, 10, 2), (13, 10, 2)]+[(i, 8, 8, *CAPRAZ) for i in range(8)]+[(12, 8, 6, *CAPRAZ), (13, 8, 6, *CAPRAZ), (12, 8, 8, *DIK), (13, 8, 8, *DIK)]
    o = np.zeros((H*5, H*SUTUN, 4), np.float32)
    for i, l in enumerate(L): o[i//SUTUN*H:i//SUTUN*H+H, i % SUTUN*H:i % SUTUN*H+H] = birlestir(*l)
    if len(sys.argv) > 1: c = o[..., :3]+110*(1-o[..., 3:]/255); cv2.imwrite(sys.argv[1], cv2.resize(c.clip(0, 255).astype(np.uint8), (1800, 1800), interpolation=cv2.INTER_AREA))
    o[..., :3] *= 255/np.maximum(o[..., 3:], 1); cv2.imwrite(KOK+'assets/hd/nisan12.png', o.clip(0, 255).astype(np.uint8))
