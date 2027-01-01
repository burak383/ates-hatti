#!/usr/bin/env python3
"""13.3 silah kaplaması maskeleri: kahraman atlaslarındaki tüfeğin yeri -> assets/hd/silah/<atlas>.png (dörtte bir ölçü, gri).
Her karede namlu ucu nişan yönünde en uçtaki dolu noktadır; tüfek oradan geriye uzanan şerittir. --bak DOSYA: denetim resmi."""
import os, re, sys
import cv2, numpy as np
B = os.path.dirname(os.path.abspath(__file__)); K = B + '/../../../assets/hd/'
src = open(B + '/../../../oyun/oyuncu/hd_komando.gd').read()
RECTS = [list(map(int, m)) for m in re.findall(r'\[(\d+),(\d+),(\d+),(\d+),\d+,\d+\]', src.split('const RECTS')[1].split('var kim')[0])]
ARA = [list(map(int, m)) for m in re.findall(r'\[(\d+),(\d+),(\d+),(\d+),\d+,\d+,', src.split('const ARA')[1].split('var ek')[0])]
# atlas -> [(kutu, açı, birim başına piksel)]
def kareler(ad, w):
    if ad == 'komando':
        a = {9: -42, 10: -72}
        return [(r, a.get(i, 0), 1 / (.086 if i < 8 else (.0715 if i >= 14 else .08))) for i, r in enumerate(RECTS) if i != 15]
    if ad == 'kosu10': return [(r, 0, r[3] / 45.0) for r in ARA]
    if ad == 'nisan12':
        aci = [-33] * 10 + [-74] * 2 + [48] * 10 + [84] * 2
        return [([i % 5 * 600, i // 5 * 600, 600, 600], aci[i], 10.0) for i in range(24)]
    o = w / 500.0; aci = {4: 0, 5: -42, 6: 40, 7: -80, 8: 0, 9: 0, 10: 0, 11: 0}
    return [([round(i % 4 * 125 * o), round((i // 4 * 125 + (12 if i > 7 else 2)) * o), int(124 * o), int((109 if i > 7 else 121) * o)], a, o / .39) for i, a in aci.items()]

BOY, YARIM = 15.5, 2.3      # tüfeğin boyu ve yarı kalınlığı, oyun birimi
def tufek(im, kutu, aci, b):
    x, y, w, h = kutu; p = im[y:y + h, x:x + w].astype(np.float32) / 255; al = p[..., 3] > .5
    g, r, m = p[..., 1], p[..., 2], p[..., 0]; kizil = r - np.maximum(g, m) > .12
    dolu = al & ~kizil; yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    if abs(aci) < 60: dolu &= xx > w * .3
    if aci >= 0 and aci < 20: dolu &= yy < h * .8        # öne basan ayak namlu sayılmasın
    if aci > 20: dolu &= (yy < h * (.72 if aci < 60 else .775)) & (p[..., :3].max(2) < .6) & (xx > w * .45)      # bacak zırhı açık renkli
    en = (-1, None)
    koyu = al & ~kizil & (p[..., :3].max(2) < .5)
    for d in (range(-3, 4) if aci > 20 else range(-10, 11, 2)):
        t = np.radians(aci + d); ux, uy = np.cos(t), np.sin(t); ileri = xx * ux + yy * uy; yan = -xx * uy + yy * ux
        s = ileri[dolu]
        if s.size == 0: continue
        for yer in np.quantile(yan[dolu][s > s.max() - 1.2 * b], (.1, .3, .5, .7, .9)):
            hat = dolu & (np.abs(yan - yer) < .5 * b); uc = ileri[hat].max() if hat.any() else 0
            ser = (np.abs(yan - yer) < YARIM * b) & (ileri > uc - BOY * b) & (ileri <= uc + 2)
            ince = (np.abs(yan - yer) < .8 * b) & (ileri > uc - 5 * b)         # namlu: şeridin ortası dolu, kıyısı boş
            bos = (np.abs(yan - yer) > 1.6 * b) & (np.abs(yan - yer) < 3 * b) & (ileri > uc - 4 * b)
            puan = al[ince].mean() - .7 * al[bos].mean() + (.9 * koyu[ser].mean() if aci > 20 else .35 * al[ser].mean()) - abs(d) * .006
            if puan > en[0]: en = (puan, (ux, uy, yer, uc, ileri, yan))
    ux, uy, yer, uc, ileri, yan = en[1]
    gen = np.where(ileri > uc - 6 * b, 1.7, YARIM) * b
    ser = np.clip((gen - np.abs(yan - yer)) / 4 + .5, 0, 1) * np.clip((ileri - uc + BOY * b) / (2 * b), 0, 1) * (ileri < uc + 4)
    isik = p[..., :3].max(2); acik = np.clip((isik - .62) * 8, 0, 1)       # açık renkli eldiven boyanmaz
    return ser * al * (1 - kizil) * (1 - acik), en[0]

# Aşağı nişanda silah gövdenin önünde kalır: iki kahramanda 12. ve 22. karenin tüfeği elle çizildi (hücre pikseli)
ELLE = {'hayalet': {12: [(300, 262), (318, 262), (355, 310), (412, 370), (470, 432), (470, 450), (455, 448), (405, 398), (370, 365), (335, 330)],
                    22: [(305, 290), (325, 290), (332, 400), (348, 490), (350, 545), (332, 550), (322, 490), (312, 400), (305, 340)]},
        'muhendis': {12: [(290, 250), (335, 283), (375, 322), (408, 352), (437, 378), (418, 400), (388, 385), (345, 340), (318, 315), (275, 275)],
                     22: [(303, 305), (328, 305), (340, 370), (345, 430), (348, 505), (318, 505), (310, 440), (303, 370)]}}

def ornek(im, dosya, liste, i):
    """Örnek karenin maskesi ve kutusu; aşağı nişanda gövde her karede aynı kesittir (nisan.py), maske öteki karelere taşınır."""
    el = ELLE.get(dosya.split('/')[-1].split('_')[0]); (x, y, w, h), aci, b = liste[i if el else i + (5 if i == 12 else 0)]
    if el:
        ref = np.zeros((h, w), np.float32); cv2.fillPoly(ref, [np.array(el[i], np.int32)], 1, cv2.LINE_AA); ref *= im[y:y + h, x:x + w, 3] / 255.0
    else: ref = tufek(im, [x, y, w, h], aci, b)[0]
    al = im[..., 3:] / 255.0; gri = (im[..., :3] * al + 220 * (1 - al)).astype(np.uint8)
    tepe = np.nonzero(im[y:y + h, x + 280:x + 370, 3].max(1) > 128)[0][0]; a, c = 240, tepe - 6      # baş ve göğüs: her karede aynı
    return ref, a, c, gri, gri[y + c:y + c + 150, x + a:x + a + 130]

def yap(ad, dosya):
    im = cv2.imread(K + dosya + '.png', cv2.IMREAD_UNCHANGED); m = np.zeros(im.shape[:2], np.float32)
    liste = kareler(ad, im.shape[1])
    orn = {i: ornek(im, dosya, liste, i) for i in (12, 22)} if ad == 'nisan12' else {}
    for i, (kutu, aci, b) in enumerate(liste):
        x, y, w, h = kutu
        if orn and i >= 12:
            ref, a, c, gri, kes = orn[12 if i < 22 else 22]
            _, _, yer, _ = cv2.minMaxLoc(cv2.matchTemplate(gri[y:y + h, x:x + w], kes, cv2.TM_SQDIFF))
            t = cv2.warpAffine(ref, np.float32([[1, 0, yer[0] - a], [0, 1, yer[1] - c]]), (w, h))
        else: t, _ = tufek(im, kutu, aci, b)
        m[y:y + h, x:x + w] = np.maximum(m[y:y + h, x:x + w], t)
    m = cv2.GaussianBlur(m, (0, 0), 1.5)
    k = cv2.resize(m, None, fx=.25, fy=.25, interpolation=cv2.INTER_AREA); cik = K + 'silah/' + dosya.split('/')[-1] + '.png'
    cv2.imwrite(cik, (k * 255).astype(np.uint8))
    a = im[..., 3:].astype(np.float32) / 255; z = im[..., :3] * a + 90 * (1 - a); z = z * (1 - m[..., None] * .75) + np.array([0, 230, 60]) * m[..., None] * .75
    return cv2.resize(z.clip(0, 255).astype(np.uint8), None, fx=.36, fy=.36, interpolation=cv2.INTER_AREA)

# Menü askerleri tek resimdir: tüfeğin dış çizgisi elle, 400 piksel genişliğe göre
MENU = {'asker': [(0, 76), (25, 68), (95, 64), (125, 76), (185, 82), (190, 106), (150, 101), (110, 98), (100, 140), (76, 132), (84, 104), (70, 98), (30, 96), (0, 92)],
        'asker_hayalet': [(0, 80), (58, 80), (60, 72), (140, 70), (195, 84), (195, 100), (130, 97), (127, 145), (104, 142), (110, 108), (60, 104), (0, 97)],
        'asker_kizil': [(18, 92), (112, 92), (180, 104), (180, 126), (120, 113), (90, 108), (28, 118), (18, 108)],
        'asker_muhendis': [(92, 78), (120, 68), (215, 72), (262, 84), (262, 106), (215, 101), (185, 104), (180, 146), (157, 142), (165, 108), (120, 97), (92, 92)]}
def menu(ad, cok):
    from PIL import Image
    im = np.array(Image.open(K + 'menu/' + ad + '.webp').convert('RGBA')).astype(np.float32) / 255; m = np.zeros(im.shape[:2], np.float32)
    cv2.fillPoly(m, [(np.array(cok) * im.shape[1] / 400).astype(np.int32)], 1, cv2.LINE_AA)
    r, g, b = im[..., 0], im[..., 1], im[..., 2]
    if ad == 'asker': m *= 1 - np.clip((r - np.maximum(g, b) - .12) * 8, 0, 1)
    m = cv2.GaussianBlur(m, (0, 0), 1.5) * im[..., 3]
    cv2.imwrite(K + 'silah/' + ad + '.png', (cv2.resize(m, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA) * 255).astype(np.uint8))
    z = im[..., [2, 1, 0]] * im[..., 3:] + .35 * (1 - im[..., 3:]); return ((z * (1 - m[..., None] * .6) + np.array([0, .9, .25]) * m[..., None] * .6) * 255).astype(np.uint8)

os.makedirs(K + 'silah', exist_ok=True); bak = {ad: menu(ad, c) for ad, c in MENU.items()}
for ek in ('', 'kahraman/hayalet_', 'kahraman/muhendis_', 'kahraman/kizil_'):
    for ad in ('komando', 'kosu10', 'nisan12', 'tirman05'): bak[ek + ad] = yap(ad, ek + ad)
if '--bak' in sys.argv:
    for k, v in bak.items(): cv2.imwrite(sys.argv[-1] + '/' + k.replace('/', '_') + '.jpg', v)
