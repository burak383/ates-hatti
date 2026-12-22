"""8. bölümün gözetleme evleri ve düşman botu: v1221/ içindeki pembe zeminli Nano Banana çizimlerinden assets/hd/oto/nehir_*.png."""
import json, os, sys
import cv2, numpy as np
sys.dont_write_bytecode = True; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from buyut import R, ice
K = os.path.dirname(os.path.abspath(__file__))+'/v1221/'
def anahtar(a):   # pembe zemin saydam olur, kenardaki pembe yansıma temizlenir
    b, g, r = [a[..., i].astype(np.float32) for i in range(3)]; m = np.minimum(b, r)-g; al = 1-np.clip((m-30)/150, 0, 1); al = np.clip((cv2.GaussianBlur(al, (0, 0), .7)-.12)/.8, 0, 1); f = np.maximum(m, 0)
    return np.dstack([b-f, g, r-f, al*255]).clip(0, 255).astype(np.uint8)
def silah(a):         # tripod üstündeki makineli tüfek (evin önünden ayrılır)
    x0, y0, x1, y1 = 366, 452, 546, 582; s = a[y0:y1, x0:x1].copy(); m = np.full(s.shape[:2], cv2.GC_BGD, np.uint8); h = cv2.cvtColor(s, cv2.COLOR_BGR2HSV); gri = (h[..., 1] < 95) | ((h[..., 0] > 28) & (h[..., 0] < 60)) | (h[..., 2] < 34)
    y, x = np.mgrid[y0:y1, x0:x1]; ic = ((y > 460) & (y < 512) & (x > 373) & (x < 541)) | ((y >= 505) & (abs(x-475) < (y-490)*.72)); ic &= ~((x > 418) & (x < 452) & (y > 520) & (x > 475-(y-500)*.3)); m[ic] = cv2.GC_PR_BGD; m[ic & gri] = cv2.GC_PR_FGD
    cv2.grabCut(s, m, None, np.zeros((1, 65)), np.zeros((1, 65)), 6, cv2.GC_INIT_WITH_MASK); al = (np.isin(m, (1, 3)) & ~((y > 514) & (h[..., 1] > 70) & (h[..., 0] < 24) & (h[..., 2] > 34))).astype(np.uint8); n, l, st, _ = cv2.connectedComponentsWithStats(al); al = np.isin(l, [i for i in range(1, n) if st[i, 4] > 60]).astype(np.float32)*255
    return np.dstack([s, cv2.GaussianBlur(al, (0, 0), .8).astype(np.uint8)])
def ev(ad, cikis):
    a = cv2.imread(K+ad); g = silah(a); d = a.copy()   # tüfeğin yeri aynı duvarın temiz yerinden kapatılır
    d[455:578, 366:420] = d[455:578, 352:366][:, np.r_[13:-1:-1, 0:14, 13:-1:-1, 0:12]] if ad.startswith('ev1') else d[455:578, 354:372][:, np.r_[17:-1:-1, 0:18, 17:-1:-1]]
    d[455:578, 420:450] = d[372:455, 420:450][np.r_[0:83, 82:42:-1]]; sag = d[455:578, 606:684]; d[455:578, 450:606] = np.hstack([sag, sag[:, ::-1]])
    q = anahtar(d)[26:, 36:830]; ust, alt = q[:600], q[600:]; alt = cv2.resize(alt, None, fx=1, fy=(134*794/82-600)/len(alt), interpolation=cv2.INTER_CUBIC); q = np.vstack([ust, alt]); y = f'{R}hd/oto/{cikis}.png'; cv2.imwrite(y, q); ice(y); T[cikis] = [0, 0, 82, 134]; return g
def bot(g):
    q = anahtar(cv2.imread(K+'bot.jpg')); q[240:350, 1050:1215, 3] = np.where(q[240:350, 1050:1215, 3] > 246, 255, 0); k = 1256/86; c = np.zeros((round(42*k), 1256, 4), np.uint8); p = q[112:634, 48:1304]; c[:522] = p
    s = cv2.resize(g, None, fx=k/9.68, fy=k/9.68, interpolation=cv2.INTER_CUBIC); y, x = round(9.2*k), round(7.6*k); t = c[y:y+s.shape[0], x:x+s.shape[1]]; m = s[..., 3:]/255.; t[..., :3] = t[..., :3]*(1-m)+s[..., :3]*m; t[..., 3] = np.maximum(t[..., 3], s[..., 3])
    for i in range(2):
        if i: r = c[88:112, 708:788].copy(); c[88:112, 708:788] = r[:, ::-1]
        y = f'{R}hd/oto/nehir_dusman_botu_{i}.png'; cv2.imwrite(y, c); ice(y); T[f'nehir_dusman_botu_{i}'] = [0, 0, 86, 42]
if __name__ == '__main__':
    T = json.load(open(R+'hd/oto/oto.json')); g = ev('ev1.jpg', 'nehir_kulube'); ev('ev2.jpg', 'nehir_kulube2'); bot(g); json.dump(dict(sorted(T.items())), open(R+'hd/oto/oto.json', 'w'), separators=(',', ':'))
