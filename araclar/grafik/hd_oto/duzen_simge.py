"""Bölüm düzenleyici simgeleri: testler/duzen_simge.tscn'in saydam fotoğrafları -> assets/hd/duzen (simge.webp + simge.json 8 piksel/birim,
patron/<tur>.webp 5 piksel/birim, tema.webp).   python3 duzen_simge.py KLASOR"""
import cv2, json, os, sys, numpy as np
K = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../'); H = K+'assets/hd/duzen/'; os.makedirs(H+'patron', exist_ok=True)
G = sys.argv[1]; yer = json.load(open(G+'/yer.json', encoding='utf-8')); kayit = {}; parca = []
def kes(ad):
    d, ix, iy = yer[ad]; im = cv2.imread(f'{G}/{d}.png', cv2.IMREAD_UNCHANGED).astype(np.float32)
    if ad in ('boss_kum_solucani', 'boss_kanal_yiyici'):      # kum maskesi siyah zemin bırakır: kenardan başlayan siyah silinir
        siyah = (im[..., :3].max(2) < 14).astype(np.uint8); n, l, s, _ = cv2.connectedComponentsWithStats(siyah); im[l == s[1:, 4].argmax()+1] = 0
    a = im[..., 3]; cx, cy = ix*8, iy*8; maske = (a > 10).astype(np.uint8)
    n, l, s, _ = cv2.connectedComponentsWithStats(cv2.dilate(maske, np.ones((25, 25), np.uint8)))
    if len(ad) == 1:      # işarete yakın parçalar; uzaktaki mermi alınmaz
        tut = [i for i in range(1, n) if s[i][0]-200 < cx < s[i][0]+s[i][2]+200]; a = a*np.isin(l, tut)
    else: a = a*np.isin(l, [i for i in range(1, n) if s[i][0]+s[i][2] > 1520 and s[i][0] < 3340])      # arenanın ışık direkleri
    ys, xs = np.where(a > 10); x0, x1, y0, y1 = xs.min(), xs.max()+1, ys.min(), ys.max()+1; im = im[y0:y1, x0:x1]; a = a[y0:y1, x0:x1]
    im[..., :3] = np.clip(im[..., :3]*255/np.maximum(a, 1)[..., None], 0, 255); im[..., 3] = a      # saydam zeminde renk alfayla çarpılmış gelir
    return im.astype(np.uint8), round((x0-cx)/8, 2), round((y0-cy)/8, 2)
ESKI = json.load(open(H+'simge.json', encoding='utf-8')) if '--ekle' in sys.argv else {}
if 'P' in yer:      # balık suyun altında bekler, fotoğrafta görünmez: kendi karesi
    ad = 'balik_ziplama_3'; k = json.load(open(K+'assets/hd/oto/oto.json'))[ad]; im = cv2.imread(f'{K}assets/hd/oto/{ad}.png', cv2.IMREAD_UNCHANGED)
    im = cv2.resize(im, (round(k[2]*8), round(k[3]*8)), interpolation=cv2.INTER_AREA); parca.append(('P', im, -k[2]/2, -k[3]/2)); del yer['P']
for ad in yer:
    im, ox, oy = kes(ad)
    if len(ad) == 1: parca.append((ad, im, ox, oy)); continue
    im = cv2.resize(im, None, fx=5/8, fy=5/8, interpolation=cv2.INTER_AREA); cv2.imwrite(f'{H}patron/{ad}.webp', im, [cv2.IMWRITE_WEBP_QUALITY, 82])
    kayit[ad] = [0, 0, im.shape[1], im.shape[0], ox, oy]
parca.sort(key=lambda p: -p[1].shape[0]); W = 2048; x = y = sat = 0; z = np.zeros((4096, W, 4), np.uint8)
for ad, im, ox, oy in parca:
    h, w = im.shape[:2]
    if x+w+4 > W: x, y, sat = 0, y+sat+4, 0
    z[y:y+h, x:x+w] = im; kayit[ad] = [x, y, w, h, ox, oy]; x += w+4; sat = max(sat, h)
cv2.imwrite(H+'simge.webp', z[:y+sat], [cv2.IMWRITE_WEBP_QUALITY, 86]); kayit = {**{k: v for k, v in ESKI.items() if len(k) > 1}, **kayit}; json.dump(kayit, open(H+'simge.json', 'w', encoding='utf-8'), ensure_ascii=False)
B = [1, 2, 3, 4, 5, 6, 7, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21]; t = np.zeros((4*180, 5*360, 3), np.uint8)      # DuzenListe.TEMA sırası
for i, n in enumerate(B):
    im = cv2.imread(f'{K}assets/hd/ufuk/{n:02d}.jpg'); h, w = im.shape[:2]; im = im[:, int(w*.2):int(w*.2)+h*2]
    t[i//5*180:i//5*180+180, i%5*360:i%5*360+360] = cv2.resize(im, (360, 180), interpolation=cv2.INTER_AREA)
cv2.imwrite(H+'tema.webp', t, [cv2.IMWRITE_WEBP_QUALITY, 84]); print(len(kayit), 'simge', y+sat)
