"""İç mekân temalarının küçük eşyaları (çalı, boru, vana, korkuluk, pano, tabela, ikaz lambası, ağaç) vektör çizilir ve
assets/hd/karo/<tema>_tiles.webp içindeki kendi hücrelerine yazılır. buyut.py karo ve iki geçişinden sonra çalıştır (karo 128 piksel)."""
import colorsys, json, math, os, sys
import cv2, numpy as np
sys.dont_write_bytecode = True; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from nesne import T, KOY
from buyut import R, oku
from mekanik import CEL, civata
SANAYI = ["demir", "fabrika", "neon", "uzay", "cekirdek", "asansor", "tren", "anagemi", "kanal", "batik"]
ac = lambda c, k: tuple(int(v+(255-v)*k) for v in c[:3]); ko = lambda c, k: tuple(int(v*(1-k)) for v in c[:3])
def renkler(a):   # vurgu: en doygun parlak piksel ailesi; govde: ortalama
    p = a[a[..., 3] > 128][:, 2::-1].astype(float)/255; h = np.array([colorsys.rgb_to_hsv(*x) for x in p]); w = (h[:, 1]*h[:, 2])**3+1e-6; i = h[:, 1]*h[:, 2] >= np.quantile(h[:, 1]*h[:, 2], .82)
    return tuple(int(v*255) for v in (p[i]*w[i, None]).sum(0)/w[i].sum()), tuple(int(v*255) for v in np.median(p, 0))
def boru(t, x, y, w, h, c):
    t.kut(x, y, w, h, .5); t.dol([ko(c, .55), ac(c, .45), c, ko(c, .65)], x0=x, x1=x+w, y1=0, kon=KOY, kal=.45); t.kut(x-.6, y, w+1.2, 1.7, .5); t.dol([ko(c, .4), ac(c, .6), c, ko(c, .55)], x0=x, x1=x+w, y1=0, kon=KOY, kal=.4)
def borular(v, g):
    t = T('', 16, 16); boru(t, 2, 6, 3.4, 11, (110, 124, 160)); boru(t, 10.4, 8.6, 3.2, 9, (92, 106, 142)); boru(t, 6, 3.4, 3.8, 14, (132, 146, 182)); t.kut(5.4, 1.8, 5, 1.7, .7); t.dol([ac(v, .4), ko(v, .35)], y0=1.8, y1=3.5, kon=KOY, kal=.4); return t
def olcer(v, g):
    t = T('', 16, 16); t.kut(2, 3.6, 12, 12.6, 1.6); t.dol(CEL, y0=3.6, y1=16, kon=KOY, kal=.6)
    for x, a in ((5.3, 2.4), (10.7, 5.4)):
        t.c.arc(x, 7.4, 2.1, 0, 7); t.dol([(250, 246, 226), (214, 206, 176)], y0=5.2, y1=9.6, kon=KOY, kal=.45); t.yol([(x, 7.4), (x+1.5*math.cos(a), 7.4+1.5*math.sin(a))], False); t.ciz((200, 40, 30), .45); t.c.arc(x, 7.4, .35, 0, 7); t.dol([(40, 40, 52)]*2)
    t.kut(4, 11.4, 8, 2.6, .5); t.dol([(26, 30, 46), (44, 52, 74)], y0=11.4, y1=14)
    for i, c in enumerate((v, (120, 230, 140), v)): t.c.arc(5.6+i*2.4, 12.7, .6, 0, 7); t.dol([ac(c, .5), c], y0=12, y1=13.4)
    return t
def hurda(v, g):
    t = T('', 16, 16); r = np.random.default_rng(11)
    for i in range(13):
        x, y, u, a = float(r.uniform(2, 13)), 15.4-float(r.uniform(0, 1))**1.6*(6-abs(i % 13-6)*.4), float(r.uniform(2, 4.2)), float(r.uniform(-.9, .9)); c = [(120, 130, 154), v, (84, 92, 116), ko(v, .35)][i % 4]; ca, sa = math.cos(a), math.sin(a)
        t.yol([(x+p*ca-q*sa, min(16, y+p*sa+q*ca)) for p, q in ((-u, -.9), (u, -.7), (u*.8, .9), (-u*.7, .8))]); t.dol([ac(c, .35), ko(c, .4)], y0=y-2, y1=y+2, kon=KOY, kal=.35)
    return t
def cali(v, g, s):   # kıvrık yapraklı öbek
    t = T('', 16, 16); r = np.random.default_rng(30+s); n = 17; b = [9.5, 11, 7.6][s]
    for i in list(range(0, n, 2))+list(range(1, n, 2)):
        a = -math.pi/2+(i/(n-1)-.5)*2.5; L = b*float(r.uniform(.72, 1.05))*(1-.22*abs(i/(n-1)-.5)); x, y = 8+(i/(n-1)-.5)*4, 16.2; ux, uy = x+L*.55*math.cos(a), y+L*.62*math.sin(a)*1.05; ex, ey = x+L*.72*math.cos(a)*1.15, min(15.4, y+L*math.sin(a)+abs(math.cos(a))*2.6); nx, ny = -math.sin(a)*.95, math.cos(a)*.95; c = g if i % 2 else ko(g, .32)
        t.yol([(x-nx*.4, y), (ux-nx, uy-ny, ux-nx, uy-ny, ex, ey), (ux+nx, uy+ny, ux+nx, uy+ny, x+nx*.4, y)]); t.dol([ac(v, .28) if i % 2 else c, ko(g, .5)], y0=16-b, y1=16, kon=ko(g, .72), kal=.28)
        t.yol([(x, y-1), (ux, uy, ux, uy, ex, ey)], False); t.ciz((*ac(v, .55), 130), .22)
    return t
def vana(v, g):
    t = T('', 16, 16); t.kut(6.4, 9.6, 3.2, 7, .6); t.dol(CEL, x0=6.4, x1=9.6, y1=0, kon=KOY, kal=.45); t.c.arc(8, 8, 6, 0, 7); t.ciz(KOY, 2.7); t.c.arc(8, 8, 6, 0, 7); t.ciz((206, 62, 52), 1.7); t.c.arc(8, 8, 6.35, 3.4, 5.6); t.ciz((255, 176, 150), .45)
    for i in range(5): a = i*1.2566-.3; t.yol([(8, 8), (8+5.6*math.cos(a), 8+5.6*math.sin(a))], False); t.ciz(KOY, 1.7); t.yol([(8, 8), (8+5.6*math.cos(a), 8+5.6*math.sin(a))], False); t.ciz((190, 54, 46), .95)
    t.c.arc(8, 8, 1.9, 0, 7); t.dol(CEL[:3], y0=6, y1=10, kon=KOY, kal=.45); return t
def tas(v, g):
    t = T('', 16, 16); t.yol([(1, 16), (1.6, 12.4), (4.6, 8.4), (8, 7), (11.6, 9.4), (14.8, 13), (15.2, 16)]); t.dol([(150, 146, 160), (92, 88, 108), (48, 46, 64)], y0=7, y1=16, kon=KOY, kal=.6)
    t.yol([(4.6, 8.4), (8, 7), (8.6, 11), (5.4, 13.2), (1.6, 12.4)]); t.dol([(196, 192, 204, 170), (120, 116, 136, 120)], y0=7, y1=13)
    for p in ([(8, 7), (8.6, 11), (11.8, 12.4), (15, 14)], [(8.6, 11), (7.4, 16)], [(5.4, 13.2), (3, 16)]): t.yol(p, False); t.ciz((36, 34, 50, 200), .35)
    return t
def cit(v, g):
    t = T('', 16, 16)
    for y in (4.6, 9.4): t.kut(-1, y, 18, 1.9, .7); t.dol([ac(v, .5), v, ko(v, .5)], y0=y, y1=y+1.9, kon=KOY, kal=.45)
    for x in (1.6, 12.2): t.kut(x, 3.4, 2.2, 13, .7); t.dol([ko(v, .25), ac(v, .5), v, ko(v, .55)], x0=x, x1=x+2.2, y1=0, kon=KOY, kal=.45); [civata(t, x+1.1, y, .5) for y in (5.6, 10.4)]
    return t
def pano(v, g):
    t = T('', 16, 16); c = g; t.kut(2.6, 3.4, 10.8, 13, 1); t.dol([ac(c, .35), c, ko(c, .5)], y0=3.4, y1=16, kon=KOY, kal=.6); t.kut(3.8, 4.8, 8.4, 4.4, .6); t.dol([(12, 26, 34), (24, 54, 62)], y0=4.8, y1=9.2, kon=KOY, kal=.35)
    t.yol([(4.6, 7.6), (6, 7.6), (6.8, 5.8), (7.8, 8.4), (8.6, 6.8), (11.4, 6.8)], False); t.ciz(ac(v, .25), .45)
    for i in range(4): t.kut(4.2+i*2, 10.6, 1.3, 1.3, .3); t.dol([ac([v, (240, 240, 245), (110, 220, 150), v][i], .3), ko(v, .2)], y0=10.6, y1=12, kon=KOY, kal=.2)
    for y in (13, 14.2): t.kut(4.4, y, 7.2, .6, .3); t.dol([ko(c, .7)]*2)
    return t
def tabela(v, g):
    t = T('', 16, 32); t.kut(7.2, 12, 1.7, 21, .3); t.dol(CEL[:4], x0=7.2, x1=8.9, y1=0, kon=KOY, kal=.45); t.yol([(8, 2.4), (15.2, 14.6), (.8, 14.6)]); t.dol([ko(v, .3), ko(v, .6)], y0=2, y1=15, kon=KOY, kal=1.2); t.yol([(8, 4.4), (13.4, 13.5), (2.6, 13.5)]); t.dol([ac(v, .45), v], y0=4, y1=14)
    t.yol([(7.1, 7), (8.9, 7), (8.5, 10.9), (7.5, 10.9)]); t.dol([(24, 20, 30)]*2); t.c.arc(8, 12.2, .75, 0, 7); t.dol([(24, 20, 30)]*2); return t
def lamba(v, g):
    t = T('', 16, 32); t.kut(4.6, 29.4, 6.8, 2.8, .7); t.dol(CEL[1:], y0=29, y1=32, kon=KOY, kal=.45); t.kut(7, 13.6, 2, 16.4, .3); t.dol(CEL, x0=7, x1=9, y1=0, kon=KOY, kal=.45); t.kut(4.6, 11.8, 6.8, 2.4, .7); t.dol(CEL, y0=11.8, y1=14.2, kon=KOY, kal=.45)
    t.yol([(5.2, 11.9), (5.2, 6.4, 6.6, 5.6, 8, 5.6), (9.4, 5.6, 10.8, 6.4, 10.8, 11.9)]); t.dol([(255, 170, 140), (236, 62, 44), (150, 24, 26)], y0=5.6, y1=12, kon=KOY, kal=.55); t.c.arc(8, 9.6, 1.4, 0, 7); t.dol([(255, 250, 220), (255, 190, 110)], y0=8, y1=11); t.yol([(6.3, 10.8), (6.2, 8, 6.6, 7, 7.4, 6.6)], False); t.ciz((255, 236, 226, 220), .5); return t
def kolon(v, g):
    t = T('', 16, 32); c = v; t.kut(4.6, 1, 6.8, 32); t.dol([ko(c, .6), ac(c, .5), c, ko(c, .35), ko(c, .7)], x0=4.6, x1=11.4, y1=0, kon=KOY, kal=.6)
    for y in (2, 15.6, 27.4): t.kut(3.4, y, 9.2, 2.8, .7); t.dol([ko(c, .45), ac(c, .65), c, ko(c, .6)], x0=3.4, x1=12.6, y1=0, kon=KOY, kal=.5); [civata(t, x, y+1.4, .5) for x in (4.8, 8, 11.2)]
    return t
def agac(v, g):
    t = T('', 16, 32); r = np.random.default_rng(8); t.kut(7, 24, 2, 9); t.dol([(70, 48, 40), (136, 96, 72), (56, 38, 34)], x0=7, x1=9, y1=0, kon=KOY, kal=.4)
    for i in range(5, -1, -1):
        y = 2+i*4.2; w = 1.9+i*1.12; n = 7; p = [(8, y-1.6)]+[(8+w*(k+1)/n*1.0, y+4.6*((k+1)/n)**.8+(1.1 if k % 2 else 0)) for k in range(n)]+[(8+w*(1-2*k/12), y+4.4+(1.3 if k % 2 else 0)) for k in range(1, 12)]+[(8-w*(k+1)/n, y+4.6*((k+1)/n)**.8+(1.1 if k % 2 else 0)) for k in range(n-1, -1, -1)]
        t.yol(p); t.dol([ac(g, .32), g, ko(g, .5)], x0=8-w, x1=8+w, y0=y-2, y1=y+6, kon=ko(g, .72), kal=.3)
        for k in range(5): a = float(r.uniform(-.8, .8)); t.yol([(8+a*w*.3, y+1.2), (8+a*w*.85, y+4.3)], False); t.ciz((*ac(g, .5), 110), .28)
    return t
def tema(ad):
    y = f'{R}hd/karo/{ad}_tiles.webp'; s = cv2.imread(y, -1); az = oku(f'{ad}/tiles.png'); d = json.load(open(f'{R}{ad}/tiles.json')); boru_ = ad in ('demir', 'neon', 'fabrika')
    def koy(isim, f):
        if not all(n in d for n in isim): return
        q = np.vstack([az[d[n]['y']*16:d[n]['y']*16+16, d[n]['x']*16:d[n]['x']*16+16] for n in isim])
        if not (q[..., 3] > 128).any(): return
        o = cv2.resize(f(*renkler(q)).ver()[..., [2, 1, 0, 3]], (128, 128*len(isim)), interpolation=cv2.INTER_AREA)
        for i, n in enumerate(isim): s[d[n]['y']*128:d[n]['y']*128+128, d[n]['x']*128:d[n]['x']*128+128] = o[i*128:i*128+128]
    for i, (n, f) in enumerate((('cali_a', borular), ('cali_b', olcer), ('cali_c', hurda))): koy([n], f if boru_ else lambda v, g, i=i: cali(v, g, i))
    koy(['tas'], vana if boru_ else tas); koy(['cit'], cit); koy(['varil'], pano); koy(['tabela_ust', 'tabela_alt'], tabela); koy(['lamba_ust', 'lamba_alt'], lamba); koy(['cam_ust', 'cam_alt'], kolon if boru_ else agac)
    if 'kapi_tl' in d: kapi(s, d, None if ad == 'demir' else renkler(az[d['kapi_ml']['y']*16:][:16, d['kapi_ml']['x']*16:][:, :4]))
    cv2.imwrite(y, s, [cv2.IMWRITE_WEBP_QUALITY, 95])
def kapi(s, d, vg):   # demir: uyarı şeritli kepenk; diğerleri: yan ışıklı
    t = T('', 32, 48); t.kut(.5, .5, 31, 48, .8); t.dol([(70, 78, 104), (36, 42, 62)], y0=0, y1=48, kon=KOY, kal=1); t.kut(3, 3, 26, 46); t.dol([(152, 164, 190), (104, 116, 146), (64, 74, 102)], y0=3, y1=48, kon=KOY, kal=.6)
    from mekanik import serit
    for y in (3.8, 27):
        if vg is None: serit(t, 3.6, y, 24.8, 5, (222, 66, 52), (232, 236, 244), 3.4)
        else: t.kut(3.8, y, 24.4, 5, .6); t.dol([(88, 100, 130), (52, 60, 86)], y0=y, y1=y+5, kon=(30, 34, 52), kal=.3); t.kut(9, y+1.7, 14, 1.6, .8); t.dol([ac(vg[0], .55), vg[0]], y0=y+1.7, y1=y+3.3, kon=ko(vg[0], .6), kal=.3)
    for y in np.arange(10.6, 26, 2.9): t.kut(3.8, y, 24.4, 2.2, .4); t.dol([(196, 206, 226), (100, 112, 142)], y0=y, y1=y+2.2, kon=(40, 46, 68), kal=.25)
    for y in np.arange(33.6, 47, 3.4): t.kut(3.8, y, 24.4, 2.7, .4); t.dol([(168, 180, 204), (84, 96, 126)], y0=y, y1=y+2.7, kon=(40, 46, 68), kal=.25)
    if vg is None: [civata(t, x, y, .8) for x in (1.8, 30.2) for y in (5, 17, 29, 41)]
    else:
        for x in (1, 29.4):
            for y in np.arange(4, 46, 5.4): t.kut(x, y, 1.6, 3.4, .7); t.dol([ac(vg[0], .5), vg[0]], y0=y, y1=y+3.4, kon=ko(vg[0], .7), kal=.25)
    o = cv2.resize(t.ver()[..., [2, 1, 0, 3]], (256, 384), interpolation=cv2.INTER_AREA)
    for i, a in enumerate('tmb'):
        for j, b in enumerate('lr'): c = d[f'kapi_{a}{b}']; s[c['y']*128:c['y']*128+128, c['x']*128:c['x']*128+128] = o[i*128:i*128+128, j*128:j*128+128]
if __name__ == '__main__': [tema(a) for a in SANAYI if os.path.exists(f'{R}hd/karo/{a}_tiles.webp')]
