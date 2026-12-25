"""Kahraman parçalarını boyayan küçük fırça takımı: cairo yolları, şişirilmiş yüzeyden üç ton ışık (ışık sol üstte), kalın koyu dış çizgi.
Renkler komando çiziminin kendi paletidir (kızıl kumaş, açık gri zırh, koyu kumaş, mavi vizör): kahraman.gdshaderinc parçayı da
karakterle birlikte boyar."""
import cairocffi as cairo, cv2, numpy as np
from scipy import ndimage as nd
KUMAS = [(38, 4, 9), (112, 12, 18), (196, 30, 32), (238, 78, 68)]
KIZIL = [(58, 6, 10), (150, 14, 18), (226, 28, 30), (255, 118, 104)]
CELIK = [(52, 47, 54), (112, 106, 113), (176, 170, 176), (244, 241, 246)]
KOYU = [(14, 12, 16), (36, 33, 39), (62, 58, 66), (112, 107, 118)]
DERI = [(34, 18, 14), (78, 46, 34), (128, 82, 60), (186, 136, 104)]
CIZGI = (16, 9, 13)
ISIK = np.array([-.50, -.66, .56])
SS = 3                     # yumuşatma: çizim bu kadar büyük yapılıp küçültülür


def yol(p, kapali=True):
    """Noktalardan yumuşak yol; üçüncü alanı olan nokta köşedir."""
    n = len(p)
    q = [np.array(a[:2], float) for a in p]
    kose = [len(a) > 2 for a in p]
    o = []
    for i in range(n if kapali else n-1):
        a, b = q[i], q[(i+1) % n]
        a0 = a if kose[i] or (not kapali and i == 0) else q[i-1]
        b1 = b if kose[(i+1) % n] or (not kapali and i == n-2) else q[(i+2) % n]
        t = np.linspace(0, 1, 14, endpoint=False)[:, None]
        m0, m1 = ((b-a0)/2 if not kose[i] and (kapali or i) else (b-a)*.6), ((b1-a)/2 if not kose[(i+1) % n] and (kapali or i < n-2) else (b-a)*.6)
        o.append((2*t**3-3*t**2+1)*a+(t**3-2*t**2+t)*m0+(-2*t**3+3*t**2)*b+(t**3-t**2)*m1)
    return np.vstack(o+([] if kapali else [q[-1][None]]))


class Tuval:
    def __init__(s, x0, y0, x1, y1, S=100):
        s.x0, s.y0, s.S, s.k = x0, y0, S, S*SS
        s.w, s.h = int(np.ceil((x1-x0)*S)), int(np.ceil((y1-y0)*S))
        s.W, s.H = s.w*SS, s.h*SS
        s.c, s.a = np.zeros((s.H, s.W, 3), np.float32), np.zeros((s.H, s.W), np.float32)
        s.rng = np.random.default_rng(7)

    def maske(s, p, kalin=0., kapali=True, sivri=False):
        """Dolu alan (kalin=0) ya da çizgi (birim kalınlık); sivri: iki uca doğru incelir."""
        q = (yol(p, kapali)-[s.x0, s.y0])*s.k
        im = cairo.ImageSurface(cairo.FORMAT_A8, s.W, s.H)
        c = cairo.Context(im)
        if sivri:
            u = np.linspace(0, 1, len(q))
            kal = kalin*s.k*np.clip(np.sin(np.pi*np.clip(u*.92+.06, 0, 1)), 0, 1)**.7
            t = np.gradient(q, axis=0)
            t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-6)
            nr = np.stack([-t[:, 1], t[:, 0]], 1)*kal[:, None]/2
            q = np.vstack([q+nr, (q-nr)[::-1]])
            kalin = 0
        c.move_to(*q[0])
        for a in q[1:]:
            c.line_to(*a)
        if kapali or sivri:
            c.close_path()
        if kalin:
            c.set_line_width(kalin*s.k)
            c.set_line_join(cairo.LINE_JOIN_ROUND)
            c.set_line_cap(cairo.LINE_CAP_ROUND)
            c.stroke()
        else:
            c.fill()
        return np.frombuffer(im.get_data(), np.uint8).reshape(s.H, im.get_stride())[:, :s.W].astype(np.float32)/255

    def yuvarlak(s, x, y, rx, ry=None, n=28):
        ry = ry or rx
        return [(x+rx*np.cos(i*2*np.pi/n), y+ry*np.sin(i*2*np.pi/n)) for i in range(n)]

    def sur(s, m, renk, guc=1.):
        """Maskeyi düz renkle (ya da resimle) üste sürer."""
        m = m*guc
        a = m+s.a*(1-m)
        s.c = (s.c*(s.a*(1-m))[..., None]+np.asarray(renk, np.float32)*m[..., None])/np.maximum(a, 1e-4)[..., None]
        s.a = a

    def cizgi(s, p, kalin=.05, renk=CIZGI, guc=1., kapali=False, sivri=True, icinde=None, yumusak=0.):
        m = s.maske(p, kalin, kapali, sivri and not kapali)
        if yumusak:
            m = cv2.GaussianBlur(m, (0, 0), yumusak*s.k)
        s.sur(m if icinde is None else m*icinde, renk, guc)

    def sekil(s, p, ton, sis=.45, dis=.075, kivrim=(), sert=.5, parlak=.0, doku=.05, m=None):
        """Şişkin yüzey: ton (koyudan açığa dört renk), sis: kenar yuvarlaklığı (birim), kivrim: (yol, kalınlık, yükseklik) kumaş kıvrımları."""
        m = s.maske(p) if m is None else m
        f = 3 if SS > 2 else 2
        mk = cv2.resize(m, (s.W//f, s.H//f), interpolation=cv2.INTER_AREA)
        r = sis*s.k/f
        d = np.clip(nd.distance_transform_edt(mk > .5)/r, 0, 1)
        z = np.sqrt(np.maximum(1-(1-d)**2, 0))*r*.9
        for y, kal, yuk in kivrim:
            e = cv2.resize(s.maske(y, kal, False, True), (s.W//f, s.H//f), interpolation=cv2.INTER_AREA)
            z += cv2.GaussianBlur(e, (0, 0), kal*s.k/f*.35)*yuk*s.k/f
        z = cv2.GaussianBlur(z.astype(np.float32), (0, 0), .035*s.k/f)
        gy, gx = np.gradient(z)
        n = np.sqrt(gx*gx+gy*gy+1)
        l = (-gx*ISIK[0]-gy*ISIK[1]+ISIK[2])/n
        g = cv2.GaussianBlur(s.rng.standard_normal(l.shape).astype(np.float32), (0, 0), .03*s.k/f)
        l = l+g/max(g.std(), 1e-6)*doku*.35
        l = cv2.resize(l.astype(np.float32), (s.W, s.H), interpolation=cv2.INTER_LINEAR)
        T = np.float32(ton)
        g = .16*(1-sert)+.035
        adim = lambda e: np.clip((l-e+g)/(2*g), 0, 1)[..., None]
        renk = T[0]+(T[1]-T[0])*adim(.12)+(T[2]-T[1])*adim(.45)+(T[3]-T[2])*adim(.90)*.8
        renk += (np.clip((l-.45)*42, -18, 16))[..., None]
        if parlak:
            renk += (np.clip((l-.965)/.03, 0, 1)*parlak*255)[..., None]
        if dis:
            s.sur(np.clip(cv2.GaussianBlur(cv2.dilate(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (int(dis*s.k)*2+1,)*2)), (0, 0), .8), 0, 1), CIZGI)
        s.sur(m, renk.clip(0, 255))
        return m

    def isilti(s, p, renk, kalin=0., yay=.12, guc=.8, kapali=True):
        """Parlayan alan: çevresine yayılan ışık, içi açık."""
        m = s.maske(p, kalin, kapali)
        s.sur(np.clip(cv2.GaussianBlur(m, (0, 0), yay*s.k)*1.5, 0, 1), renk, guc)
        s.sur(m, renk)
        s.sur(cv2.GaussianBlur(cv2.erode(m, np.ones((3, 3)), iterations=max(1, int(yay*s.k*.12))), (0, 0), .02*s.k), np.minimum(255, np.array(renk)*.35+175), .9)

    def bitir(s):
        """BGRA resim (düz alfa)."""
        a = cv2.resize(s.a, (s.w, s.h), interpolation=cv2.INTER_AREA)
        c = cv2.resize(s.c*s.a[..., None], (s.w, s.h), interpolation=cv2.INTER_AREA)/np.maximum(a, 1e-3)[..., None]
        return np.dstack([c[..., ::-1], a*255]).clip(0, 255).round().astype(np.uint8)
