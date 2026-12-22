"""Geçiş arka planlarının HD sürümü: 426x240 resim, büyük kaynağa hizalanıp 1704x960 alınır (assets/hd/gecis)."""
import os, cv2, numpy as np
K = os.path.dirname(os.path.abspath(__file__))+'/../../..'; os.makedirs(K+'/assets/hd/gecis', exist_ok=True)
for ad, kay in (('karakol', 'arka_karakol'), ('nehir', 'arka_nehir'), ('helipad', 'arka_magma_helipad')):
    a = cv2.imread(f'{K}/assets/gecis/arka_{ad}.png'); s = cv2.imread(f'{K}/araclar/grafik/v548/kaynak/{kay}.png'); A = cv2.resize(a, (1704, 960), interpolation=cv2.INTER_CUBIC); o = cv2.ORB_create(6000); bul = cv2.GaussianBlur
    f = 1704/s.shape[1]; S = cv2.resize(s, None, fx=f, fy=f, interpolation=cv2.INTER_AREA if f < 1.1 else cv2.INTER_CUBIC); k1, d1 = o.detectAndCompute(bul(S, (0, 0), 3), None); k2, d2 = o.detectAndCompute(bul(A, (0, 0), 3), None)
    m = sorted(cv2.BFMatcher(cv2.NORM_HAMMING, True).match(d1, d2), key=lambda x: x.distance)[:900]; M, ic = cv2.estimateAffine2D(np.float32([k1[q.queryIdx].pt for q in m]), np.float32([k2[q.trainIdx].pt for q in m]), ransacReprojThreshold=5)
    W = cv2.warpAffine(S, M, (1704, 960), flags=cv2.INTER_CUBIC); mk = cv2.erode(cv2.warpAffine(np.full(S.shape[:2], 255, np.uint8), M, (1704, 960)), np.ones((9, 9), np.uint8)); fark = np.abs(bul(W, (0, 0), 6).astype(int)-bul(A, (0, 0), 6))[mk > 0].mean()
    print(ad, s.shape, int(ic.sum()), len(m), 'fark', round(float(fark), 1), 'kapsama', round(float((mk > 0).mean()), 2), M.round(3).tolist())
    y = cv2.GaussianBlur((mk > 0).astype(np.float32), (0, 0), 6)[..., None]*(mk[..., None] > 0); cv2.imwrite(f'{K}/assets/hd/gecis/arka_{ad}.jpg', (W*y+A*(1-y)).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 91])
    b = f'arka_{ad}.jpg'; open(f'{K}/assets/hd/gecis/{b}.import', 'w').write(f'[remap]\n\nimporter="image"\ntype="Image"\n\n[deps]\n\nsource_file="res://assets/hd/gecis/{b}"\n\n[params]\n')
