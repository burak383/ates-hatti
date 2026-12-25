"""Bitiş sahnesi (araclar/grafik/v543/kaynak/bitis_sahnesi.png) -> assets/hd/hikaye/bitis.webp ve sallanan helikopter
yaması (8 piksel = 1 birim). torch gerekir, bkz. sr.py."""
import cv2, numpy as np, os, sr
K = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../')
im = cv2.imread(K+'araclar/grafik/v543/kaynak/bitis_sahnesi.png')
im = cv2.resize(im, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA)
b = sr.buyut(sr.model('RealESRGAN_x4plus_anime_6B'), im[..., ::-1].copy())[..., ::-1]
en = round(b.shape[0]*426/240); x = (b.shape[1]-en)//2
b = cv2.resize(b[:, x:x+en], (426*8, 240*8), interpolation=cv2.INTER_AREA)
Q = [cv2.IMWRITE_WEBP_QUALITY, 92]
cv2.imwrite(K+'assets/hd/hikaye/bitis.webp', b, Q)
x0, y0, x1, y1 = [v*8 for v in (238, 12, 330, 62)]
h = b[y0:y1, x0:x1]; yy, xx = np.mgrid[0:y1-y0, 0:x1-x0]
al = np.clip(np.minimum.reduce([xx, yy, x1-x0-1-xx, y1-y0-1-yy])/48, 0, 1)*255
cv2.imwrite(K+'assets/hd/hikaye/bitis_heli.webp', np.dstack([h, al.astype(np.uint8)]), Q)
