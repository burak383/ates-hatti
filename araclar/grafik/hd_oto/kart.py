"""MODLAR kartları -> assets/hd/kart/<kimlik>.webp (1040x624, 8 piksel = 1 birim). Oyunun kendi çizimlerinden kurulur: bölüm
ufku, patron pozu (assets/hd/poz), menü askeri. Kart önce arkadan öne dizilir, sonra tek ışıkla renklenir.
Kullanıcı kart çizerse dosyayı aynı adla assets/hd/kart'a koymak yeter (oran 5:3, yazısız, önemli şey ortada)."""
import cv2, json, math, os, sys, numpy as np
K = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../assets/hd/'); W, H = 1040, 624
RENK = {'mavi': None, 'kizil': (0x2b, 0x39, 0xff), 'turuncu': (0x2a, 0x8c, 0xff), 'yesil': (0x4a, 0xc8, 0x6a), 'altin': (0x3c, 0xc0, 0xff)}

def ufuk(n, x=.3, koyu=1.0):
    im = cv2.imread(K+f'ufuk/{n:02d}.jpg'); h, w = im.shape[:2]; en = int(h*W/H); a = int((w-en)*x)
    return cv2.resize(im[:, a:a+en], (W, H), interpolation=cv2.INTER_AREA).astype(np.float32)/255*koyu

def asker(renk='mavi', ters=False):
    im = cv2.imread(K+'menu/asker.webp', cv2.IMREAD_UNCHANGED).astype(np.float32)/255; b, g, r, a = cv2.split(im)
    ton = np.array(RENK[renk] if RENK[renk] else (0xff, 0x8c, 0x3c), np.float32)/255      # menu_asker.gdshader ile aynı boya
    k = np.clip((r-np.maximum(g, b)-.025)/.205, 0, 1); k = k*k*(3-2*k)
    yeni = ton*r[..., None]+(np.minimum(b, g)*.66)[..., None]
    im[..., :3] = im[..., :3]*(1-k[..., None])+yeni*k[..., None]
    return im[:, ::-1] if ters else im

def patron(ad, poz='dur', ters=False):
    d = json.load(open(K+f'poz/{ad}.json')); x, y, w, h = map(int, d['pozlar'][poz]['hucre'])
    im = cv2.imread(K+f'poz/{ad}.webp', cv2.IMREAD_UNCHANGED)[y:y+h, x:x+w].astype(np.float32)/255
    ys, xs = np.where(im[..., 3] > .1); im = im[ys.min():ys.max()+1, xs.min():xs.max()+1]
    return im[:, ::-1] if ters else im

def koy(z, s, boy, x, taban, ton=1.0, isik=None, golge=True):
    """s: görsel (BGRA), boy: yükseklik, x: orta, taban: ayak çizgisi, isik: (renk, yön) kenar ışığı"""
    k = boy/s.shape[0]; s = cv2.resize(s, None, fx=k, fy=k, interpolation=cv2.INTER_AREA if k < 1 else cv2.INTER_CUBIC); s = np.clip(s, 0, 1)
    h, w = s.shape[:2]; a = s[..., 3:]; c = s[..., :3]*np.float32(ton)
    if isik:
        renk, yon = isik; kay = np.roll(a[..., 0], (int(boy*.012), int(-yon*boy*.02)), (0, 1)); kenar = cv2.GaussianBlur(np.clip(a[..., 0]-kay, 0, 1), (0, 0), boy*.008)[..., None]
        c = c+kenar*a*np.float32(renk)*1.5
    x0, y0 = int(x-w/2), int(taban-h)
    if golge:
        g = np.zeros((H, W), np.float32); cv2.ellipse(g, (int(x), int(taban-4)), (int(w*.4), int(w*.06)+4), 0, 0, 360, 1, -1); z *= 1-cv2.GaussianBlur(g, (0, 0), 14)[..., None]*.6
    ax, ay = max(0, x0), max(0, y0); bx, by = min(W, x0+w), min(H, y0+h)
    if bx <= ax or by <= ay: return
    q = (slice(ay-y0, by-y0), slice(ax-x0, bx-x0)); z[ay:by, ax:bx] = z[ay:by, ax:bx]*(1-a[q])+c[q]*a[q]

def parla(z, x, y, r, renk, guc=1.0):
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); d = np.exp(-((xx-x)**2+(yy-y)**2)/(2*(r*.45)**2))[..., None]; z += d*np.float32(renk)*guc

def sis(z, y0, renk, guc):
    k = np.clip((np.arange(H, dtype=np.float32)-y0)/(H-y0), 0, 1)[:, None, None]*guc; z[:] = z*(1-k)+np.float32(renk)*k

def alev(z, x, y, boy, yon=1):
    im = np.zeros((H, W, 3), np.float32)
    for r, c in ((1.0, (.15, .5, 1)), (.62, (.4, .85, 1)), (.3, (1, 1, 1))):
        p = np.array([[x, y-boy*.13*r], [x+yon*boy*r, y], [x, y+boy*.13*r], [x-yon*boy*.08, y]], np.int32); cv2.fillConvexPoly(im, p, c, cv2.LINE_AA)
    z += cv2.GaussianBlur(im, (0, 0), boy*.02)+cv2.GaussianBlur(im, (0, 0), boy*.16)*.9

def halka(z, x, y, r, renk, kal, a0=0, a1=360):
    im = np.zeros((H, W, 3), np.float32); cv2.ellipse(im, (int(x), int(y)), (int(r), int(r)), 0, a0, a1, renk, kal, cv2.LINE_AA); z += im+cv2.GaussianBlur(im, (0, 0), kal*2.2)*.9

def mermi(z, x, y, boy, renk=(.3, .8, 1)):
    im = np.zeros((H, W, 3), np.float32); cv2.line(im, (int(x-boy), int(y)), (int(x), int(y)), renk, 9, cv2.LINE_AA); z += im*1.2+cv2.GaussianBlur(im, (0, 0), 13)*1.4

T, M, KZ = (.25, .55, 1.0), (1.0, .65, .3), (.2, .25, 1.0)      # kenar ışıkları: turuncu, mavi, kızıl (BGR)

def atlas():
    im = cv2.imread(K+'harita1.jpg'); z = cv2.resize(im[60:1740, 200:3000], (W, H), interpolation=cv2.INTER_AREA).astype(np.float32)/255*.92
    n = [(150, 470), (300, 380), (420, 455), (560, 330), (700, 390), (850, 215)]; im = np.zeros((H, W, 3), np.float32)
    for a, b in zip(n, n[1:]):
        for i in range(0, 20, 2): cv2.line(im, tuple(int(a[j]+(b[j]-a[j])*i/20) for j in (0, 1)), tuple(int(a[j]+(b[j]-a[j])*(i+1.2)/20) for j in (0, 1)), (.35, .8, 1), 7, cv2.LINE_AA)
    z += im+cv2.GaussianBlur(im, (0, 0), 9)
    for i, p in enumerate(n):
        cv2.circle(z, p, 19, (.05, .06, .1), -1, cv2.LINE_AA); cv2.circle(z, p, 14, (.35, .8, 1) if i < 5 else (.25, .25, 1), -1, cv2.LINE_AA)
    halka(z, *n[-1], 44, (.2, .2, .9), 6); return z
def gunluk():
    z = ufuk(17, .1, .75); parla(z, 700, 210, 420, (.25, .6, 1), .55)
    halka(z, 730, 235, 150, (.35, .7, 1), 10); halka(z, 730, 235, 118, (.25, .5, .9), 4)
    for i in range(12): a = i*math.pi/6; cv2.line(z, (int(730+136*math.cos(a)), int(235+136*math.sin(a))), (int(730+150*math.cos(a)), int(235+150*math.sin(a))), (.6, .9, 1), 8, cv2.LINE_AA)
    for a, r in ((-2.2, 78), (-.55, 112)): cv2.line(z, (730, 235), (int(730+r*math.cos(a)), int(235+r*math.sin(a))), (.7, .95, 1), 11, cv2.LINE_AA)
    koy(z, asker('mavi', True), 470, 300, 600, 1.0, (T, 1)); return z
def arcade():
    z = ufuk(3, .5, .7); koy(z, patron('kar_mekanigi', 'dur'), 480, 760, 600, .8, (T, -1)); koy(z, asker('kizil', True), 400, 260, 608, 1.0, (M, -1))
    alev(z, 466, 290, 110); mermi(z, 640, 290, 50); return z
def konvoy():
    im = cv2.imread(K+'hikaye/tren_kacis.jpg'); h, w = im.shape[:2]; en = int(h*W/H); z = cv2.resize(im[:, (w-en)//2:(w-en)//2+en], (W, H), interpolation=cv2.INTER_CUBIC).astype(np.float32)/255; return z
def hatlar():
    z = ufuk(18, .35, .8); parla(z, 560, 300, 520, (1, .3, .75), .5); koy(z, asker('mavi', True), 330, 300, 604, .35, (M, 1)); halka(z, 640, 300, 170, (.9, .35, .8), 12); halka(z, 640, 300, 138, (.6, .2, .6), 4); return z
def arti():
    z = ufuk(21, .4, .6); parla(z, 520, 300, 600, (.3, .75, 1), .75); halka(z, 520, 300, 236, (.3, .7, .95), 9); koy(z, asker('altin', True), 520, 500, 606, 1.05, ((.4, .8, 1), 1)); return z
def meydanlar():
    z = ufuk(6, .5, .72); koy(z, patron('tepegoz', 'kaldir'), 560, 760, 616, .55, (T, -1)); koy(z, asker('turuncu', True), 420, 270, 606, 1.0, (T, 1)); halka(z, 800, 215, 120, (.25, .55, 1), 8)
    for a in (0, 90, 180, 270): cv2.line(z, (int(800+95*math.cos(math.radians(a))), int(215+95*math.sin(math.radians(a)))), (int(800+150*math.cos(math.radians(a))), int(215+150*math.sin(math.radians(a)))), (.4, .7, 1), 7, cv2.LINE_AA)
    return z
def tur():
    z = ufuk(13, .3, .55); koy(z, patron('karakoncolos'), 430, 190, 600, .55, (KZ, 1)); koy(z, patron('son_muhafiz', ters=True), 450, 860, 600, .55, (M, -1)); parla(z, 520, 260, 420, (.35, .15, .9), .55); koy(z, patron('demir_zihin'), 560, 525, 612, .95, (KZ, 1)); return z
def idman():
    z = ufuk(2, .4, .5); parla(z, 700, 300, 480, (.2, .4, 1), .6); koy(z, patron('komiser', ters=True), 470, 720, 604, .9, (KZ, -1)); koy(z, asker('mavi', True), 440, 270, 606, 1.0, (T, 1))
    for r in (150, 105): halka(z, 700, 330, r, (.3, .5, 1), 7)
    return z
def savun():
    im = cv2.imread(K+'hikaye/giris_ordu.jpg'); h, w = im.shape[:2]; en = int(h*W/H); z = cv2.resize(im[:, w-en-260:w-260], (W, H), interpolation=cv2.INTER_CUBIC).astype(np.float32)/255*.9
    koy(z, asker('yesil', True), 380, 210, 610, 1.0, (KZ, 1)); alev(z, 408, 308, 110); mermi(z, 690, 308, 80); return z
def iki():
    z = ufuk(1, .35, .85); koy(z, asker('kizil'), 470, 330, 604, 1.0, (T, -1)); koy(z, asker('mavi', True), 470, 710, 604, 1.0, (T, 1)); return z
def lan():
    z = ufuk(10, .45, .75); parla(z, 520, 230, 420, (1, .6, .2), .5)
    for r in (70, 130, 190): halka(z, 520, 300, r, (1, .75, .35), 9, 220, 320)
    cv2.circle(z, (520, 300), 15, (1, .9, .6), -1, cv2.LINE_AA); koy(z, asker('mavi', True), 400, 220, 606, 1.0, (M, 1)); koy(z, asker('turuncu'), 400, 820, 606, 1.0, (M, -1)); return z

def gunkosu():
    z = ufuk(10, .45, .7); parla(z, 700, 330, 460, (.9, .7, .3), .45)
    for x, h, c in ((560, 130, (.75, .72, .68)), (700, 210, (.3, .75, 1)), (840, 90, (.35, .5, .8))):      # kürsü
        cv2.rectangle(z, (x-62, 600-h), (x+62, 600), tuple(float(v)*.55 for v in c), -1, cv2.LINE_AA); cv2.rectangle(z, (x-62, 600-h), (x+62, 616-h), c, -1, cv2.LINE_AA)
    koy(z, asker('altin'), 340, 700, 392, 1.05, ((.4, .8, 1), -1)); koy(z, asker('mavi', True), 440, 270, 606, 1.0, (M, 1)); alev(z, 452, 268, 100); return z
def kosu():
    z = ufuk(12, .5, .45); parla(z, 620, 290, 560, (.9, .3, .75), .8)
    for r, k in ((230, 12), (196, 5), (160, 3)): halka(z, 640, 300, r, (1, .45, .85), k)
    koy(z, patron('tepegoz', 'kaldir'), 350, 640, 520, .32, ((1, .5, .9), -1), False); koy(z, asker('mavi', True), 450, 250, 606, 1.0, ((1, .5, .9), 1))
    for i, (a, b) in enumerate(((1, 1), (2, 1), (1, 2))): koy(z, kes('efekt06_silah.png', a/3, b/3, .333, .333), 104, 830+i*0, 200+i*150, 1.1, None, False)
    return z
# 12.42: mağaza kartları
def kes(dosya, x, y, w, h, kare=4):
    """dosya: assets/hd altındaki atlas; x, y, w, h: atlasın 1/kare birimi cinsinden hücre"""
    im = cv2.imread(K+dosya, cv2.IMREAD_UNCHANGED).astype(np.float32)/255; H_, W_ = im.shape[:2]
    im = im[int(y*H_):int((y+h)*H_), int(x*W_):int((x+w)*W_)]; ys, xs = np.where(im[..., 3] > .08); return im[ys.min():ys.max()+1, xs.min():xs.max()+1]
def boya(s, ton):
    """renkli yerleri tona çevirir (dron: mor -> mavi)"""
    c = s[..., :3]; d = c.max(2, keepdims=True); k = np.clip((d-c.min(2, keepdims=True))*3, 0, 1); s = s.copy(); s[..., :3] = c*(1-k)+d*np.float32(ton)*k*1.15; return s
def dost_dron(): return boya(kes('mekanik.png', 0, 0, .25, .25), (1, .72, .25))
def tufek(z, boy, x, taban, ton=1.0, isik=None): koy(z, asker('mavi', True), boy, x, taban, ton, isik, False)
def y_kalp():
    z = ufuk(2, .4, .6); koy(z, asker('mavi', True), 440, 500, 600, 1.0, (M, 1)); s = kes('ikmal07.png', .5, .5, .5, .5); s[..., 3] *= .62; koy(z, s, 560, 520, 600, 1.05, None, False); return z
def y_yedek():
    z = ufuk(1, .5, .75); koy(z, asker('yesil', True), 430, 700, 590, .55, (T, 1)); koy(z, asker('mavi', True), 480, 380, 606, 1.0, (T, 1)); return z
def y_hazir():
    z = ufuk(4, .4, .5); parla(z, 520, 330, 520, (.2, .6, 1), .7); koy(z, kes('ikmal07.png', .5, 0, .5, .5), 400, 520, 600, 1.0); koy(z, kes('efekt06_silah.png', .333, 0, .333, .333), 190, 520, 235, 1.1, None, False); return z
def y_saglam():
    z = ufuk(3, .5, .45); parla(z, 420, 260, 460, (.3, .6, 1), .4); tufek(z, 1500, 330, 1660, 1.05, (T, 1)); return z
def y_miras():
    z = ufuk(12, .4, .5); parla(z, 520, 250, 480, (.2, .75, 1), .6); s = asker('mavi', True); s[..., 3] *= .4; koy(z, s, 470, 520, 604, (1.3, 1.1, .8), None, False)
    koy(z, kes('ikmal07.png', 0, .5, .5, .5), 330, 520, 400, 1.0, None, False); koy(z, kes('efekt06_silah.png', 0, .666, .333, .333), 150, 520, 310, 1.15, None, False); return z
def y_sogutucu():
    z = ufuk(5, .4, .6); tufek(z, 1500, 330, 1660, (1.25, 1.02, .82), (M, 1)); halka(z, 770, 250, 120, (1, .85, .4), 12, -90, 200); halka(z, 770, 250, 120, (.35, .9, .3), 18, 200, 262); return z
def y_dron():
    z = ufuk(8, .4, .7); koy(z, asker('mavi', True), 430, 330, 606, 1.0, (M, 1)); d = dost_dron(); koy(z, d, 300, 730, 350, 1.05, (M, 1), False); return z
def y_cevik():
    z = ufuk(9, .4, .65); parla(z, 640, 420, 480, (1, .7, .3), .45); s = asker('mavi', True)
    for i, a in ((3, .16), (2, .28), (1, .45)): g = s.copy(); g[..., 3] *= a; koy(z, g, 450, 560-i*105, 604, (1.5, 1.1, .8), None, False)
    koy(z, s, 450, 560, 604, 1.0, (M, 1))
    for y, x, b in ((230, 330, 190), (330, 260, 240), (430, 340, 170)): mermi(z, x, y, b, (1, .8, .45))
    return z
def y_uzman():
    z = ufuk(19, .4, .55); parla(z, 520, 300, 520, (1, .6, .25), .6); koy(z, asker('mavi', True), 460, 520, 604, 1.0, (M, 1))
    halka(z, 520, 330, 236, (1, .75, .3), 12, -90, 210); halka(z, 520, 330, 206, (.6, .4, .2), 4)
    for i in range(3): mermi(z, 860, 250+i*46, 90, (1, .85, .4))
    return z
def y_canta():
    z = ufuk(6, .3, .6); parla(z, 700, 380, 420, (.4, .9, .4), .6); koy(z, asker('yesil', True), 440, 300, 604, 1.0, (T, 1)); koy(z, cv2.imread(K+'dekor/sandik.png', cv2.IMREAD_UNCHANGED).astype(np.float32)/255, 250, 720, 600, 1.0, (T, -1))
    parla(z, 720, 272, 260, (.2, .7, .3), .35)
    for k, r in ((9, (.05, .2, .07)), (0, (.4, .9, .5))): cv2.rectangle(z, (698-k, 206-k), (742+k, 338+k), r, -1, cv2.LINE_AA); cv2.rectangle(z, (654-k, 250-k), (786+k, 294+k), r, -1, cv2.LINE_AA)
    cv2.rectangle(z, (698, 206), (742, 338), (.4, .9, .5), -1, cv2.LINE_AA); return z
def y_avci():
    z = ufuk(13, .5, .5); koy(z, patron('tepegoz', 'kaldir'), 540, 700, 612, .7, (KZ, -1)); koy(z, asker('mavi', True), 420, 230, 606, 1.0, (T, 1)); halka(z, 700, 260, 128, (.3, .4, 1), 9)
    for a in range(0, 360, 90): c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a)); cv2.line(z, (int(700+92*c), int(260+92*s_)), (int(700+164*c), int(260+164*s_)), (.4, .5, 1), 9, cv2.LINE_AA)
    return z
def y_kazanc():
    z = ufuk(4, .5, .5); parla(z, 640, 400, 520, (.2, .7, 1), .8); koy(z, asker('altin', True), 440, 270, 604, 1.0, (T, 1))
    for i, (x, n) in enumerate(((560, 4), (690, 7), (820, 5))):
        for j in range(n): y = 588-j*34; cv2.ellipse(z, (x, y+14), (62, 21), 0, 0, 360, (.05, .32, .55), -1, cv2.LINE_AA); cv2.ellipse(z, (x, y), (62, 21), 0, 0, 360, (.3, .78, 1), -1, cv2.LINE_AA); cv2.ellipse(z, (x, y), (44, 14), 0, 0, 360, (.12, .52, .82), 4, cv2.LINE_AA)
    return z
def esya(i): return cv2.imread(K+'esya.webp', cv2.IMREAD_UNCHANGED)[:, i*320:i*320+320].astype(np.float32)/255
def y_miknatis():
    z = ufuk(7, .4, .55); parla(z, 380, 380, 480, (1, .6, .3), .5); koy(z, asker('kizil', True), 450, 300, 604, 1.0, (M, 1))
    for i in range(4): halka(z, 330, 380, 210+i*95, (1, .7, .35), 9-i*2, -42, 42)
    for i, x, y, b in ((2, 640, 330, 130), (0, 790, 450, 170), (2, 910, 250, 140)): koy(z, esya(i), b, x, y+b/2, 1.0, None, False)
    return z
def y_tilsim():
    z = ufuk(12, .5, .55); parla(z, 700, 340, 480, (.3, .8, 1), .7); koy(z, asker('yesil', True), 450, 280, 604, 1.0, (T, 1))
    for i, x, y, b in ((0, 700, 330, 230), (2, 540, 190, 120), (2, 870, 210, 130), (2, 890, 470, 150), (1, 560, 500, 150)): koy(z, esya(i), b, x, y+b/2, 1.0, None, False)
    return z
def y_yuva():
    z = ufuk(16, .5, .4); koy(z, asker('mavi', True), 450, 350, 604, 1.0, (M, 1))
    for i, (ad, x, y) in enumerate((('y_kalp', 610, 110), ('y_dron', 735, 270), ('y_cevik', 610, 440))):
        c = (1, .75, .35) if i < 2 else (.35, .8, 1); im = cv2.imread(K+f'kart/{ad}.webp').astype(np.float32)/255; im = cv2.resize(im[:, 208:832], (170, 170), interpolation=cv2.INTER_AREA)
        m = np.zeros((170, 170), np.float32); cv2.circle(m, (85, 85), 78, 1, -1, cv2.LINE_AA); p = z[y-85:y+85, x-85:x+85]; p[:] = p*(1-m[..., None])+im*m[..., None]*(1.0 if i < 2 else 1.25); halka(z, x, y, 82, c, 9 if i < 2 else 13)
    return z
def kahraman():
    z = ufuk(10, .45, .55); parla(z, 520, 420, 520, (.6, .45, .3), .5); return z
MAGAZA = 'y_kalp y_yedek y_hazir y_saglam y_miras y_sogutucu y_dron y_cevik y_uzman y_canta y_avci y_kazanc y_miknatis y_tilsim y_yuva kahraman'

def duzen():
    z = ufuk(2, .3, .6); im = np.zeros((H, W, 3), np.float32)
    for i in range(0, W, 104): cv2.line(im, (i, 0), (i, H), (.9, .65, .3), 2, cv2.LINE_AA)
    for i in range(0, H, 104): cv2.line(im, (0, i), (W, i), (.9, .65, .3), 2, cv2.LINE_AA)
    z += im*.35+cv2.GaussianBlur(im, (0, 0), 6)*.3; s = cv2.imread(K+'dekor/sandik.png', cv2.IMREAD_UNCHANGED).astype(np.float32)/255
    for x, y in ((676, 624), (884, 624), (780, 416)): koy(z, s, 208, x, y, .95, (T, -1), False)
    cv2.rectangle(z, (572, 0), (780, 208), (.5, .9, 1), 7, cv2.LINE_AA); koy(z, asker('turuncu', True), 440, 290, 606, 1.0, (T, 1)); return z

if __name__ == '__main__':
    os.makedirs(K+'kart', exist_ok=True)
    for ad in sys.argv[1:] or ('atlas gunluk arcade konvoy hatlar arti meydanlar tur savun iki lan gunkosu kosu '+MAGAZA).split():
        z = globals()[ad](); sis(z, 330, (.10, .05, .03), .35)
        yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); z *= (1-.42*np.clip(((xx-W/2)/(W*.62))**2+((yy-H/2)/(H*.72))**2, 0, 1))[..., None]
        cv2.imwrite(K+f'kart/{ad}.webp', np.clip(z*255+.5, 0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 88]); print(ad)
