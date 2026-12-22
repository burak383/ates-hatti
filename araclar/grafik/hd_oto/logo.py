"""HD menü logosu: özgün baslik.png yerleşimi ve renkleri, vektör çizim. Çıktı assets/hd/logo_hd.png (merkez = logo merkezi, 5x)."""
import math, os
import numpy as np, cv2, cairocffi as cairo
from fontTools.ttLib import TTFont
from fontTools.pens.recordingPen import DecomposingRecordingPen
from PIL import Image
K = 5; W, H = 440, 104; OX, OY = 220, 52
F = TTFont('/usr/share/fonts/truetype/google-fonts/ofl/anton/Anton-Regular.ttf'); GS = F.getGlyphSet(); CM = F.getBestCmap()
HARF = [('A', 8, 40, 5, 52), ('T', 44, 73, 5, 52), ('E', 77, 106, 5, 52), ('Ş', 110, 145, 5, 67.5), ('H', 167, 199, 5, 52), ('A', 203, 235, 5, 52), ('T', 239, 268, 5, 52), ('T', 272, 301, 5, 52), ('I', 305, 317, 5, 52)]
def yuz():
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, W*K, H*K); c = cairo.Context(s); c.scale(K, K); c.translate(OX, OY); c.set_line_join(1); c.set_line_cap(1); return s, c
def dizi(s): return np.frombuffer(bytes(s.get_data()), np.uint8).reshape(H*K, W*K, 4).astype(np.float32)[..., [2, 1, 0, 3]].copy()
def yol(c, ch, x0, x1, y0, y1):
    p = DecomposingRecordingPen(GS); GS[CM[ord(ch)]].draw(p); q = [a for o, v in p.value for a in v if a]; ax, bx = min(a[0] for a in q), max(a[0] for a in q); ay, by = min(a[1] for a in q), max(a[1] for a in q)
    f = lambda a: (x0-162+(a[0]-ax)/(bx-ax)*(x1-x0), y1-37.5-(a[1]-ay)/(by-ay)*(y1-y0)); son = None
    for o, v in p.value:
        if o == 'moveTo': son = v[0]; c.move_to(*f(son))
        elif o == 'lineTo': son = v[0]; c.line_to(*f(son))
        elif o == 'curveTo': c.curve_to(*f(v[0]), *f(v[1]), *f(v[2])); son = v[2]
        elif o == 'qCurveTo':
            pts = list(v)
            for i in range(len(pts)-1):
                k = pts[i]; e = pts[i+1] if i == len(pts)-2 else ((pts[i][0]+pts[i+1][0])/2, (pts[i][1]+pts[i+1][1])/2)
                a = (son[0]+2/3*(k[0]-son[0]), son[1]+2/3*(k[1]-son[1])); b = (e[0]+2/3*(k[0]-e[0]), e[1]+2/3*(k[1]-e[1])); c.curve_to(*f(a), *f(b), *f(e)); son = e
        else: c.close_path()
def hepsi(c, dx=0, dy=0):
    c.save(); c.translate(dx, dy); [yol(c, *h) for h in HARF]; c.restore()
def r(h, a=1): return tuple(int(h[i:i+2], 16)/255 for i in (0, 2, 4))+(a,)
def grad(y0, y1, *d):
    g = cairo.LinearGradient(0, y0, 0, y1); [g.add_color_stop_rgba(p, *r(h)) for p, h in d]; return g
s, c = yuz()
# kanatlar
for yon in (-1, 1):
    for x1, a0, b0, a1, b1, u, al in ((206, -26, -14, -36, -32, 'aeb6c6', '474d5e'), (198, -18, -6, -27, -24, 'd6dbe6', '646c80'), (212, -12, 0, -22, -17, 'ff6a4a', '8c1a16'), (206, -4, 8, -13, -9, 'f2553a', '761412'), (198, 4, 14, -4, 0, 'd8432e', '5e0f10')):
        p = [(148, a0), (x1-6, a1+.5), (x1+3, (a1+b1)/2), (x1-3, b1+.8), (148, b0)]
        c.new_path(); c.move_to(yon*p[0][0], p[0][1]); c.curve_to(yon*170, a0-3, yon*(x1-26), a1+1, yon*p[2][0], p[2][1]); c.curve_to(yon*(x1-18), b1+2.5, yon*172, b0-1, yon*p[4][0], p[4][1]); c.close_path()
        c.set_source_rgba(.03, .02, .06, 1); c.set_line_width(3); c.stroke_preserve(); c.set_source(grad(a1, b0, (0, u), (.45, u), (1, al))); c.fill()
        c.move_to(yon*150, a0+2.2); c.curve_to(yon*170, a0-1, yon*(x1-26), a1+2.6, yon*(x1-4), (a1+b1)/2-.4); c.set_source_rgba(1, 1, 1, .5); c.set_line_width(.8); c.stroke()
# şevronlar, yıldız
for i in range(3):
    y = -22.5+i*5.4; c.move_to(-12, y); c.line_to(-5, y+6); c.line_to(2, y)
    c.set_source_rgba(.03, .02, .06, 1); c.set_line_width(4.4); c.stroke_preserve(); c.set_source(grad(y, y+6, (0, 'f4f6fb' if i != 1 else 'ff8a62'), (1, '7d879c' if i != 1 else 'b5241c'))); c.set_line_width(2.5); c.stroke()
pt = [(-5+(8.2 if i % 2 == 0 else 3.5)*math.sin(i*math.pi/5), -29.5-(8.2 if i % 2 == 0 else 3.5)*math.cos(i*math.pi/5)) for i in range(10)]
c.move_to(*pt[0]); [c.line_to(*q) for q in pt[1:]]; c.close_path(); c.set_source_rgba(.05, .02, .02, 1); c.set_line_width(3.2); c.stroke_preserve(); c.set_source(grad(-38, -22, (0, 'fff3a8'), (.45, 'ffd23c'), (1, 'e0851a'))); c.fill()
for i in range(0, 10, 2): c.move_to(-5, -29.5); c.line_to(*pt[i]); c.set_source_rgba(1, 1, .85, .45); c.set_line_width(.5); c.stroke()
# harf gövdesi: derinlik, kontur, dolgu
for i in range(14, 0, -1):
    hepsi(c, i*.27, i*.42); c.set_source_rgba(.075+.012*(14-i)/14, .045, .10, 1); c.set_line_width(3.0); c.stroke_preserve(); c.fill()
hepsi(c); c.set_source_rgba(*r('2a0a14')); c.set_line_width(3.6); c.stroke()
hepsi(c); c.set_source_rgba(*r('8e1f16')); c.set_line_width(1.7); c.stroke()
hepsi(c); c.set_source(grad(5-37.5, 53-37.5, (0, 'fffbe2'), (.16, 'fff0a4'), (.24, 'ffd84a'), (.42, 'ffb12c'), (.58, 'ff7a1c'), (.74, 'ee4218'), (.9, 'b81c18'), (1, '8f1216'))); c.fill()
A = dizi(s)
# pah ışığı: dolgunun iç kenarından yükseklik haritası
m, cm = yuz(); hepsi(cm); cm.set_source_rgba(1, 1, 1, 1); cm.fill(); M = dizi(m)[..., 3]/255
d = np.minimum(cv2.distanceTransform((M > .5).astype(np.uint8), cv2.DIST_L2, 5), 9); d = cv2.GaussianBlur(d, (0, 0), 1.2)
gx, gy = cv2.Sobel(d, cv2.CV_32F, 1, 0, ksize=3)/8, cv2.Sobel(d, cv2.CV_32F, 0, 1, ksize=3)/8; L = (gx*.45+gy*.9)*M
A[..., :3] += (np.clip(L, 0, 1)*165+np.clip(L, -1, 0)*105)[..., None]*np.array([1, .93, .8])*(A[..., 3:4]/255)
y = np.mgrid[0:H*K, 0:W*K][0]/K-OY; par = np.exp(-((y+8.5+1.5*np.sin(np.mgrid[0:H*K, 0:W*K][1]/K*.06))/.9)**2)*M*(d > 3); A[..., :3] += par[..., None]*70
al = np.maximum(A[..., 3:4], 1); out = np.dstack([np.clip(np.minimum(A[..., :3], A[..., 3:4])*255/al, 0, 255), A[..., 3]]).astype(np.uint8)
Image.fromarray(out, 'RGBA').save(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../assets/hd/logo_hd.png'))
