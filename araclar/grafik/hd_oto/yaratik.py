"""Nano Banana yaratık çizimlerini (nano1215/) oyundaki her kareye göre pozlar.
Girdi : /tmp/dump (testler/_dok_dok.gd çıktısı: özgün kareler + capa.json)
Çıktı : assets/hd/oto/<anahtar>.png (8x) ve dönen sözlük {anahtar: [ax, ay, w, h]}
Kare, özgün karenin çapasını korur; boy ve eğilme özgün karenin görünen kutusunu izler."""
import json, math, os
import numpy as np, cv2
from PIL import Image
K = 8; PAD = 40      # geniş tuval; yaz() sonra görünen kutuya kırpar
KOK = os.path.dirname(os.path.abspath(__file__)); DOK = '/tmp/dump'
C = json.load(open(f'{DOK}/capa.json'))

def ciz(ad, ters=False):
    a = np.asarray(Image.open(f'{KOK}/nano1215/{ad}_hd.png').convert('RGBA')).astype(np.float32)
    a[..., :3] *= a[..., 3:4] / 255        # önçarpımlı alfa
    return a[:, ::-1].copy() if ters else a

def kutu(k):
    ax, ay, w, h = C[k]; b = Image.open(f'{DOK}/{k}.png').convert('RGBA').getbbox()
    return b[0]-ax, b[1]-ay, b[2]-ax, b[3]-ay

def parlat(a, kat, mask):
    b = a.copy(); b[..., :3] = np.clip(b[..., :3]*(1+(kat-1)*mask[..., None]), 0, b[..., 3:4]); return b

def yesil(a):
    al = np.maximum(a[..., 3], 1); r, g, b = [a[..., i]/al for i in range(3)]
    return cv2.GaussianBlur((np.clip((g-np.maximum(r, b)-.12)*5, 0, 1)).astype(np.float32), (0, 0), 6)

def renk(a, c, m):
    b = a.copy(); b[..., :3] = b[..., :3]*(1-m)+np.array(c, np.float32)*a[..., 3:4]/255*m; return b

def bacak(a, faz, gen, bas, dalga=1.5, kalk=0.0):
    """Alt kısmı (y > bas) yatay dalgayla salla: bacak / kol hareketi."""
    H, W = a.shape[:2]; y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    t = np.clip((y/H-bas)/(1-bas), 0, 1); f = faz+2*math.pi*dalga*x/W
    mx = x-gen*W*t*np.sin(f); my = y+kalk*H*t*np.maximum(0, np.cos(f))
    return cv2.remap(a, mx.astype(np.float32), my.astype(np.float32), cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))

def dagit(a, t, tohum=3):
    """t: 0..1 parçalanma."""
    H, W = a.shape[:2]; r = np.random.default_rng(tohum); n = 26
    px, py = r.uniform(.1, .9, n)*W, r.uniform(.1, .9, n)*H
    y, x = np.mgrid[0:H, 0:W]; d = np.stack([(x-px[i])**2+(y-py[i])**2 for i in range(n)]); lab = d.argmin(0)
    P = int(max(H, W)*.35); o = np.zeros((H+2*P, W+2*P, 4), np.float32)
    for i in range(n):
        s = (a*(lab == i)[..., None]).astype(np.float32); vx, vy = px[i]-W/2, py[i]-H/2
        M = cv2.getRotationMatrix2D((float(px[i]), float(py[i])), float(r.uniform(-90, 90)*t), float(1-.55*t))
        M[:, 2] += [P+vx*.75*t, P+vy*.75*t]; s = cv2.warpAffine(s, M, (W+2*P, H+2*P), flags=cv2.INTER_AREA)
        o = s+o*(1-s[..., 3:4]/255)
    return o, P

def koy(k, a, cx, y, gen, boy, aci=0.0, dip=True, P=0, kirp=None):
    """a'yı gen x boy oyun pikseline ölçekler, (cx, y) noktasına (dip: alt orta, değilse merkez) koyar."""
    ax, ay, w, h = C[k]; W, H = int(w+2*PAD), int(h+2*PAD); oh, ow = a.shape[0]-2*P, a.shape[1]-2*P
    sx, sy = gen*K/ow, boy*K/oh
    kucuk = cv2.resize(a, (max(1, round(a.shape[1]*sx)), max(1, round(a.shape[0]*sy))), interpolation=cv2.INTER_AREA)
    hh, ww = kucuk.shape[:2]; merkez = (ww/2, hh/2); M = cv2.getRotationMatrix2D(merkez, -aci, 1)
    X, Y = (cx+ax+PAD)*K, (y+ay+PAD)*K
    if dip:   # dönmüş görüntünün altı zemine otursun
        t = math.radians(aci); al = kucuk[..., 3] > 60; ys, xs = np.nonzero(al)
        yy = (xs-ww/2)*math.sin(t)+(ys-hh/2)*math.cos(t); alt = np.percentile(yy, 99.8) if len(yy) else hh/2
        Y -= alt
    M[:, 2] += [X-merkez[0], Y-merkez[1]]
    o = cv2.warpAffine(kucuk, M, (W*K, H*K), flags=cv2.INTER_LINEAR)
    if kirp is not None: o[int((kirp+ay+PAD)*K):] = 0
    al = np.maximum(o[..., 3:4], 1e-3); rgb = np.where(o[..., 3:4] > 1, o[..., :3]*255/al, 0)
    return np.dstack([np.clip(rgb, 0, 255), np.clip(o[..., 3], 0, 255)]).astype(np.uint8), [ax+PAD, ay+PAD, W, H]

def uret(cikis):
    T = {}
    def yaz(k, r):
        a, (ax, ay, _, _) = r; ys, xs = np.nonzero(a[..., 3] > 2); x0, y0 = max(xs.min()//K-1, 0), max(ys.min()//K-1, 0); x1, y1 = xs.max()//K+2, ys.max()//K+2
        a = a[y0*K:y1*K, x0*K:x1*K]; Image.fromarray(a, 'RGBA').save(f'{cikis}/{k}.png'); T[k] = [ax-int(x0), ay-int(y0), a.shape[1]//K, a.shape[0]//K]
    def var(k): return k in C
    def dizi(on): return [f'{on}_{i}' for i in range(12) if var(f'{on}_{i}')]
    def oran(k, ref, alt=.35, ust=1.3):
        a, b = kutu(k), kutu(ref); f = lambda p, q: min(ust, max(alt, p/q))
        return f(a[2]-a[0], b[2]-b[0]), f(a[3]-a[1], b[3]-b[1]), a

    # AHTAPOT: kollar dalgalanır, kafa nefes alır
    D = ciz('ahtapot_bekle_0'); G, B = 22, 32
    for on, gen in (('ahtapot_bekle', .05), ('ahtapot_saldiri', .10)):
        for i, k in enumerate(dizi(on)):
            rx, ry, b = oran(k, 'ahtapot_bekle_0'); yaz(k, koy(k, bacak(D, i*math.pi/3, gen, .5), (b[0]+b[2])/2, b[3], G*rx, B*ry))
    b = kutu('ahtapot_olum_0')
    for i, k in enumerate(dizi('ahtapot_olum')):
        t = [0, 0, 0, .06, .18, .4, .7, 1][i]; E = bacak(renk(D, (60, 20, 70), min(.45, i*.07)), i, .06, .5); o, P = dagit(E, t) if t else (E, 0); o = o*[1, 1, 1, 1, 1, .9, .65, .3][i]
        for s in ('', '_s'):
            if var(k+s): yaz(k+s, koy(k+s, o, (b[0]+b[2])/2, b[3]-B/2, G*[1, 1.06, 1.1, 1.1, 1.1, 1.1, 1.1, 1.1][i], B*[1, .93, .88, .88, .9, .9, .9, .9][i], dip=False, P=P))

    # BALIK (çizim sola bakıyor, oyun sağa)
    D = ciz('balik_ziplama_3', True); A = [22, 6, -6, 0, 10, 20, 32, 42, 48]
    for i, k in enumerate(dizi('balik_ziplama')):
        b = kutu(k); H, W = D.shape[:2]; yaz(k, koy(k, bacak(D, i*1.3, .05, .55, .3), (b[0]+b[2])/2, (b[1]+b[3])/2, 27, 27*H/W, A[i], dip=False))

    # KURBAĞA
    D = ciz('kurbaga_hareket_0'); G, B = 35, 35
    yur = {0: (0, 0), 1: (.09, 1.6), 2: (.12, .6), 3: (.12, 3.6), 4: (.03, 0), 5: (.09, 4.7)}
    for i, k in enumerate(dizi('kurbaga_hareket')):
        rx, ry, b = oran(k, 'kurbaga_hareket_0', .85, 1.1); g, f = yur[i]; ez = .9 if i == 4 else 1
        yaz(k, koy(k, bacak(D, f, g, .6, .5, .05 if g else 0), (b[0]+b[2])/2, b[3], G/ez**.5, B*ez, {2: -8, 3: 8}.get(i, 0)))
    for i, k in enumerate(dizi('kurbaga_ates')):
        b = kutu(k); yaz(k, koy(k, D, (b[0]+b[2])/2+[0, -.5, -2, -2.5, -1.5, 0][i], b[3], G, B*[1, .96, 1.02, 1.02, 1, 1][i], [0, 3, -6, -8, -4, 0][i]))
    for i, k in enumerate(dizi('kurbaga_olum')):
        b = kutu('kurbaga_olum_0'); E = renk(D, (40, 40, 50), min(.35, i*.05)); a = [0, -10, -28, -52, -78, -100, -108, -106][i]
        for s in ('', '_s'):
            if var(k+s): yaz(k+s, koy(k+s, E, (b[0]+b[2])/2, b[3], G, B, a))

    # MAYIN: yeşil göz nabzı
    D = ciz('mayin_nabiz_1'); m = yesil(D)
    for i, k in enumerate(dizi('mayin_nabiz')):
        b = kutu(k); yaz(k, koy(k, parlat(D, [.6, .85, 1.45, 1.1][i], m), (b[0]+b[2])/2, (b[1]+b[3])/2, 46, 46, dip=False))

    # SALYANGOZ
    D = ciz('salyangoz_yuru_0'); G, B = 38, 29
    for i, k in enumerate(dizi('salyangoz_yuru')):
        b = kutu(k); s = 1+.035*math.sin(i*math.pi/2); yaz(k, koy(k, D, (b[0]+b[2])/2, b[3], G*s, B/s))
    for i, k in enumerate(dizi('salyangoz_saldiri')):
        b = kutu(k); s = [1, .96, .92, .94, 1.08, 1.06, 1.02, 1][i]; yaz(k, koy(k, D, (b[0]+b[2])/2+(s-1)*18, b[3], G*s, B/s, [0, -3, -6, -5, 5, 3, 1, 0][i]))
    for i, k in enumerate(dizi('salyangoz_olum')):
        rx, ry, b = oran(k, 'salyangoz_olum_0', .5, 1.3); E = renk(D, (45, 60, 30), min(.4, i*.06))
        for s in ('', '_s'):
            if var(k+s): yaz(k+s, koy(k+s, E, (b[0]+b[2])/2, b[3], G*rx, B*ry))

    # SIÇRAYAN
    D = ciz('sicrayan_bekle_0'); G, B = 36, 27
    for on in ('sicrayan_bekle', 'sicrayan_isir', 'sicrayan_ziplama'):
        for i, k in enumerate(dizi(on)):
            rx, ry, b = oran(k, 'sicrayan_bekle_0', .86, 1.12); a = [0, 5, 10, 16, 6, 0][i] if 'isir' in on else ([0, 0, -12, 0, 0, 0, 0, 0][i] if 'ziplama' in on else 0)
            yaz(k, koy(k, bacak(D, i*math.pi/3, .03, .45, 1), (b[0]+b[2])/2, b[3], G*min(rx, 1.15), B*ry, a))
    b = kutu('sicrayan_olum_0')
    for i, k in enumerate(dizi('sicrayan_olum')):
        E = renk(D, (70, 150, 30), [0, 0, .05, .12, .2, .28, .34, .4, .45][i]); t = [0, 0, 0, 0, .05, .15, .35, .65, 1][i]; o, P = dagit(E, t, 7) if t else (E, 0); o = o*[1, 1, 1, 1, 1, 1, .92, .7, .35][i]
        for s in ('', '_s'):
            if var(k+s): yaz(k+s, koy(k+s, o, (b[0]+b[2])/2, b[3]-B/2+[0, 0, 1, 2, 2, 2, 2, 2, 2][i], G*[1, 1.05, 1.1, 1.14, 1.1, 1.1, 1.1, 1.1, 1.1][i], B*[1, .94, .86, .8, .85, .85, .85, .85, .85][i], [0, -5, 8, 4, 0, 0, 0, 0, 0][i], dip=False, P=P))

    # SOLUCAN: gövde toprağın altından çıkar, toprak öbeği hep önde
    D = ciz('solucan_hareket_4'); H, W = D.shape[:2]; yz = int(H*.86)
    top = D.copy(); y = np.arange(H)[:, None, None]; top = top*np.clip((y-(yz-30))/40, 0, 1); G, B = 37, 34
    b4 = kutu('solucan_hareket_4'); h4 = b4[3]-b4[1]
    for i, k in enumerate(dizi('solucan_hareket')):
        b = kutu(k); gor = min(1.12, (b[3]-b[1])/h4); kay = int((1-min(1, gor))*yz)
        dip = int(H*.97); g = np.zeros_like(D); g[kay:dip] = D[:dip-kay]; o = top+g*(1-top[..., 3:4]/255)
        if i in (5, 6): o = np.where(y < yz-10, bacak(o[::-1], 0, 0, .5)[::-1], o)
        yaz(k, koy(k, o, (b4[0]+b4[2])/2, b[3], G*(1.04 if i == 5 else 1), B*max(1, gor)))

    # SPOR
    D = ciz('spor_ucus_0'); m = yesil(D)
    for i, k in enumerate(dizi('spor_ucus')):
        b = kutu(k); s = 21.5+[0, .6, 1, .5][i]; yaz(k, koy(k, parlat(D, [.85, 1.1, 1.35, 1.1][i], m), (b[0]+b[2])/2, (b[1]+b[3])/2, s, s, i*5-7, dip=False))
    for i, k in enumerate(dizi('spor_olum')):
        b = kutu('spor_olum_0'); t = [0, .12, .3, .55, .8, 1][i]; o, P = dagit(parlat(D, 1.5, m), t); o *= [1, 1, 1, .95, .8, .5][i]
        for s in ('', '_s'):
            if var(k+s): yaz(k+s, koy(k+s, o, (b[0]+b[2])/2, (b[1]+b[3])/2, 21.5, 21.5, dip=False, P=P))

    # YENGEÇ
    D = ciz('yengec_yuru_0'); G, B = 37, 27
    for i, k in enumerate(dizi('yengec_yuru')):
        b = kutu(k); yaz(k, koy(k, bacak(D, -i*math.pi/4, .05, .52, 2, .05), (b[0]+b[2])/2, b[3], G, B*(1+.02*math.sin(i*math.pi/2)), 1.5*math.sin(i*math.pi/4)))
    for i, k in enumerate(dizi('yengec_saldiri')):
        b = kutu(k); s = [1, 1, .96, .93, 1.12, 1.08, 1.03, 1][i]; yaz(k, koy(k, D, (b[0]+b[2])/2+(s-1)*14, b[3], G*s, B/s, [0, -3, -8, -13, 7, 5, 2, 0][i]))
    for i, k in enumerate(dizi('yengec_olum')):
        b = kutu('yengec_olum_0'); t = [0, 0, 0, 0, 0, .05, .15, .3, .65, 1][i]; o, P = dagit(D, t) if t else (D, 0)
        for s in ('', '_s'):
            p = [0, .05, .1, .15, .3, .55, .6, .45, .2, .1][i]*(.35 if s else 1); q = renk(o, (240, 120, 255), p)*[1, 1, 1, 1, 1, 1, 1, 1, .85, .5][i]
            if var(k+s): yaz(k+s, koy(k+s, q, (b[0]+b[2])/2, b[3]-B/2, G, B, [0, -4, 4, -3, 0, 0, 0, 0, 0, 0][i], dip=False, P=P))

    # YUMURTA: çatlama = üst kısmın kopması, dolma = yeniden büyüme
    D = ciz('yumurta_bekle_0'); H, W = D.shape[:2]; G, B = 38, 27; m = yesil(D)*.0+np.clip(1-np.abs(np.mgrid[0:H, 0:W][0]/H-.5), 0, 1).astype(np.float32)
    x = np.arange(W); r = np.random.default_rng(5); dis = cv2.GaussianBlur(np.repeat(r.uniform(-1, 1, W//28+2), 28)[:W].reshape(1, -1).astype(np.float32), (0, 0), 5)[0]
    def kes(a, c):
        o = a.copy(); sin = c*H+dis*.09*H; yy = np.arange(H)[:, None]; o[yy < sin[None]] = 0
        ic = (yy >= sin[None]) & (yy < sin[None]+.10*H) & (a[..., 3] > 128); o[ic] = [70, 120, 25, 255]; ken = (yy >= sin[None]) & (yy < sin[None]+.022*H) & (a[..., 3] > 128); o[ken] = [24, 26, 40, 255]
        return o
    for i, k in enumerate(dizi('yumurta_bekle')):
        b = kutu(k); s = 1+.025*math.sin(i*math.pi/2); yaz(k, koy(k, D, (b[0]+b[2])/2, b[3], G/s, B*s))
    for on, ks in (('yumurta_catla', [0, 0, .12, .3, .45, .58]), ('yumurta_olum', [0, 0, .15, .4, .55, .68])):
        for i, k in enumerate(dizi(on)):
            b = kutu(k); o = kes(D, ks[i]) if ks[i] else D
            if on == 'yumurta_olum': o = renk(o, (50, 40, 50), i*.06)
            for s in ('', '_s'):
                if var(k+s): yaz(k+s, koy(k+s, o, (b[0]+b[2])/2+[0, 1, -1, 0, 0, 0][i], b[3], G, B, [0, 3, -3, 0, 0, 0][i]))
    for i, k in enumerate(dizi('yumurta_dolma')):
        b = kutu(k); c = [.58, .5, .4, .3, .19, .08, 0, 0][i]
        for s in ('', '_s'):
            o = kes(D, c) if c else D; o = parlat(o, 1.3, m) if i == 6 and not s else o
            if var(k+s): yaz(k+s, koy(k+s, o, (b[0]+b[2])/2, b[3], G/(1.04 if i == 6 else 1), B*(1.05 if i == 6 else 1)))
    return T
