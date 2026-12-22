"""Ağır Mech HD: mor kenar kalıntısını siler, hasarlı (_t top, _r roketatar, _tr ikisi) çizimleri üretir, tabloyu bağlar."""
import json, os
import numpy as np, cv2
from PIL import Image
P = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../assets/hd/p16/')
KAY = {'me_yuru0': 0, 'me_yuru1': -7, 'me_comel': 0, 'me_zipla': 0}
def temiz(a, kenar=False):
    r, g, b = [a[..., i].astype(int) for i in range(3)]; mor = np.minimum(r, b)-g
    if kenar:      # yalnızca saydam kenara komşu 5 piksel
        mor = np.where(cv2.dilate((np.pad(a[..., 3], 1)[1:-1, 1:-1] < 60).astype(np.uint8), np.ones((9, 9), np.uint8)) > 0, mor, 0)
    a = a.copy(); a[(mor > 90) & (np.abs(r-b) < 110), 3] = 0; f = (mor > 14) & (a[..., 3] > 0); a[f, 0] = 16; a[f, 1] = 14; a[f, 2] = 38; return a
def yak(a, kutu, tohum, delik):
    """kutu içini kömürleştirir, kenarını kemirir, kor çatlakları ekler."""
    x0, y0, x1, y1 = kutu; o = a.astype(np.float32); s = o[y0:y1, x0:x1]; h, w = s.shape[:2]; r = np.random.default_rng(tohum)
    n = cv2.resize(r.random((h//7+2, w//7+2)).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC); gri = s[..., :3].mean(2, keepdims=True)
    y, x = np.mgrid[0:h, 0:w]; ken = np.minimum(np.minimum(x, w-1-x), np.minimum(y+40, h-1-y))/8; m = np.clip(ken, 0, 1)[..., None]
    kom = gri*.30*np.array([1.05, .95, 1])+6; kor = (np.abs(n-.5) < .035)[..., None]; kom = np.where(kor, np.array([255, 120, 30])*.9, kom); s[..., :3] = s[..., :3]*(1-m)+kom*m
    for cx, cy, R in delik:
        d = np.hypot(x-cx*w, y-cy*h)+(n-.5)*R*1.3; s[..., 3][d < R] = 0; k = (d >= R) & (d < R+2.6); s[k, :3] = (18, 12, 22); k = (d >= R+2.6) & (d < R+4.4) & (n > .45); s[k, :3] = (255, 132, 40)
    o[y0:y1, x0:x1] = s; return o.clip(0, 255).astype(np.uint8)
def roket(a, k): return yak(a, (106+k, 0, 214+k, 50), 3, [(.10, .02, 17), (.62, -.02, 13)])
def top(a, k):
    a = a.copy(); a[132:182, 0:88+max(k, -4)] = 0; return yak(a, (84+k, 134, 146+k, 184), 5, [(.0, .5, 11)])
for f in sorted(os.listdir(P)):
    if f.endswith('.png'):
        a = np.asarray(Image.open(P+f).convert('RGBA')); b = temiz(a, not f.startswith('me_'))
        if not np.array_equal(a, b): Image.fromarray(b).save(P+f)
for ad, k in KAY.items():
    a = np.asarray(Image.open(f'{P}{ad}.png').convert('RGBA'))
    for s, r in (('t', top(a, k)), ('r', roket(a, k)), ('tr', roket(top(a, k), k))): Image.fromarray(r).save(f'{P}{ad}_{s}.png')
T = json.load(open(P+'tablo.json'))
for k in list(T):
    s = k.rsplit('_', 1)[-1]
    if k.startswith('mech_') and s in ('t', 'r', 'tr'):
        v = list(T[k[:-len(s)-1]]); v[0] += '_'+s; T[k] = v      # çapa sağlam kareyle aynı: parça kopunca gövde kaymaz
json.dump(T, open(P+'tablo.json', 'w'), separators=(',', ':'))
