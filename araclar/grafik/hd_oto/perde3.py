"""12.51: 3. perdenin görselleri. Ufuklar kullanıcının çizimidir (12.57); harita, paneller ve portre var olan HD çizimlerden bileştirilir.
python3 perde3.py ufuk KLASÖR | [harita|panel|portre] [AD ...]  -> assets/hd/ufuk/22..27.jpg, assets/hd/harita3.jpg, assets/hd/hikaye/<ad>.jpg, assets/hd/portre_nobetci.png"""
import os, sys, math
import cv2, numpy as np
R = os.path.dirname(os.path.abspath(__file__))+'/../../../assets/hd/'
W, H, N = 7680, 2304, 8                       # büyük resim N dilimde işlenir (bellek)
oku = lambda y: cv2.imread(R+y)[..., ::-1]
def yaz(y, a, k=90): cv2.imwrite(R+y, a[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, k])
def yumusak(a, b, x): t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)
def boya(a, aci=0, doy=1., kaz=(1, 1, 1), gama=1., renk=None, pay=0., taban=0.):
    """a: float 0..1. aci: renk dönmesi, doy: doygunluk, kaz: kanal kazancı, renk+pay: tek renge boyama."""
    if aci:
        h = cv2.cvtColor(a, cv2.COLOR_RGB2HSV); h[..., 0] = (h[..., 0]+aci) % 360; a = cv2.cvtColor(h, cv2.COLOR_HSV2RGB)
    l = (a @ np.array([.299, .587, .114], np.float32))[..., None]; a = l+(a-l)*doy
    if renk: a = a*(1-pay)+l*np.array(renk, np.float32)*pay
    return np.clip(np.clip(a, 0, 1)**gama*np.array(kaz, np.float32)+taban, 0, 1)
class Kat:
    """Bir kaynak resmin tuvale oturmuş hâli: kutu (x, y, en, boy) tuval payı; ayna, ters; maske: 0..1 küçük alan (tuval ölçüsünde)."""
    def __init__(s, resim, kutu=(0, 0, 1, 1), ayna=False, ters=False, maske=None, kes=None, **b):
        a = oku(resim) if isinstance(resim, str) else resim
        if kes: h, w = a.shape[:2]; a = a[int(kes[1]*h):int(kes[3]*h), int(kes[0]*w):int(kes[2]*w)]
        if ayna: a = a[:, ::-1]
        if ters: a = a[::-1]
        s.a, s.kutu, s.maske, s.b = np.ascontiguousarray(a), kutu, maske, b
    def dilim(s, W, H, x0, x1):
        x, y, w, h = s.kutu; a = s.a; fx, fy = a.shape[1]/(w*W), a.shape[0]/(h*H)
        M = np.float32([[fx, 0, (x0+.5-x*W)*fx-.5], [0, fy, (.5-y*H)*fy-.5]])
        kay = a if max(fx, fy) < 1.6 else a
        o = cv2.warpAffine(kay, M, (x1-x0, H), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP, borderMode=cv2.BORDER_REPLICATE)
        return boya(o.astype(np.float32)/255, **s.b)
def alan(a, W, H, x0, x1):
    """Küçük alanı (h, w[, 3]) tuval dilimine büyütür."""
    h, w = a.shape[:2]; M = np.float32([[w/W, 0, (x0+.5)*w/W-.5], [0, h/H, .5*h/H-.5]])
    return cv2.warpAffine(a.astype(np.float32), M, (x1-x0, H), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP, borderMode=cv2.BORDER_REPLICATE)
def bilestir(katlar, W=W, H=H, isik=None, golge=None):
    o = np.empty((H, W, 3), np.uint8)
    for i in range(N):
        x0, x1 = W*i//N, W*(i+1)//N; c = katlar[0].dilim(W, H, x0, x1)
        for k in katlar[1:]:
            m = alan(k.maske, W, H, x0, x1)
            if m.max() <= 0: continue
            m = np.clip(m, 0, 1)[..., None]; c = c*(1-m)+k.dilim(W, H, x0, x1)*m
        if golge is not None: c *= alan(golge, W, H, x0, x1)[..., None]
        if isik is not None: c = 1-(1-c)*(1-np.clip(alan(isik, W, H, x0, x1), 0, 1))
        o[:, x0:x1] = np.clip(c*255+.5, 0, 255).astype(np.uint8)
    return o
def izgara(w=1920, h=576): y, x = np.mgrid[0:h, 0:w].astype(np.float32); return (x+.5)/w, (y+.5)/h
def gurultu(t, w, h, ol):
    r = np.random.default_rng(t); a = np.zeros((h, w), np.float32); g = 1.
    for k in range(5): a += g*cv2.resize(r.random((max(2, int(h/ol*2**k))+2, max(2, int(w/ol*2**k))+2), np.float32), (w, h), interpolation=cv2.INTER_CUBIC); g *= .5
    return (a-a.min())/(a.max()-a.min())
def yarik(cx, cy, boy, en, egim, t, w=1920, h=576):
    """Gökteki yırtık: (iç maske, ışık alanı 0..1). Ölçüler tuval boyu payı."""
    r = np.random.default_rng(t); n = 26; ys = np.linspace(-.5, .5, n); sol, sag = [], []
    for i, y in enumerate(ys):
        k = max(0., 1-(2*abs(y))**1.7); m = cx*w+(y*egim+r.normal(0, .012))*h; sol.append((m-(k*en*(.6+.8*r.random()))*h/2, (cy+y*boy)*h)); sag.append((m+(k*en*(.6+.8*r.random()))*h/2, (cy+y*boy)*h))
    m = np.zeros((h*2, w*2), np.uint8); cv2.fillPoly(m, [(np.array(sol+sag[::-1])*2).astype(np.int32)], 255, cv2.LINE_AA)
    for i in range(3, n-3, 3):      # yan çatlaklar
        for uc, yon in ((sol[i], -1), (sag[i], 1)):
            p = np.array(uc)*2; q = [p]
            for _ in range(5): p = p+[yon*r.uniform(8, 34)*h/576, r.uniform(-20, 20)*h/576]; q.append(p)
            for a, b, kal in zip(q[:-1], q[1:], (6, 5, 4, 2, 1)): cv2.line(m, tuple(int(v) for v in a), tuple(int(v) for v in b), 255, max(1, int(kal*h/576)), cv2.LINE_AA)
    m = cv2.resize(m, (w, h), interpolation=cv2.INTER_AREA).astype(np.float32)/255
    ken = np.abs(cv2.GaussianBlur(m, (0, 0), 1.2*h/576)-m)*2.6; ic = cv2.GaussianBlur(m, (0, 0), 2.*h/576)-cv2.erode(m, np.ones((5, 5), np.uint8))*.92
    hale = np.clip(ken+np.clip(ic, 0, 1)*.8, 0, 1)+(cv2.GaussianBlur(m, (0, 0), 14*h/576)*.5+cv2.GaussianBlur(m, (0, 0), 46*h/576)*.55)*(1-.85*m)
    return m, hale
def renkli(a, c): return a[..., None]*np.array(c, np.float32)
def simsek(x, y0, y1, t, w=1920, h=576, kal=2.2):
    r = np.random.default_rng(t); m = np.zeros((h, w), np.float32)
    def dal(p, son, k):
        while p[1] < son:
            q = p+[r.normal(0, 10)*h/576, r.uniform(8, 22)*h/576]; cv2.line(m, tuple(p.astype(int)), tuple(q.astype(int)), 1., max(1, int(k)), cv2.LINE_AA)
            if k > 1 and r.random() < .22: dal(q.copy(), min(son, q[1]+r.uniform(40, 120)*h/576), k*.5)
            p = q
    dal(np.array([x*w, y0*h]), y1*h, kal); return m*.9+cv2.GaussianBlur(m, (0, 0), 5*h/576)*2.2+cv2.GaussianBlur(m, (0, 0), 30*h/576)*3.
def ufuk(no, klasor):
    """Kullanıcının çizimi (nano1251/ufuk_NN.jpg), sr.py ile 4 kat büyütülmüş hâlinden (KLASÖR/ufuk_NN.png)."""
    return cv2.imread(os.path.join(klasor, f'ufuk_{no}.png'))[..., ::-1]
def harita():
    """Öteki Dünya'nın haritası: 2. haritanın aynası, alacakaranlık renkte; yerlerin üstünde o bölümün manzarası duran madalyonlar."""
    w, h = 3200, 1800; x, y = izgara(1600, 900)
    m, i = yarik(.215, .40, .62, .10, -.55, 77, 1600, 900)
    o = bilestir([Kat('harita2.jpg', ayna=True, doy=.5, renk=(.92, .86, 1.2), pay=.42, kaz=(.62, .58, .78), gama=1.12), Kat('harita1.jpg', (-.02, -.1, .62, 1.1), ters=True, doy=.9, kaz=(1.05, .8, .6), maske=m)], w, h,
        isik=renkli(i*.9, (1., .55, .85)), golge=1-.45*np.clip(((x-.5)/.62)**2+((y-.5)/.66)**2, 0, 1)).astype(np.float32)
    k = w/426
    for no, (px, py) in {22: (366, 46), 23: (239, 107), 24: (169, 140), 25: (296, 158), 26: (66, 176), 27: (118, 58)}.items():
        a = oku(f'ufuk/{no}.jpg'); s = {22: .47, 23: .33, 24: .25, 25: .14, 26: .3, 27: .3}[no]; q = a.shape[0]; c0 = int(np.clip(s*a.shape[1]-q/2, 0, a.shape[1]-q)); r = int(17*k); a = cv2.resize(a[:, c0:c0+q], (2*r, 2*r), interpolation=cv2.INTER_AREA).astype(np.float32)
        cx, cy = int(px*k), int((py-26)*k); Yy, Xx = np.mgrid[0:h, 0:w][:, max(0, cy-2*r):cy+3*r, max(0, cx-2*r):cx+2*r].astype(np.float32); d = np.hypot(Xx-cx, Yy-cy); S = np.s_[max(0, cy-2*r):cy+3*r, max(0, cx-2*r):cx+2*r]
        b = o[S]; b *= (1-.55*np.exp(-np.clip(d-r, 0, None)/18))[..., None]
        ic = np.zeros_like(b); y0, x0 = cy-r-S[0].start, cx-r-S[1].start; Y0, X0 = max(0, y0), max(0, x0); ic[Y0:y0+2*r, X0:x0+2*r] = a[Y0-y0:, X0-x0:][:b.shape[0]-Y0, :b.shape[1]-X0]
        al = (1-yumusak(r-3, r, d))[..., None]; b[:] = b*(1-al)+ic*1.12*al
        # çerçeve ve iğne
        hal = np.clip(1-np.abs(d-r-5)/7, 0, 1); isikli = .55+.45*np.clip(-(Yy-cy)/r, -1, 1); uc = np.clip(1-np.abs(Xx-cx)/np.clip((py*k-6-Yy)*.42, 1e-3, 26), 0, 1)*((Yy > cy+r) & (Yy < py*k-6)); al = np.clip(np.maximum(hal*2, uc*3), 0, 1)[..., None]
        b[:] = b*(1-al)+np.array([226, 186, 116])*(.45+.55*isikli)[..., None]*al
    yaz('harita3.jpg', np.clip(o, 0, 255).astype(np.uint8), 93)
PW, PH = 3840, 1362
def kirp(no, x, y=0., k=1., isi=1.):
    a = oku(f'ufuk/{no}.jpg'); H, W = a.shape[:2]; w = int(min(H*PW/PH, W)*k); h = int(w*PH/PW); X0, Y0 = int(np.clip(x*W-w/2, 0, W-w)), int(y*(H-h)); return np.clip(cv2.resize(a[Y0:Y0+h, X0:X0+w], (PW, PH), interpolation=cv2.INTER_AREA).astype(np.float32)*isi, 0, 255).astype(np.uint8)
def figur(o, dosya, kes, x, y, boy, kaz, isik, ayna=False):
    """Atlas figürünü arkadan aydınlanmış olarak panele koyar (x, y: ayak, pay)."""
    a = cv2.cvtColor(cv2.imread(R+dosya, -1), cv2.COLOR_BGRA2RGBA)
    if kes: a = a[kes[1]:kes[3], kes[0]:kes[2]]
    ys, xs = np.nonzero(a[..., 3] > 60); a = a[ys.min():ys.max()+1, xs.min():xs.max()+1]
    if ayna: a = a[:, ::-1]
    h = int(boy*PH); a = cv2.resize(a, (int(a.shape[1]*h/a.shape[0]), h), interpolation=cv2.INTER_CUBIC); al = a[..., 3].astype(np.float32)/255; c = boya(a[..., :3].astype(np.float32)/255, **kaz)
    ken = np.clip(al-cv2.GaussianBlur(np.roll(al, (10, 14), (0, 1)), (0, 0), 6), 0, 1)[..., None]; c = np.clip(c+ken*np.array(isik, np.float32), 0, 1)
    X0, Y0 = int(x*PW-a.shape[1]/2), int(y*PH)-h; g = np.zeros((PH, PW), np.float32); cv2.ellipse(g, (int(x*PW), int(y*PH)-6), (int(h*.3), int(h*.035)), 0, 0, 360, 1, -1); f = o.astype(np.float32)/255*(1-.6*cv2.GaussianBlur(g, (0, 0), 14))[..., None]
    A = al[..., None]; f[Y0:Y0+h, X0:X0+a.shape[1]] = f[Y0:Y0+h, X0:X0+a.shape[1]]*(1-A)+c*A; return (np.clip(f, 0, 1)*255).astype(np.uint8)
def p_yarik():
    m, i = yarik(.60, .36, .74, .30, .30, 41, 1920, 681)
    return bilestir([Kat('hikaye/giris_gece.jpg', doy=.9, aci=12, kaz=(.92, .88, 1.02)), Kat('hikaye/giris_ordu.jpg', (.42, -.05, .42, .9), ters=True, kes=(.0, .0, .62, 1), kaz=(1.15, 1, .95), maske=m)], PW, PH, isik=renkli(i, (1., .5, .85)))
def p_ters_sehir(): return bilestir([Kat('hikaye/sehir_harita.jpg', ayna=True, doy=.8, renk=(1.3, .72, .62), pay=.35, kaz=(1.05, .85, .82)), Kat('hikaye/zihin_yuz.jpg', (.28, -.1, .44, .84), kes=(.385, 0, .77, .86), kaz=(.9, .62, .5), maske=np.exp(-(((PX_-.5)/.17)**4+((PY_-.3)/.32)**4))*.5)], PW, PH)
def p_tren_firtina():
    s = simsek(.80, 0, .52, 5, 1920, 681)+simsek(.33, 0, .3, 8, 1920, 681)*.7
    return bilestir([Kat('hikaye/tren_kacis.jpg', ayna=True, doy=.42, renk=(.7, .9, 1.35), pay=.5, kaz=(.68, .78, 1.), gama=1.25)], PW, PH, isik=renkli(np.clip(s, 0, 1.1)*.9, (.76, .88, 1.)), golge=1-.3*yumusak(.1, .0, PY_))
def p_nobetci():
    m, i = yarik(.66, .42, .80, .20, .12, 52, 1920, 681)
    o = bilestir([Kat('hikaye/yedek.jpg', aci=175, doy=.7, kaz=(.95, 1.05, 1.1)), Kat('ufuk/25.jpg', (.45, -.1, .5, 1.1), kes=(.4, 0, .8, 1), kaz=(1.2, 1.1, 1.1), maske=m)], PW, PH, isik=renkli(i*.95, (.55, .95, 1.)))
    return figur(o, 'menu/asker.webp', None, .30, .985, .83, dict(doy=.22, kaz=(.6, .58, .55), gama=1.25), (.35, .75, .8))
def p_uyuyanlar():      # oyuncunun pelerini kendi renginde kalır (zirh20.gdshader onu boyar)
    m = cv2.resize(p_uyuyanlar_m(), (1920, 681)).max(2).astype(np.float32)/255; m = np.clip(cv2.GaussianBlur(cv2.dilate(m, np.ones((7, 7), np.uint8)), (0, 0), 2)*1.4, 0, 1)
    return bilestir([Kat('hikaye/magara_yumurta.jpg', ayna=True, aci=-95, doy=.85, kaz=(.85, 1.02, 1.05)), Kat('hikaye/magara_yumurta.jpg', ayna=True, maske=m)], PW, PH)
def p_uyuyanlar_m(): return cv2.imread(R+'hikaye/magara_yumurta_m.png', -1)[:, ::-1]
def p_sifir(): return bilestir([Kat('hikaye/cekirdek_harita.jpg', ayna=True, doy=.9)], PW, PH)
def p_yarik_kapanis(): return bilestir([Kat('hikaye/cekirdek_patlama.jpg', ayna=True, aci=38, doy=.8, kaz=(1.05, .95, .8))], PW, PH)
PX_, PY_ = izgara(1920, 681)
PANEL = {'yarik': p_yarik, 'ters_sehir': p_ters_sehir, 'tren_firtina': p_tren_firtina, 'nobetci': p_nobetci, 'asili_adalar': lambda: kirp(25, .5, .25, 1.), 'kuyu': lambda: kirp(26, .5, .35, 1., 1.75), 'uyuyanlar': p_uyuyanlar,
    'cekirdek_salonu': lambda: kirp(27, .5, .7, 1.), 'yarik_kapanis': p_yarik_kapanis}
def portre():
    """Nöbetçi: oyuncunun miğferi, otuz yıl eskimiş: boya solmuş, vizör kehribar, çizik."""
    a = oku('portre13.png'); b, h = a.shape[1]//3, a.shape[0]//2; a = a[h:, 2*b:].astype(np.float32)/255; hs = cv2.cvtColor(a, cv2.COLOR_RGB2HSV); kirmizi = ((hs[..., 0] < 25) | (hs[..., 0] > 335))*yumusak(.35, .6, hs[..., 1]); k = cv2.GaussianBlur(kirmizi.astype(np.float32), (0, 0), 1.2)[..., None]
    y, x = np.mgrid[0:h, 0:b].astype(np.float32); vizor = np.exp(-(((x-b*.515)/(b*.27))**4+((y-h*.43)/(h*.13))**4))[..., None]
    kumas = boya(a, doy=.18, renk=(1.15, 1.0, .78), pay=.6, kaz=(.86, .82, .74)); kehribar = boya(a, renk=(1.9, 1.25, .5), pay=.95, kaz=(1.15, 1, .9)); o = boya(a, doy=.55, kaz=(.86, .84, .8)); kv = k*vizor; o = o*(1-k)+kumas*k; o = o*(1-kv)+kehribar*kv
    r = np.random.default_rng(9); m = np.zeros((h, b), np.float32)
    for _ in range(26): p = r.uniform([b*.25, h*.08], [b*.8, h*.66]); q = p+r.uniform(-1, 1, 2)*[46, 30]; cv2.line(m, tuple(p.astype(int)), tuple(q.astype(int)), float(r.uniform(.3, .9)), 1, cv2.LINE_AA)
    m = cv2.GaussianBlur(m, (0, 0), .7)[..., None]*(a.max(2, keepdims=True) > .3); o = o*(1-m*.55)+m*.2; toz = gurultu(4, b, h, 90)[..., None]; o = o*(.82+.25*toz)
    cv2.imwrite(R+'portre_nobetci.png', (np.clip(o, 0, 1)[..., ::-1]*255).astype(np.uint8))
def ithal(y, tur):
    if not os.path.exists(R+y+'.import'): open(R+y+'.import', 'w').write('[remap]\n\nimporter="image"\ntype="Image"\n\n[deps]\n\nsource_file="res://assets/hd/%s"\n\n[params]\n\n' % y)
if __name__ == '__main__':
    ne, ad = (sys.argv+['hepsi'])[1], sys.argv[2:]
    if ne == 'ufuk':
        for no in range(22, 28): yaz(f'ufuk/{no}.jpg', ufuk(no, ad[0]), 88); print('ufuk', no, flush=True)
    if ne in ('panel', 'hepsi'):
        for p in (ad or PANEL): yaz(f'hikaye/{p}.jpg', PANEL[p](), 88); ithal(f'hikaye/{p}.jpg', 0); print('panel', p, flush=True)
        if not ad or 'uyuyanlar' in ad: cv2.imwrite(R+'hikaye/uyuyanlar_m.png', p_uyuyanlar_m()); ithal('hikaye/uyuyanlar_m.png', 0)
    if ne in ('harita', 'hepsi'): harita(); print('harita')
    if ne in ('portre', 'hepsi'): portre(); print('portre')
