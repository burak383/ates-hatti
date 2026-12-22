"""Arka planı sağa genişletir: python3 genis.py NN YENI.png -> assets/hd/ufuk/NN.jpg (7680x2304).
YENI: sol 1344/3136'sı eski çizimin sağ yarısı, gerisi yeni manzara (docs/ARKA_PLAN_PROMPTLARI.md)."""
import sys, os
import cv2, numpy as np
sys.dont_write_bytecode = True; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sr
from buyut import R
def genis(no, yeni, eski=None, cizgi=0, H=2304, W=7680):
    y = f'{R}hd/ufuk/{int(no):02d}.jpg'; a = cv2.imread(eski or y); a = cv2.resize(a[:, :a.shape[0]*2], (H*2, H), interpolation=cv2.INTER_AREA); b = cv2.imread(yeni)
    if cizgi: n = int(cizgi); q = np.linspace(0, 1, 9, dtype=np.float32)[None, :, None]; b[:, n-4:n+5] = b[:, n-5:n-4]*(1-q)+b[:, n+5:n+6]*q   # üreticinin bıraktığı kıl payı dikey çizgi
    if b.shape[0] < H: b = sr.buyut(sr.model('realesr-animevideov3'), b[..., ::-1].copy())[..., ::-1]
    b = cv2.resize(b, (round(b.shape[1]*H/b.shape[0]), H), interpolation=cv2.INTER_AREA)
    # Yeni resmin sol parçası eski çizimle hizalanır (üretici birkaç piksel kaydırabiliyor).
    f = .25; g = lambda i: cv2.GaussianBlur(cv2.cvtColor(cv2.resize(i, None, fx=f, fy=f, interpolation=cv2.INTER_AREA), cv2.COLOR_BGR2GRAY), (0, 0), 2); s = cv2.SIFT_create(4000); G, B = g(a[:, H:]), g(b[:, :H])
    k1, d1 = s.detectAndCompute(B, None); k2, d2 = s.detectAndCompute(G, None); m = [p for p, q in cv2.BFMatcher().knnMatch(d1, d2, 2) if p.distance < .75*q.distance]
    M, ic = cv2.estimateAffine2D(np.float32([k1[p.queryIdx].pt for p in m])/f, np.float32([k2[p.trainIdx].pt for p in m])/f, ransacReprojThreshold=8); print('eşleşme', len(m), int(ic.sum()), M.round(3).tolist())
    M[0, 2] += H; c = cv2.warpAffine(b, M, (W, H), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)
    # Renk farkı düzeltilir, eskiden yeniye geniş geçiş yapılır.
    o = c.astype(np.float32); u = slice(H+80, H+1100); fark = (cv2.GaussianBlur(a[:, u], (0, 0), 90).astype(np.float32)-cv2.GaussianBlur(c[:, u], (0, 0), 90)).mean(1, keepdims=True); x = np.arange(W, dtype=np.float32)[None, :, None]; o += np.clip(fark, -12, 12)*np.clip(1-(x-H-600)/2600, 0, 1)
    t = np.clip((x-H-420)/260, 0, 1); t = t*t*(3-2*t); e = np.zeros_like(o); e[:, :H*2] = a; o = np.where(x < H*2, e*(1-t)+o*t, o)
    sag = int(M[0, 0]*b.shape[1]+M[0, 2]); print('sağ kenar', sag); cv2.imwrite(y, cv2.resize(np.clip(o[:, :min(sag-6, W)], 0, 255).astype(np.uint8), (W, H), interpolation=cv2.INTER_AREA), [cv2.IMWRITE_JPEG_QUALITY, 90])
if __name__ == '__main__': genis(*sys.argv[1:])
