"""Basit şekilli nesne ve efektlerin HD çizimi (cairo / numpy, 8x). Ölçü ve çapa özgün kareyle aynıdır."""
import json, math
import numpy as np, cv2, cairocffi as cairo
from PIL import Image
K = 8; DOK = '/tmp/dump'; C = json.load(open(f'{DOK}/capa.json'))
def oz(k): return np.asarray(Image.open(f'{DOK}/{k}.png').convert('RGBA'))
class T:
    def __init__(s, k, w=None, h=None):
        s.k = k; s.w, s.h = int(w or C[k][2]), int(h or C[k][3]); s.f = cairo.ImageSurface(cairo.FORMAT_ARGB32, s.w*K, s.h*K); s.c = cairo.Context(s.f); s.c.scale(K, K); s.c.set_line_join(1); s.c.set_line_cap(1)
    def yol(s, ps, kapa=True):
        s.c.move_to(*ps[0]); [s.c.line_to(*p) if len(p) == 2 else s.c.curve_to(*p) for p in ps[1:]]; kapa and s.c.close_path()
    def kut(s, x, y, w, h, r=0):
        if r <= 0: return s.c.rectangle(x, y, w, h)
        c = s.c; c.new_sub_path(); c.arc(x+w-r, y+r, r, -math.pi/2, 0); c.arc(x+w-r, y+h-r, r, 0, math.pi/2); c.arc(x+r, y+h-r, r, math.pi/2, math.pi); c.arc(x+r, y+r, r, math.pi, 1.5*math.pi); c.close_path()
    def dol(s, renkler, x0=0, y0=0, x1=0, y1=None, kon=None, kal=.8):
        g = cairo.LinearGradient(x0, y0, x1, s.h if y1 is None else y1); n = len(renkler)
        for i, r in enumerate(renkler): g.add_color_stop_rgba(i/max(1, n-1), *[v/255 for v in r[:3]], (r[3] if len(r) > 3 else 255)/255)
        s.c.set_source(g); s.c.fill_preserve() if kon else s.c.fill()
        if kon: s.ciz(kon, kal)
    def ciz(s, r, kal=.6): s.c.set_source_rgba(*[v/255 for v in r[:3]], (r[3] if len(r) > 3 else 255)/255); s.c.set_line_width(kal); s.c.stroke()
    def ver(s):
        a = np.frombuffer(bytes(s.f.get_data()), np.uint8).reshape(s.h*K, s.w*K, 4).astype(np.float32); al = np.maximum(a[..., 3:4], 1)
        return np.dstack([np.clip(a[..., 2::-1]*255/al, 0, 255), a[..., 3]]).astype(np.uint8)
def izgara(w, h): y, x = np.mgrid[0:h*K, 0:w*K].astype(np.float32); return (x+.5)/K, (y+.5)/K
def rampa(v, d): v = np.clip(v, 0, 1); p = np.linspace(0, 1, len(d)); return np.dstack([np.interp(v, p, [c[i] for c in d]) for i in range(len(d[0]))])
def gur(h, w, olc, s): r = np.random.default_rng(s); return cv2.resize(r.random((max(2, int(h/olc)+2), max(2, int(w/olc)+2))).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC)
KOY = (20, 18, 34)

def bayrak(k, i):
    t = T(k); t.kut(1, 23, 6, 1.6, .7); t.dol([(150, 162, 188), (70, 78, 100)], y0=23, kon=KOY)
    t.kut(2.6, .6, 2.8, 22.8, 1.2); t.dol([(235, 242, 252), (165, 176, 200), (92, 102, 128)], x0=2.6, x1=5.4, y1=0, kon=KOY)
    if i == 0: t.kut(5.2, 3, 2.3, 7, .8); t.dol([(120, 130, 152), (70, 78, 98)], y0=3, y1=10, kon=KOY)
    else:
        d = .7 if i == 1 else -.7
        t.yol([(5.4, 1.6), (8, 1.6-d, 10.5, 1.6+d, 12.6, 1.8), (15.4, 4.4), (12.6, 7), (10.5, 7+d, 8, 7-d, 5.4, 7)]); t.dol([(255, 206, 84), (255, 158, 36), (214, 96, 14)], y0=1, y1=7.6, kon=KOY)
        t.kut(7.2, 3.5, 5, 1.8, .6); t.dol([(255, 246, 206), (255, 222, 140)], y0=3, y1=6)
    return t.ver()
def siper(k, hasar):
    t = T(k); W = t.w; H = t.h; m = W/2
    for s in (-1, 1):
        X = lambda v: m+s*v
        t.yol([(X(16.5), 3), (X(20), 22), (X(14.5), 22), (X(14.5), 3)]); t.dol([(112, 128, 152), (52, 62, 82)], kon=KOY)
        t.yol([(X(17.6), 9), (X(18.9), 16), (X(16.4), 16), (X(16.2), 9)]); t.dol([(232, 186, 66), (150, 110, 34)], y0=9, y1=16)
        t.kut(min(X(12.5), X(20.4)), 21.6, 7.9, 3, .8); t.dol([(96, 110, 134), (38, 46, 64)], y0=21, kon=KOY)
    t.yol([(m-15, 3.6), (m+15, 3.6), (m+16, 21.6), (m-16, 21.6)]); t.dol([(116, 140, 170), (74, 94, 124), (42, 54, 76)], y0=3, y1=22, kon=KOY)
    t.kut(m-14.5, .6, 29, 4, 1); t.dol([(74, 80, 94), (40, 44, 56)], y0=0, y1=5, kon=KOY)
    t.c.save(); t.kut(m-14, 1.1, 28, 3, .7); t.c.clip()
    for x in np.arange(m-18, m+16, 5): t.yol([(x, 4.6), (x+3, .6), (x+5.4, .6), (x+2.4, 4.6)]); t.dol([(250, 204, 76), (196, 140, 34)], y0=0, y1=5)
    t.c.restore()
    t.kut(m-12.6, 6, 25.2, 9.6, 1); t.dol([(98, 124, 158), (62, 82, 112)], y0=6, y1=16); t.kut(m-12.6, 6, 25.2, 9.6, 1); t.ciz((150, 176, 206, 150), .35)
    t.yol([(m-4.5, 12.6), (m, 8.2), (m+4.5, 12.6), (m+2.4, 12.6), (m, 10.6), (m-2.4, 12.6)]); t.dol([(120, 206, 255), (52, 140, 226)], y0=8, y1=13)
    for y in (17, 18.7, 20.4): t.kut(m-9, y, 18, .8, .4); t.dol([(24, 30, 46)]*2)
    for x in (-11.6, 11.6):
        for y in (7, 14.6): t.c.arc(m+x, y, .55, 0, 7); t.dol([(190, 208, 228), (90, 106, 130)], y0=y-.5, y1=y+.5)
    if hasar:
        r = np.random.default_rng(4)
        for x, y in [(-9, 9), (8, 7.6), (10, 13), (-3, 17), (4, 14)][:3 if hasar == 1 else 5]:
            t.c.arc(m+x, y, 1.5, 0, 7); t.dol([(12, 12, 20)]*2); t.c.arc(m+x, y, 1.6, 2.4, 5.6); t.ciz((180, 196, 214), .4)
    if hasar == 2:
        for p in ([(5, 4), (7.6, 8), (5.6, 11), (9.4, 15), (7.6, 21)], [(-6, 14), (-8.4, 17), (-6.6, 21)], [(7.6, 8), (13, 6.4)]): t.yol([(m+x, y) for x, y in p], False); t.ciz((10, 10, 18), .9); t.yol([(m+x+.5, y) for x, y in p], False); t.ciz((168, 188, 212, 170), .25)
        t.c.set_operator(cairo.OPERATOR_CLEAR); t.yol([(m+16, -1), (m+7, -1), (m+9, 2.4), (m+11.6, 3), (m+12.4, 6), (m+16, 6.4)]); t.c.fill()
    return t.ver()
def balon(k):
    a = oz(k).astype(np.float32); h, w = a.shape[:2]; up = cv2.resize(a*np.dstack([a[..., 3:4]/255]*3+[np.ones((h, w, 1), np.float32)]), (w*K, h*K), interpolation=cv2.INTER_CUBIC); up = cv2.GaussianBlur(np.clip(up, 0, 255), (0, 0), 4)
    al = np.maximum(up[..., 3:4], 1); rgb = np.clip(up[..., :3]*255/al, 0, 255); x, y = izgara(w, h); ax, ay = C[k][0], C[k][1]; R = 14.2; r = np.hypot(x-ax, y-ay)
    ince = np.exp(-((r-R+.7)/.45)**2); rgb = rgb*(1-.75*ince[..., None])+np.array([190, 246, 255])*.75*ince[..., None]; A = np.maximum(up[..., 3], 225*ince)
    px, py = (x-ax)/4.6, (y-ay)/4.6; q = np.stack([np.abs(px), np.abs(px*.5+py*.866), np.abs(px*.5-py*.866)]); q = np.abs(q-np.round(q)).min(0); pet = np.exp(-(q/.05)**2)*(r < R-1.5)*np.clip(r/R, .2, 1); rgb += pet[..., None]*np.array([40, 110, 120]); A = np.maximum(A, A+pet*50)
    pr = np.exp(-(((x-ax+6)*.8+(y-ay+8)*.6)/3)**2-(((x-ax+6)*-.6+(y-ay+8)*.8)/1.2)**2); rgb = rgb*(1-pr[..., None])+255*pr[..., None]; A = np.maximum(A, 235*pr)
    return np.dstack([rgb, A]).clip(0, 255).astype(np.uint8)
def elektrik(k):
    a = oz(k); h, w = a.shape[:2]; up = np.asarray(cv2.resize((a[..., 3] > 0).astype(np.float32), (w*K, h*K), interpolation=cv2.INTER_CUBIC)); g = cv2.GaussianBlur(up, (0, 0), 4.5); cek = np.clip((g-.5)*4+.25, 0, 1); hal = np.clip(cv2.GaussianBlur(up, (0, 0), 11)*1.3, 0, 1)
    rgb = rampa(np.maximum(cek, hal*.35), [(40, 90, 255), (110, 196, 255), (240, 252, 255)]); return np.dstack([rgb, np.maximum(cek, hal*.6)*255]).astype(np.uint8)
ATES = [(150, 24, 8, 0), (206, 44, 10, 170), (255, 110, 20, 240), (255, 190, 60, 255), (255, 250, 214, 255)]
def alev(k, tohum):
    a = oz(k); h, w = a.shape[:2]; m = cv2.resize((a[..., 3] > 0).astype(np.float32), (w*K, h*K), interpolation=cv2.INTER_LINEAR); s = max(5, w*K*.09)
    x, y = np.meshgrid(np.arange(w*K, dtype=np.float32), np.arange(h*K, dtype=np.float32)); n = gur(h*K, w*K, w*K*.28, tohum)-.5; sol = np.clip(y/(h*K)*-1+1.2, .2, 1)
    m = cv2.remap(m, x+n*w*K*.22*sol, y, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE); d = cv2.distanceTransform((cv2.GaussianBlur(m, (0, 0), s*.6) > .42).astype(np.uint8), cv2.DIST_L2, 5)
    v = d/max(1, d.max()); v = cv2.GaussianBlur(v, (0, 0), 2)*(.62+.5*y/(h*K))+n*.16*(v > 0); v = np.where(d > 0, np.clip(v*.95+.2, 0, 1), 0); o = rampa(v, ATES); o[..., 3] = cv2.GaussianBlur(o[..., 3].astype(np.float32), (0, 0), 1.6); o[..., :3][d <= 0] = (206, 44, 10); return o.clip(0, 255).astype(np.uint8)
def duman(k, tohum):
    a = oz(k); h, w = a.shape[:2]; x, y = izgara(w, h); r = np.hypot((x-w/2)/(w/2), (y-h/2)/(h/2))+(gur(h*K, w*K, w*K*.3, tohum)-.5)*.5
    v = np.clip(1.1-r+(-(x-w/2)-(y-h/2))/w*.35, 0, 1); return np.dstack([rampa(v, [(70, 66, 78), (118, 112, 124), (176, 170, 182)]), 225*np.clip((1-r)*2.6, 0, 1)]).astype(np.uint8)
def sok(k):
    a = oz(k); h, w = a.shape[:2]; x, y = izgara(w, h); u = np.abs(x-w/2)/(w/2); tepe = h*(1-np.clip(.94-u**2.2*.94, 0, 1)); n = (gur(h*K, w*K, 16, 7)-.5)*2; v = np.clip((y-tepe+n)/(h*.95), 0, 1); o = rampa(np.where(y > tepe+n, v*.85+.18, 0), ATES); return o.clip(0, 255).astype(np.uint8)
def saplit(k):
    t = T(k); t.yol([(.2, 0), (9.8, 0), (8.6, 5), (7.4, 12), (6.2, 19), (5.2, 25.6), (4.4, 19), (2.8, 12), (1.4, 5)]); t.dol([(236, 250, 255), (150, 212, 250), (70, 128, 204)], x0=0, x1=10, y1=4, kon=(24, 40, 78), kal=.6)
    t.yol([(2, .4), (3.6, .4), (4.4, 10), (4.7, 18), (3.4, 11)]); t.dol([(255, 255, 255, 230), (255, 255, 255, 40)], y1=18); t.yol([(6.8, .5), (8, .5), (6.6, 12), (5.6, 19)]); t.dol([(40, 96, 176, 150), (40, 96, 176, 30)], y1=19); return t.ver()
def panel(k, tur, acik):
    t = T(k); W, H = t.w, t.h
    if tur == 'kiris':
        t.kut(.4, .4, W-.8, H-.8, .8); t.dol([(92, 98, 118), (54, 58, 74), (34, 36, 48)], kon=KOY); t.kut(1.2, 1, W-2.4, .9, .4); t.dol([(170, 178, 198)]*2)
        t.c.save(); t.kut(.8, H-4.6, W-1.6, 3.9, .3); t.dol([(26, 24, 34)]*2); t.kut(.8, H-4.6, W-1.6, 3.9, .3); t.c.clip()
        for x in np.arange(-4, W+4, 7.2): t.yol([(x, H), (x+3.4, H-5), (x+6.6, H-5), (x+3.2, H)]); t.dol([(255, 214, 72), (214, 156, 24)], y0=H-5)
        t.c.restore(); r = (255, 210, 70) if acik else (255, 58, 58)
        for x in (6.5, W-6.5):
            t.c.arc(x, 6.4, 3.1, 0, 7); t.dol([(24, 24, 34)]*2); t.c.arc(x, 6.4, 2.3, 0, 7); t.dol([tuple(min(255, v+90) for v in r), r, tuple(int(v*.6) for v in r)], y0=4, y1=8.8)
        for x in np.arange(13, W-13, 5): t.yol([(x, 4), (x+3, 8.4)], False); t.ciz((28, 30, 42), .7)
    elif tur == 'baca':
        t.kut(4.4, .4, W-8.8, 5, .8); t.dol([(96, 122, 72), (54, 72, 42)], y1=5, kon=KOY); t.kut(.4, 4.2, W-.8, H-4.6, .8); t.dol([(140, 152, 96), (82, 98, 58), (46, 56, 36)], y0=4, kon=KOY)
        for x in np.linspace(6.6, W-6.6, 4): t.c.arc(x, 2.6, .85, 0, 7); t.dol([(210, 255, 130), (120, 226, 60)] if acik else [(96, 156, 60), (58, 104, 38)], y0=1.8, y1=3.4)
    elif tur == 'jet':
        t.kut(3, .4, W-6, 3.6, .7); t.dol([(98, 88, 80), (58, 50, 48)], y1=4, kon=KOY); t.kut(.4, 3, W-.8, H-3.4, .8); t.dol([(142, 120, 104), (84, 70, 64), (48, 40, 40)], y0=3, kon=KOY)
        for x in np.linspace(5, W-7, 5): t.kut(x, 1, 2, 1.9, .4); t.dol([(255, 170, 70), (120, 40, 14)], y0=1, y1=3)
    else:
        t.kut(0, .3, W, H-.6, .4); t.dol([(98, 76, 142), (58, 42, 88), (34, 26, 54)], kon=KOY, kal=.5); t.kut(1.4, .9, W-2.8, .7, .3); t.dol([(142, 112, 206)]*2)
        for x in (4.6, W-4.6): t.c.arc(x, 2.5, .6, 0, 7); t.dol([(255, 120, 150), (230, 40, 90)], y0=2, y1=3)
    return t.ver()
def torba(k):
    a = oz(k); t = T(k); p = a[a[..., 3] > 200][:, :3].astype(int); p = p[p.sum(1) > 120]; r = np.median(p, 0); H = t.h; W = t.w; f = lambda c, m: tuple(int(max(0, min(255, v*m))) for v in c); g = W/3
    for i in (0, 2, 1):
        x = i*g; y = .8 if i == 1 else .3
        t.yol([(x+1.6, y+1.2), (x+g*.3, y-.4, x+g*.7, y-.4, x+g-1.6, y+1.2), (x+g+.1, y+5, x+g+.1, H-5, x+g-1.6, H-1), (x+g*.7, H, x+g*.3, H, x+1.6, H-1), (x-.1, H-5, x-.1, y+5, x+1.6, y+1.2)]); t.dol([f(r, 1.3), r, f(r, .62)], y0=0, kon=KOY)
        t.yol([(x+2.2, y+3.4), (x+g*.4, y+4.4, x+g*.6, y+4.4, x+g-2.2, y+3.4)], False); t.c.set_dash([.9, .7]); t.ciz((*f(r, .5), 220), .45); t.c.set_dash([])
        t.yol([(x+3, H-6), (x+g*.35, H-4.4, x+g*.5, H-5.2, x+g*.6, H-6.4)], False); t.ciz((*f(r, .55), 150), .5); t.yol([(x+2.6, y+6), (x+2.2, y+9, x+2.2, y+11, x+2.8, y+13)], False); t.ciz((*f(r, 1.5), 120), .8)
    return t.ver()
def uret(cikis):
    o = {}
    for k in C:
        n = int(k.split('_')[-1]) if k.split('_')[-1].isdigit() else 0; r = None
        if k.startswith('bayrak_'): r = bayrak(k, n)
        elif k in ('siper_a_0', 'siper_a_1', 'siper_a_2'): r = siper(k, n)
        elif k.startswith('balon_'): r = balon(k)
        elif k == 'elektrik_kapali': r = panel(k, 'el', 0)
        elif k.startswith('elektrik_'): r = elektrik(k)
        elif k.startswith(('alev_', 'jet_alev_')): r = alev(k, 11+n)
        elif k.startswith('duman_'): r = duman(k, 3+n)
        elif k.startswith('sok_'): r = sok(k)
        elif k == 'saplit': r = saplit(k)
        elif k.startswith('kiris_'): r = panel(k, 'kiris', n)
        elif k.startswith('baca_'): r = panel(k, 'baca', n)
        elif k == 'jet_agiz': r = panel(k, 'jet', 0)
        elif k.endswith('_26t_1') and C[k][2] > 40: r = torba(k)
        if r is not None: Image.fromarray(r, 'RGBA').save(f'{cikis}/{k}.png'); o[k] = [C[k][0], C[k][1], int(C[k][2]), int(C[k][3])]
    return o
