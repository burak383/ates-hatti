"""Bir kez uygulanan son rötuşlar: kare kenarında düz kesilen çizimler, yuvarlak mermiler, kale şeritlerinin ortak ölçeği.
Kullanım: cila.py (buyut.py kare / serit / mermi yeniden çalıştırılınca bir kez daha)."""
import json, os
import cv2, numpy as np
R = os.path.dirname(os.path.abspath(__file__))+'/../../../assets/hd/'
oku = lambda y: cv2.imread(R+y, -1)
def gurultu(n, tohum, s): r = np.random.default_rng(tohum).uniform(-1, 1, n).astype(np.float32); g = cv2.GaussianBlur(r[None], (0, 0), s)[0]; return g/np.abs(g).max()
def erit(y, sol=0, sag=0, ust=0, alt=0):
    """Işık, alev ve duman: kare kenarına doğru saydamlaşır."""
    a = oku(y); h, w = a.shape[:2]; m = np.ones((h, w), np.float32); X, Y = np.arange(w)[None]+.5, np.arange(h)[:, None]+.5
    for d, u in ((X, sol), (w-X, sag), (Y, ust), (h-Y, alt)):
        if u: t = np.clip(d/u, 0, 1); m = m*(t*t*(3-2*t))
    a[..., 3] = (a[..., 3]*m).astype(np.uint8); cv2.imwrite(R+y, a)
def tepe(y, tohum, boy=26, kontur=5):
    """Enkaz: düz kesilen üst kenar kırık bir sırta çevrilir."""
    a = oku(y); w = a.shape[1]; d = boy*(.55+.45*gurultu(w, tohum, 9))
    for x in range(w):
        if a[0, x, 3] > 60: n = int(d[x]); a[:n, x, 3] = 0; a[n:n+kontur, x, :3] = (22, 14, 14)
    cv2.imwrite(R+y, a)
def fbm(h, w, tohum, s, kay=0.):
    r = np.random.default_rng(tohum); o = np.zeros((h, w), np.float32); g = 1.
    for k in range(4):
        u = max(3, int(s/2**k)); n = r.uniform(0, 1, (1200//u+4, 1200//u+4)).astype(np.float32); M = np.float32([[1/u, 0, .5], [0, 1/u, .5+(kay/u) % 90]]); o += g*cv2.remap(n, *np.meshgrid(np.arange(w, dtype=np.float32)/u+1, (np.arange(h, dtype=np.float32)+kay)/u+1), cv2.INTER_CUBIC); g *= .55
    o -= o.min(); return o/o.max()
def bulut(y, i, tohum, koyu, acik, guc, r0):
    """Yumuşak toz / duman: eski karenin biçimini dolduran, soldan üstten ışıklı yuvarlak öbekler."""
    a = cv2.imread(R+y, -1); h, w = a.shape[:2]; D = cv2.erode(a[..., 3], np.ones((9, 9), np.uint8))/255.; ys, xs = np.nonzero(D > .55); r = np.random.default_rng(tohum+i); X, Y = np.meshgrid(np.arange(w, dtype=np.float32)+.5, np.arange(h, dtype=np.float32)+.5)
    n = int(len(ys)/(r0*r0)*2.2)+4; s = r.integers(0, len(ys), n); L = sorted((ys[k], xs[k], r0*r.uniform(.6, 1.5)) for k in s); o = np.zeros((h, w, 4), np.float32)
    for cy, cx, b in L:
        b = min(b, max(6, h-cy+b*.35), cx+2, w-cx+2, cy+2); dx, dy = (X-cx)/b, (Y-cy)/b; d = np.hypot(dx, dy); m = np.clip((1-d)/.8, 0, 1); m = (m*m*(3-2*m)*.85)[..., None]
        v = np.clip(.5-dx*.4-dy*.6, 0, 1)[..., None]; c = np.float32(koyu)[::-1]*(1-v)+np.float32(acik)[::-1]*v; o = o*(1-m)+np.dstack([c*m, m*255])
    p, q = (fbm(h, w, tohum+20, 26, i*6.)-.5)*r0*.75, (fbm(h, w, tohum+30, 26, i*6.)-.5)*r0*.75; o = cv2.remap(o, X-.5+p, Y-.5+q, cv2.INTER_LINEAR, borderValue=0)
    al = o[..., 3]; o[..., :3] *= 255/np.maximum(al[..., None], 1); k = np.ones((h, w), np.float32)
    for d, u in ((X, 10), (w-X, 10), (Y, 10), (h-Y, 12)): t = np.clip(d/u, 0, 1); k = k*(t*t*(3-2*t))
    o[..., 3] = al*guc*k; return o.clip(0, 255).astype(np.uint8)
def hale(y):
    """Siyah konturun dışında kalan lekeli hale silinir."""
    a = oku(y); k = ((a[..., :3].max(2) < 60) & (a[..., 3] > 150)).astype(np.uint8)*255; c, _ = cv2.findContours(k, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); m = np.zeros_like(k); cv2.drawContours(m, c, -1, 255, -1); a[..., 3] = np.minimum(a[..., 3], cv2.GaussianBlur(m, (0, 0), .8)); cv2.imwrite(R+y, a)
def mermi(ad, renkler, kat=8, boy=11):
    n = boy*kat; y, x = np.mgrid[0:n, 0:n]+.5; r = np.hypot(x-n/2, y-n/2)/(n/2); d = [0, .3, .52, .7, .84]; o = np.dstack([np.interp(r, d, [c[k] for c in renkler]) for k in (2, 1, 0)]+[255*np.clip((.92-r)/.06, 0, 1)]); cv2.imwrite(R+f'oto/{ad}.png', o.astype(np.uint8))
def kale():
    """Saldırı, şarj ve ölüm şeritleri bekleme şeridinden küçük çizilmişti: gövde genişliği eşitlenir, taban sabit kalır."""
    def olc(a): p = a[:, :1200, 3] > 60; ys = np.nonzero(p.any(1))[0]; t = ys.max(); xs = np.nonzero(p[t-60:t-20].any(0))[0]; return xs.max()-xs.min(), t
    g0, t0 = olc(oku('serit/kale/Idle.webp'))
    for ad in ('Attack', 'Charge', 'Death'):
        a = oku(f'serit/kale/{ad}.webp'); g, t = olc(a); k = g0/g; print(ad, round(k, 3), t, t0)
        if k < 1.05: continue
        M = np.float32([[k, 0, 600*(1-k)], [0, k, t0-t*k]]); a = a.astype(np.float32); a[..., :3] *= a[..., 3:]/255
        for x in range(0, a.shape[1], 1200): a[:, x:x+1200] = cv2.warpAffine(a[:, x:x+1200], M, (1200, 1200), flags=cv2.INTER_CUBIC)
        a = a.clip(0, 255); a[..., :3] = (a[..., :3]*255/np.maximum(a[..., 3:], 1)).clip(0, 255); cv2.imwrite(R+f'serit/kale/{ad}.webp', a.astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 92])
def tac():
    """Şahmeran'ın kırık tacı: kaynaktan kalan beyaz dama parçaları silinir."""
    a = oku('sahmeran/sahmeran_bas_x.png'); ilk = a[..., 3].copy(); hsv = cv2.cvtColor(a[..., :3], cv2.COLOR_BGR2HSV); m = ((hsv[..., 1] < 75) & (hsv[..., 2] > 140) & (a[..., 3] > 20)).astype(np.uint8)
    n, l, st, _ = cv2.connectedComponentsWithStats(cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))); s = np.zeros_like(m)
    for i in range(1, n):
        if st[i, 4] > 500: s[l == i] = 1
    a[..., 3][cv2.dilate(s, np.ones((9, 9), np.uint8)) > 0] = 0
    n, l, st, _ = cv2.connectedComponentsWithStats((a[..., 3] > 20).astype(np.uint8)); a[..., 3][l != 1+st[1:, 4].argmax()] = 0
    ic = cv2.morphologyEx((a[..., 3] > 20).astype(np.uint8), cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (45, 45))); ic[:430] = 0; a[..., 3] = np.where(ic > 0, ilk, a[..., 3])   # gövdedeki çatlaklar kalır
    cv2.imwrite(R+'sahmeran/sahmeran_bas_x.png', a)
def enkaz():
    """Tank enkazının son karesindeki boyalı duman silinir (oyun hareketli duman çizer)."""
    y = R+'serit/zehir_tanki/Death.webp'; a = cv2.imread(y, -1); f = a[:, -1152:]; x = np.arange(1152); t = 856+22*np.exp(-((x-592)/62.)**4)+3*gurultu(1152, 8, 7); f[np.arange(1152)[:, None] < t[None], 3] = 0; cv2.imwrite(y, a, [cv2.IMWRITE_WEBP_QUALITY, 92])
def cam():
    """Drake kulesinin sağlam camlarındaki delikler cam rengiyle doldurulur."""
    a = oku('p16/dr_duvar.png'); m = np.zeros(a.shape[:2], np.uint8)
    for x0, y0, x1, y1 in ((640, 375, 905, 525), (640, 770, 905, 915)):
        b = a[y0:y1, x0:x1]; p = b[..., :3].astype(int); m[y0:y1, x0:x1] = ((b[..., 3] < 250) | (p.max(2) < 70) | ((p[..., 0] > p[..., 1]+45) & (p[..., 2] > p[..., 1]+25)))*255
    m = cv2.dilate(m, np.ones((13, 13), np.uint8)); k = cv2.inpaint(a[..., :3], m, 9, cv2.INPAINT_TELEA); a[m > 0, :3] = k[m > 0]; a[m > 0, 3] = 255; cv2.imwrite(R+'p16/dr_duvar.png', a)
if __name__ == '__main__':
    for i in range(4): erit(f'oto/jet_alev_{i}.png', sol=34, sag=34, alt=16)
    for i in range(8):
        for s in ('', '_s'):
            y = f'oto/fx_duman_{i}{s}.png'
            if os.path.exists(R+y): cv2.imwrite(R+y, bulut(y, i, 9, (16, 15, 20), (140, 132, 146), .88, 38))
    for i in range(6):
        for ad, t, koyu, acik, guc, b in (('fx_toz', 5, (104, 84, 68), (250, 238, 216), .75, 28), ('puf', 3, (62, 58, 82), (226, 224, 240), .85, 44)): y = f'oto/{ad}_{i}.png'; cv2.imwrite(R+y, bulut(y, i, t, koyu, acik, guc, b))
    for i in range(3): erit(f'oto/alev_{i}.png', sol=8, sag=8, alt=16)
    for i in (1, 2): hale(f'oto/dusen_{i}.png')
    for i in range(2): erit(f'oto/sok_{i}.png', sol=12, sag=12, ust=18, alt=26)
    tepe('oto/lzr_enkaz.png', 3); tepe('oto/taret_enkaz.png', 5, 16)
    mermi('mermi_dusman', [(255, 255, 238), (255, 214, 170), (255, 96, 64), (210, 34, 26), (90, 14, 14)]); mermi('mermi_dusman_gumus', [(255, 255, 255), (226, 238, 255), (150, 184, 236), (84, 104, 168), (30, 34, 66)])
    kale(); tac(); enkaz(); cam()
