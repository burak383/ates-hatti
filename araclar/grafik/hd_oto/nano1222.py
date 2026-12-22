"""7. bölümün uzaylısı ve üç taret: nano1222/ çizimlerinden (düz magenta zemin) HD kareler.
Çizim sr.py ile 4 kat büyür (torch gerekir; SR_ONBELLEK klasörü varsa sonuç orada saklanır). Noktalar çizimin
kendi pikselindedir, kareler oyun biriminde kurulur. Çıktı: assets/hd/oto/<anahtar>.png ve oto.json kayıtları."""
import json, math, os
import cv2, numpy as np
import sr
KOK = os.path.dirname(os.path.abspath(__file__)); CIKIS = KOK+'/../../../assets/hd/oto/'
K = 10; S = 2*K                                     # birim başına piksel: çıktı, çalışma tuvali
X0, Y0, EN, BOY = -50, -80, 110, 110                # tuval (birim); çapa (0, 0)
KOYU = (24, 20, 20, 255)                            # çizimin kontur rengi (BGRA)
tablo = json.load(open(CIKIS+'oto.json'))


def yukle(ad, kat=4, mor=False):
    """Magenta zemini siler; önçarpımlı BGRA float ve ölçek döner. mor: çizimin içinde gerçek mor var, yalnız kenar temizlenir."""
    yol = f"{os.environ.get('SR_ONBELLEK', '')}/{ad}.png"; a = cv2.imread(yol) if os.path.exists(yol) else None
    if a is None:
        a = cv2.imread(f'{KOK}/nano1222/{ad}.jpg')
        if kat > 1: a = sr.buyut(sr.model('RealESRGAN_x4plus_anime_6B'), a[..., ::-1])[..., ::-1]
    a = a.astype(np.float32); z = np.median(a[:40].reshape(-1, 3), 0); az = np.minimum(a[..., 0], a[..., 2])-a[..., 1]
    m = az/(min(z[0], z[2])-z[1]); kenar = cv2.dilate((m > .8).astype(np.uint8), np.ones((3*kat+1, 3*kat+1), np.uint8)) > 0
    al = np.where(kenar, 1-np.clip((m-.04)/.9, 0, 1), 1); al[al < .03] = 0; c = a-z*(1-al[..., None])
    iz = np.maximum(np.minimum(c[..., 0], c[..., 2])-c[..., 1], 0)*(kenar | (not mor)); c[..., 0] -= iz; c[..., 2] -= iz
    return np.dstack([np.clip(c, 0, 255*al[..., None]), al*255]), kat


def maske(boy, cokgen, kat):
    m = np.zeros(boy, np.uint8); cv2.fillPoly(m, [np.round(np.array(cokgen)*kat).astype(np.int32)], 1); return m.astype(np.float32)[..., None]


def koy(parca, olcek, eksen, yer=(0, 0), aci=0.):
    """parca: (resim, kat). eksen (çizim pikseli) noktası tuvalde yer'e (birim) gelir; aci yukarı doğru derece."""
    a, kat = parca; ox, oy = olcek if isinstance(olcek, tuple) else (olcek, olcek)
    h, w = a.shape[:2]; b = cv2.resize(a, (round(w*S/ox/kat), round(h*S/oy/kat)), interpolation=cv2.INTER_AREA)
    e = np.array([eksen[0]*S/ox, eksen[1]*S/oy]); r = math.radians(aci); R = np.array([[math.cos(r), math.sin(r)], [-math.sin(r), math.cos(r)]])
    t = np.array([(yer[0]-X0)*S, (yer[1]-Y0)*S])-R@e
    return cv2.warpAffine(b, np.hstack([R, t[:, None]]), (EN*S, BOY*S), flags=cv2.INTER_LINEAR)


def yaz(ad, *katlar, kay=0.):
    """Katları üst üste koyar, görünen kutuya kırpar; kay: çizimi yukarı alan ek çapa payı (birim)."""
    t = np.zeros((BOY*S, EN*S, 4), np.float32)
    for k in katlar: t = k+t*(1-k[..., 3:]/255)
    t = cv2.resize(t, (EN*K, BOY*K), interpolation=cv2.INTER_AREA); ys, xs = np.nonzero(t[..., 3] > 6)
    x0, y0, x1, y1 = xs.min()//K, ys.min()//K, xs.max()//K+1, ys.max()//K+1; t = t[y0*K:y1*K, x0*K:x1*K]
    bul = cv2.GaussianBlur(t, (0, 0), 3); al = t[..., 3:]                       # saydam piksellere kenar rengi: koyu saçak olmaz
    renk = np.where(al > 1, t[..., :3]/np.maximum(al, 1)*255, bul[..., :3]/np.maximum(bul[..., 3:], 1)*255)
    cv2.imwrite(f'{CIKIS}{ad}.png', np.dstack([renk, al]).clip(0, 255).astype(np.uint8))
    if not os.path.exists(f'{CIKIS}{ad}.png.import'): open(f'{CIKIS}{ad}.png.import', 'w').write('[remap]\n\nimporter="image"\ntype="Image"\n')
    tablo[ad] = [-X0-int(x0), round(-Y0-int(y0)+kay, 1), int(x1-x0), int(y1-y0)]


def parlat(a, m, guc):
    b = a.copy(); b[..., :3] = np.minimum(b[..., :3]*(1+guc*m), b[..., 3:]); return b


def turuncu(a):
    b, g, r = a[..., 0], a[..., 1], a[..., 2]; return cv2.GaussianBlur(((r > 190) & (g > 90) & (b < 120)).astype(np.float32), (0, 0), 3)[..., None]


def uzayli():
    a, k = yukle('uzayli_hareket'); o = 6.61; h, w = a.shape[:2]
    for i, ad in enumerate([f'uzayli_yuru_{n}' for n in range(6)]+['uzayli_hazir', 'uzayli_zipla']):
        x, y = i % 4*w//4, i//4*h//2
        yaz(ad, koy((a[y:y+h//2, x:x+w//4], k), o, (175, (315, 314)[i//4]), (0, 15)))
    a = yukle('uzayli', 1)
    for i, s in enumerate((1, 1.012, 1.02, 1.012)): yaz(f'uzayli_dur_{i}', koy(a, (o*2.786, o*2.786/s), (529, 850), (0, 15)))


def taret():
    a, k = yukle('taret'); yarim = a.shape[:2]
    # Kafa: alttaki mil kesilir; çizilen kaidenin yatağı kafanın önünde durur.
    kafa = a[:, :540*k]*(1-maske((yarim[0], 540*k), [(130, 405), (250, 405), (300, 385), (540, 385), (540, 756), (130, 756)], k))
    cv2.line(kafa, (152*k, 404*k), (243*k, 404*k), KOYU, 2*k); isik = turuncu(kafa)
    kaide = a*maske(yarim, [(480, 400), (590, 340), (870, 340), (870, 530), (480, 530)], k)
    arka = maske(yarim, [(676, 340), (740, 340), (740, 397), (700, 404), (694, 401), (683, 380), (676, 366)], k)
    kaide_o = 13.9; mil, yuva = (650, 379), (0, 4.75)
    geri, on = koy((kaide, k), kaide_o, mil, yuva), koy((kaide*(1-arka), k), kaide_o, mil, yuva)
    def poz(ad, aci, guc=0., tepme=0.):
        r = math.radians(aci); p = (.95-tepme*math.cos(r), .95+tepme*math.sin(r))
        yaz(ad, geri, koy((parlat(kafa, isik, guc), k), 17.5, (175, 338), p, aci), on)
    for i, g in enumerate((0, .15, .3)): poz(f'taret_bekle_{i}', 0, g)
    for i, aci in enumerate((0, 0, 16.9, 31.4, 37.9, 52.8, 73.8, 90)): poz(f'taret_nisan_{i}', aci, .15)
    for i, t in enumerate((2., 1.3, .7, .2)): poz(f'taret_ates_{i}', 0, .5-.1*i, t)
    yaz('taret_enkaz', koy((a[:, 870*k:], k), 10.9, (220, 524), (0, 15)))


def lazer():
    a, k = yukle('lazer'); boy = a.shape[:2]; o = 7.39; eksen = (252, 343)
    ayak = maske((boy[0], 480*k), [(150, 420), (166, 401), (290, 401), (290, 425)], k)
    kafa = a[:, :480*k]*(1-ayak); cv2.line(kafa, (166*k, 401*k), (272*k, 401*k), KOYU, 2*k)
    yy, xx = np.mgrid[0:boy[0], 0:480*k].astype(np.float32)/k; d = np.sqrt(((xx-431.5)/24.5)**2+((yy-329.5)/43)**2)[..., None]
    cam = np.clip((1.02-d)*12, 0, 1); cevre = np.exp(-np.maximum(d-1, 0)**2*3)*(1-cam); al = kafa[..., 3:]/255
    def poz(ad, g, kay=0.):                                              # g: merceğin parlaklığı (0..1)
        sicak = np.clip((1.15-d)*g*g*1.4, 0, 1); ton = np.array([25, 30, 245])*(1-sicak)+np.array([165, 220, 255])*sicak
        b = kafa.copy(); b[..., :3] = b[..., :3]*(1-cam*g*.92)+ton*cam*g*.92*al+np.array([18, 26, 170])*cevre*g*al
        b[..., :3] = np.minimum(b[..., :3], b[..., 3:]); yaz(ad, koy((b, k), o, eksen), kay=kay)
    for i, g in enumerate((.1, .22, .34)): poz(f'lzr_bekle_{i}', g)
    for i in range(7): poz(f'lzr_sarj_{i}', .4+.1*i)
    for i, g in enumerate((1, .9, .97)): poz(f'lzr_ates_{i}', g, 2.2)     # lazer_taret.gd ateş karelerini 2,2 aşağı alır
    kaide = a.copy(); kaide[:, :484*k] = 0; kaide[:, 870*k:] = 0
    arka = maske(boy, [(672, 338), (740, 338), (740, 402), (735, 410), (692, 413), (684, 392), (676, 362)], k)
    yaz('lzr_taban', koy((kaide, k), 6.6, (672, 521), (-2, 1))); yaz('lzr_on', koy((kaide*(1-arka), k), 6.6, (672, 521), (-2, 1)))
    yaz('lzr_enkaz', koy((a[:, 880*k:], k), 6.7, (220, 524), (0, 1)))


def yumurta():
    a, k = yukle('yumurta', mor=True); boy = a.shape[:2]; o = (10.4, 9.7); taban = 700; YU, YK = 330, 1002
    kapali, acik = a[:, :672*k], a[:, 672*k:]; b = acik.shape[:2]; kay = lambda p: [(x-672, y) for x, y in p]
    ust = maske(b, kay([(800, 0), (1240, 0), (1240, 300), (1118, 308), (1095, 316), (1050, 321), (1002, 322), (960, 321), (910, 316), (886, 308), (800, 300)]), k)
    alt = maske(b, kay([(740, 402), (833, 402), (851, 428), (867, 441), (890, 424), (899, 422), (917, 439), (924, 452), (954, 467), (984, 451), (1020, 433),
        (1032, 434), (1063, 457), (1101, 425), (1112, 426), (1132, 441), (1148, 432), (1160, 414), (1172, 401), (1270, 401), (1270, 756), (740, 756)]), k)
    namlu = maske(b, kay([(860, 325), (925, 325), (978, 342), (978, 390), (925, 385), (860, 385)]), k); orta = np.clip(1-ust-alt-namlu, 0, 1); damar = cv2.GaussianBlur(((kapali[..., 2]-kapali[..., 1] > 45) & (kapali[..., 2] > 215)).astype(np.float32), (0, 0), 3)[..., None]
    yer = lambda p, dx=0., dy=0.: koy((p, k), o, (YK-672, taban), (dx, dy))
    for i in range(2): yaz(f'ytaret_{i}', koy((parlat(kapali, damar, .25*i), k), o, (343, taban), (0, 1)))
    for i, (inis, tepme) in enumerate(((66, 0), (32, 0), (0, 0), (0, 1.2)), 2):     # kapak iner, top geri teper
        yaz(f'ytaret_{i}', yer(acik*namlu, tepme, 1), yer(acik*orta, 0, 1), yer(acik*ust, 0, 1+inis/o[1]), yer(acik*alt, 0, 1))


if __name__ == '__main__':
    for f in (uzayli, taret, lazer, yumurta): f()
    json.dump(dict(sorted(tablo.items())), open(CIKIS+'oto.json', 'w'), separators=(',', ':'))
