"""Mekanik parçaların HD çizimi (asansör, bant, pres, merdiven, ip) -> assets/hd/oto/mek_*.png. uret.py'den sonra çalıştır."""
import json, math, os, sys
import numpy as np
from PIL import Image
sys.dont_write_bytecode = True; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from nesne import T, KOY
from buyut import R, ice
CEL = [(196, 210, 230), (118, 134, 164), (62, 74, 104), (38, 46, 70)]
def civata(t, x, y, r=.75): t.c.arc(x, y, r, 0, 7); t.dol([(214, 226, 242), (84, 98, 126)], y0=y-r, y1=y+r, kon=KOY, kal=.22)
def serit(t, x, y, w, h, a=(250, 196, 52), b=(34, 34, 46), ad=2.6):
    t.c.save(); t.kut(x, y, w, h, .4); t.c.clip(); t.kut(x, y, w, h); t.dol([a, tuple(int(v*.72) for v in a)], y0=y, y1=y+h)
    for i in range(-2, int(w/ad/2)+3): t.yol([(x+i*ad*2, y+h), (x+i*ad*2+h, y), (x+i*ad*2+h+ad, y), (x+i*ad*2+ad, y+h)]); t.dol([b, b])
    t.c.restore()
def asansor():
    t = T('', 48, 16); t.kut(.4, .5, 47.2, 15, 1.8); t.dol(CEL, y0=0, y1=16, kon=KOY, kal=.8)
    t.kut(1.6, 1.3, 44.8, 2.2, .9); t.dol([(236, 244, 254), (150, 168, 198)], y0=1.3, y1=3.5); serit(t, 1.8, 11.9, 44.4, 2.4)
    for x in (2.4, 17.2, 32): t.kut(x, 4.6, 13.6, 6.4, .8); t.dol([(66, 80, 114), (88, 104, 140)], y0=4.6, y1=11, kon=(28, 34, 54), kal=.35); [civata(t, x+q, z, .5) for q in (1.4, 12.2) for z in (5.9, 9.7)]
    for x in (4.6, 43.4): t.c.arc(x, 7.8, 1.15, 0, 7); t.dol([(255, 244, 190), (255, 176, 40)], y0=6.6, y1=9, kon=(110, 60, 10), kal=.3)
    return t.ver()
def bant():
    t = T('', 64, 64)
    for f in range(4):
        y = f*16; t.kut(.5, y+.6, 63, 14.8, 5.4); t.dol([(74, 82, 100), (34, 38, 52), (20, 22, 34)], y0=y, y1=y+16, kon=KOY, kal=.9)
        for i in range(-1, 17):   # kauçuk paletler: üstte sağa, altta sola akar
            for yy, s in ((y+1.1, 1), (y+13, -1)):
                x = i*4+s*f; t.c.save(); t.kut(3.4, yy, 57.2, 1.9, .5); t.c.clip(); t.kut(x, yy, 2.5, 1.9, .4); t.dol([(150, 162, 186), (88, 98, 122)], y0=yy, y1=yy+1.9); t.c.restore()
        t.kut(3.6, y+3.9, 56.8, 8.2, 2.6); t.dol([(26, 30, 46), (46, 54, 78)], y0=y+4, y1=y+12, kon=(12, 14, 24), kal=.4)
        for x in [7.4]+[13.333+q*5.333 for q in range(8)]+[56.6]:
            r = 3.1 if x in (7.4, 56.6) else 2.2; t.c.arc(x, y+8, r, 0, 7); t.dol([(204, 214, 232), (112, 126, 154), (56, 66, 92)], y0=y+8-r, y1=y+8+r, kon=KOY, kal=.35)
            for q in range(3): a = q*2.094+f*.5236; t.yol([(x+.7*math.cos(a), y+8+.7*math.sin(a)), (x+(r-.6)*math.cos(a), y+8+(r-.6)*math.sin(a))], False); t.ciz((38, 46, 68), .5)
            t.c.arc(x, y+8, .62, 0, 7); t.dol([(255, 176, 66), (206, 96, 24)], y0=y+7.4, y1=y+8.6)
    return t.ver()
def pres_bas():
    t = T('', 32, 22); t.kut(8, 0, 16, 3, .6); t.dol([(206, 218, 236), (96, 110, 140), (52, 62, 88)], x0=8, x1=24, y1=0, kon=KOY)
    t.yol([(3, 1.6), (29, 1.6), (31.4, 4.4), (31.4, 9), (.6, 9), (.6, 4.4)]); t.dol([(74, 84, 112), (176, 190, 214), (206, 218, 236), (124, 138, 168), (54, 62, 88)], x0=.6, x1=31.4, y1=0, kon=KOY)
    t.kut(3, 8.6, 26, 4, .4); t.dol([(30, 34, 50), (62, 72, 98), (30, 34, 50)], x0=3, x1=29, y1=0, kon=KOY)
    for x in (6, 11, 16, 21, 26): t.kut(x-1.1, 9, 2.2, 3.2, .5); t.dol([(236, 242, 250), (112, 126, 154)], x0=x-1, x1=x+1, y1=0)
    t.yol([(.6, 12.4), (31.4, 12.4), (31.4, 19), (29.4, 21.6), (2.6, 21.6), (.6, 19)]); t.dol([(66, 76, 102), (150, 164, 192), (176, 190, 214), (104, 118, 148), (48, 56, 80)], x0=.6, x1=31.4, y1=0, kon=KOY)
    serit(t, 1.6, 13.8, 28.8, 3.6, (255, 150, 40)); [civata(t, x, 5.4) for x in (5, 27)]; t.yol([(3, 20.2), (29, 20.2)], False); t.ciz((255, 122, 60, 190), .6); return t.ver()
def pres_kolon():
    t = T('', 32, 8); t.kut(7.4, -1, 17.2, 10); t.dol([(34, 40, 60), (124, 140, 170), (232, 240, 250), (150, 166, 196), (66, 78, 108), (28, 34, 52)], x0=7.4, x1=24.6, y1=0)
    for x in (7.4, 24.6): t.yol([(x, -1), (x, 9)], False); t.ciz(KOY, .8)
    return t.ver()
def merdiven():
    t = T('', 16, 16)
    for y in (3.4, 11.4): t.kut(2.6, y-1.1, 10.8, 2.2, .9); t.dol([(240, 246, 255), (150, 168, 200), (72, 84, 116)], y0=y-1.1, y1=y+1.1, kon=KOY, kal=.45)
    for x in (1.1, 11.9):
        t.kut(x, -1, 3, 18); t.dol([(92, 106, 140), (224, 234, 250), (140, 156, 188), (66, 78, 110)], x0=x, x1=x+3, y1=0)
        for q in (x, x+3): t.yol([(q, -1), (q, 17)], False); t.ciz(KOY, .55)
        [civata(t, x+1.5, y, .55) for y in (3.4, 11.4)]
    return t.ver()
def ip():
    t = T('', 16, 16); t.c.save(); t.kut(5.4, -1, 5.2, 18); t.c.clip(); t.kut(5, -1, 6, 18); t.dol([(74, 48, 24), (196, 150, 84), (226, 184, 116), (150, 106, 54), (70, 44, 22)], x0=5.4, x1=10.6, y1=0)
    for i in range(-3, 9): y = i*2.6667; t.yol([(4.4, y+4), (7, y+3, 9, y+.8, 11.6, y-.6)], False); t.ciz((66, 40, 18), .55); t.yol([(4.4, y+4.8), (7, y+3.8, 9, y+1.6, 11.6, y+.2)], False); t.ciz((250, 218, 156, 150), .35)
    t.c.restore()
    for x in (5.4, 10.6): t.yol([(x, -1), (x, 17)], False); t.ciz((40, 24, 12), .5)
    return t.ver()
def kutuk():   # yuvarlanan kütüğün kesiti (nehir)
    t = T('', 28, 26); r = np.random.default_rng(5); cx, cy = 14, 13; n = 26; a = [i*2*math.pi/n for i in range(n)]; k = [12.3+float(r.uniform(-.5, .5)) for _ in a]
    t.yol([(cx+q*math.cos(z), cy+q*math.sin(z)*.98) for z, q in zip(a, k)]); t.dol([(128, 88, 52), (82, 52, 30), (46, 28, 18)], y0=1, y1=27, kon=KOY, kal=.8)
    for i in range(n): z = a[i]+.1; t.yol([(cx+10.6*math.cos(z), cy+10.4*math.sin(z)), (cx+12*math.cos(z), cy+11.8*math.sin(z))], False); t.ciz((38, 22, 14, 200), .5)
    for q, c in ((10.3, [(246, 206, 142), (214, 160, 92)]), (8.9, [(232, 184, 116), (196, 142, 78)]), (7.2, [(244, 202, 138), (208, 154, 88)]), (5.4, [(228, 178, 110), (190, 134, 72)]), (3.6, [(240, 196, 130), (200, 146, 82)]), (1.8, [(196, 138, 76), (150, 98, 50)])):
        t.yol([(cx+(q+.35*math.sin(z*3+q))*math.cos(z), cy+(q+.35*math.sin(z*3+q))*.98*math.sin(z)) for z in np.linspace(0, 6.18, 60)]); t.dol(c, y0=3, y1=25, kon=(142, 92, 48, 190), kal=.3)
    for z, u, v in ((.5, 2.5, 9.6), (2.3, 4, 9.9), (4.1, 3, 8.8), (5.3, 5, 10)): t.yol([(cx+u*math.cos(z), cy+u*math.sin(z)), (cx+(u+v)/2*math.cos(z+.05), cy+(u+v)/2*math.sin(z+.05)), (cx+v*math.cos(z-.03), cy+v*math.sin(z-.03))], False); t.ciz((96, 58, 30), .4)
    t.c.arc(cx, cy, 11.4, 3.5, 4.9); t.ciz((255, 236, 190, 120), .6); return t.ver()
def elektrik(n):   # zeminden yükselen ince arklar; kenarlara değmeden biter
    import cv2; h = 21 if n == 3 else 22; k = 8; r = np.random.default_rng(70+n); cek = np.zeros((h*k, 16*k), np.float32)
    for q in range(3):
        x0 = 3+q*5+float(r.uniform(-.8, .8)); boy = float(r.uniform(9, 17)); p = [(x0, h-1.2)]; m = 9
        for i in range(1, m): p.append((float(np.clip(p[-1][0]+r.uniform(-1.9, 1.9), 2.4, 13.6)), h-1.2-boy*i/(m-1)))
        kol = [(p[4], (float(np.clip(p[4][0]+r.uniform(-4, 4), 2.4, 13.6)), p[4][1]-3.4), (float(np.clip(p[4][0]+r.uniform(-5, 5), 2.4, 13.6)), p[4][1]-5.4))]
        for l, w in ((p, 7), (kol[0], 4)):
            for a, b in zip(l, l[1:]): cv2.line(cek, tuple(int(v*k*8) for v in a), tuple(int(v*k*8) for v in b), 1., max(1, w-(l.index(b)//2)), cv2.LINE_AA, 3)
    hal = np.clip(cv2.GaussianBlur(cek, (0, 0), 11)*2.6+cv2.GaussianBlur(cek, (0, 0), 4)*.9, 0, 1); c = cv2.GaussianBlur(cek, (0, 0), 1.1); u = np.maximum(c, hal*.62); y, x = np.mgrid[0:h*k, 0:16*k]/k; u *= np.clip(np.minimum(x, 16-x)/1.6, 0, 1)*np.clip(y/2, 0, 1)
    renk = np.array([72, 150, 255])*(1-c[..., None])+np.array([244, 252, 255])*c[..., None]; return np.dstack([renk, u*255]).clip(0, 255).astype(np.uint8)
if __name__ == '__main__':
    J = R+'hd/oto/oto.json'; J_ = json.load(open(J))
    for f in (asansor, bant, pres_bas, pres_kolon, merdiven, ip, kutuk):
        a = f(); k = ('nehir_' if f is kutuk else 'mek_')+f.__name__; Image.fromarray(a, 'RGBA').save(f'{R}hd/oto/{k}.png'); ice(f'{R}hd/oto/{k}.png'); J_[k] = [0, 0, a.shape[1]//8, a.shape[0]//8]
    for n in range(4): Image.fromarray(elektrik(n), 'RGBA').save(f'{R}hd/oto/elektrik_{n}.png')
    json.dump(dict(sorted(J_.items())), open(J, 'w'), separators=(',', ':'))
