"""v5.3 "hacim": a small 2.5D renderer for pre-rendered-style pixel art.

Shapes are drawn as 2D masks that are "inflated" into height fields (round
or chamfered bevels, cylinders across or along, spheres), stacked by depth,
lit by one light from the upper left front, darkened in the crevices
(ambient occlusion), then reduced to each material's colour ramp with a
light ordered dither, and finished with a selective outline: dark outside,
crisp ridge lines inside. Surface detail - wood grain, plates and rivets,
scratches, rust, moss - goes in as bump maps and colour overrides.

    s = Sahne(160, 48)
    s.parca(s.poligon([(0, 10), (150, 10), (140, 40), (10, 40)]),
            malzeme=RAMP['lacivert'], z0=0, egim=6, profil='kesit_y')
    img = s.ciz()                 # PIL RGBA, same size (+2 for the outline)

Everything happens at 1 game pixel = 1 pixel, so the result needs no
scaling and sits next to the rest of the art.
"""
import math

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage


def hexc(s):
    s = s.lstrip('#')
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def ramp(*hexes):
    return [hexc(h) for h in hexes]


# colour ramps, dark -> light (6-8 steps: enough for soft 16-bit shading)
RAMP = {
    'lacivert': ramp('0c1220', '17223a', '223454', '2f4a72', '3e6090', '5479ac', '7398c6', 'a2c0e2'),
    'kirmizi': ramp('2a0a0a', '4c1210', '761c16', 'a02a1e', 'c43c28', 'e05a3a', 'f08860'),
    'tahta': ramp('24140a', '3c2412', '5a381c', '7a5028', '9a6a36', 'b88648', 'd4a866'),
    'tahta_koyu': ramp('1a0e06', '2c1a0c', '442814', '5e3a1e', '784e2a', '94643a'),
    'celik': ramp('101318', '1e232c', '2e3540', '444d5a', '5e6876', '7c8696', 'a0aab8', 'd0d8e2'),
    'siyah_metal': ramp('08080a', '121216', '1c1c22', '2a2a32', '3a3a44', '50505c', '6c6c7a'),
    'kaucuk': ramp('0a0a0c', '141418', '1e1e24', '2a2a30', '36363e', '464650'),
    'cam': ramp('10283a', '1a4058', '2a6080', '4488a8', '70b4d0', 'a8dcf0', 'e8fbff'),
    'haki': ramp('141408', '22220e', '343418', '484824', '5e5e30', '76763e', '929250', 'b0b06a'),
    'kamuflaj': ramp('10140a', '1c2410', '2a3418', '3a4622', '4c5a2c', '607036', '788a44'),
    'pas': ramp('200c06', '3a160a', '5a2410', '7a3416', '9a481e', 'b8622a'),
    'kabuk': ramp('140a04', '22140a', '342012', '4a2e1a', '604024', '78542e', '926a3c'),
    'odun_ici': ramp('4a2c14', '6e4422', '946032', 'b47e44', 'cc9a5a', 'e0b676', 'f0d090'),
    'yosun': ramp('0c1a08', '14280c', '1e3c12', '2a521a', '386a22', '4a842c', '62a03a', '84bc52'),
    'yaprak': ramp('081408', '0e220e', '163416', '204a1e', '2c6228', '3a7c32', '4c983e', '68b450'),
    'saman': ramp('2a1c08', '44300e', '624818', '826222', 'a07e30', 'bc9a44', 'd6b85e', 'ecd486'),
    'bambu': ramp('2a2010', '443418', '604a22', '7e642e', '9c7e3c', 'b89a4e', 'd2b866', 'e8d48a'),
    'ten': ramp('3a1c10', '5c2e1a', '824428', 'a65e3a', 'c47c50', 'dc9c6e', 'f0c09a'),
    'sari': ramp('3a2804', '624406', '8c640a', 'b88a14', 'dcb024', 'f4d04a', 'fff08a'),
    'turuncu_isik': ramp('6a2a04', 'a8480a', 'e07818', 'ffa830', 'ffd060', 'fff0a8', 'ffffff'),
    'koyu_yesil_metal': ramp('0e140c', '182216', '243222', '32442e', '42583c', '566e4c', '6e8862', '90a882'),
}

ISIK = np.array([-0.55, -0.72, 0.72])
ISIK = ISIK / np.linalg.norm(ISIK)
YARIM = (ISIK + np.array([0, 0, 1.0]))
YARIM = YARIM / np.linalg.norm(YARIM)

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.47


class Parca:
    def __init__(self, maske, malzeme, z0, yuk, bump, parlak, renkler, kontur):
        self.maske = maske
        self.malzeme = malzeme
        self.z0 = z0
        self.yuk = yuk            # own height above z0 (for the normals)
        self.bump = bump
        self.parlak = parlak
        self.renkler = renkler    # [(mask, ramp)] colour overrides
        self.kontur = kontur


class Sahne:
    def __init__(self, w, h, ss=4):
        self.w, self.h = w, h
        self.ss = ss
        self.parcalar = []
        self.rng = np.random.default_rng(1)

    # --------------------------------------------------------- masks ---
    def _bos(self):
        return Image.new('L', (self.w * self.ss, self.h * self.ss), 0)

    def _maske(self, im):
        a = np.asarray(im.resize((self.w, self.h), Image.BOX), dtype=np.float32) / 255.0
        return a >= 0.5

    def poligon(self, pts):
        im = self._bos()
        ImageDraw.Draw(im).polygon([(x * self.ss, y * self.ss) for x, y in pts], fill=255)
        return self._maske(im)

    def elips(self, cx, cy, rx, ry):
        im = self._bos()
        s = self.ss
        ImageDraw.Draw(im).ellipse([(cx - rx) * s, (cy - ry) * s, (cx + rx) * s, (cy + ry) * s], fill=255)
        return self._maske(im)

    def kutu(self, x, y, w, h):
        m = np.zeros((self.h, self.w), bool)
        m[max(0, int(y)):max(0, int(y + h)), max(0, int(x)):max(0, int(x + w))] = True
        return m

    def cizgi(self, pts, kalin):
        im = self._bos()
        ImageDraw.Draw(im).line([(x * self.ss, y * self.ss) for x, y in pts], fill=255,
                                width=max(1, int(kalin * self.ss)), joint='curve')
        return self._maske(im)

    # ---------------------------------------------------- height fields ---
    def _yukseklik(self, m, egim, profil):
        if not m.any():
            return np.zeros(m.shape, np.float32)
        if profil == 'kesit_y':
            # curved top to bottom (a cylinder lying along x): per column
            h = np.zeros(m.shape, np.float32)
            for x in np.nonzero(m.any(axis=0))[0]:
                ys = np.nonzero(m[:, x])[0]
                y0, y1 = ys.min(), ys.max() + 1
                r = (y1 - y0) / 2.0
                yc = (y0 + y1) / 2.0
                yy = np.arange(y0, y1) + 0.5
                h[y0:y1, x] = np.sqrt(np.clip(r * r - (yy - yc) ** 2, 0, None)) * (egim / max(r, 1e-3))
            return h * m
        if profil == 'kesit_x':
            h = np.zeros(m.shape, np.float32)
            for y in np.nonzero(m.any(axis=1))[0]:
                xs = np.nonzero(m[y, :])[0]
                x0, x1 = xs.min(), xs.max() + 1
                r = (x1 - x0) / 2.0
                xc = (x0 + x1) / 2.0
                xx = np.arange(x0, x1) + 0.5
                h[y, x0:x1] = np.sqrt(np.clip(r * r - (xx - xc) ** 2, 0, None)) * (egim / max(r, 1e-3))
            return h * m
        d = ndimage.distance_transform_edt(m).astype(np.float32)
        if profil == 'kure':
            r = max(d.max(), 1.0)
            return np.sqrt(np.clip(1 - (1 - d / r) ** 2, 0, 1)) * egim * m
        b = max(egim, 0.5)
        if profil == 'pah':
            return np.minimum(d, b) * m
        if profil == 'duz':
            return np.zeros(m.shape, np.float32)
        # 'yuvarlak': rounded bevel
        t = np.clip(d / b, 0, 1)
        return (np.sqrt(np.clip(1 - (1 - t) ** 2, 0, 1)) * b) * m

    def parca(self, maske, malzeme, z0=0.0, egim=3.0, profil='yuvarlak', bump=None, parlak=0.0,
              renkler=None, kontur=True):
        yuk = self._yukseklik(maske, egim, profil)
        self.parcalar.append(Parca(maske, malzeme, z0, yuk, bump, parlak, renkler or [], kontur))
        return self.parcalar[-1]

    # ------------------------------------------------------- textures ---
    def gurultu(self, olcek=4.0, tohum=0):
        r = np.random.default_rng(tohum)
        g = r.standard_normal((self.h // max(1, int(olcek)) + 3, self.w // max(1, int(olcek)) + 3))
        g = ndimage.zoom(g, olcek, order=3)[:self.h, :self.w]
        g = (g - g.mean()) / (g.std() + 1e-6)
        out = np.zeros((self.h, self.w), np.float32)
        out[:g.shape[0], :g.shape[1]] = g
        return out

    def damar(self, yon='x', siklik=0.9, tohum=0, guc=0.5):
        """Wood grain: wavy stripes along x (or y)."""
        n = self.gurultu(6, tohum)
        yy, xx = np.mgrid[0:self.h, 0:self.w].astype(np.float32)
        if yon == 'x':
            return np.sin(yy * siklik + n * 2.2) * guc
        return np.sin(xx * siklik + n * 2.2) * guc

    def percinler(self, noktalar, r=1.0, guc=1.4):
        b = np.zeros((self.h, self.w), np.float32)
        yy, xx = np.mgrid[0:self.h, 0:self.w].astype(np.float32)
        for (cx, cy) in noktalar:
            d2 = (xx + 0.5 - cx) ** 2 + (yy + 0.5 - cy) ** 2
            b += np.clip(1 - d2 / (r * r * 2.2), 0, 1) * guc
        return b

    def oluk(self, pts, guc=-1.2, kalin=1):
        """A panel line / groove (negative bump along a line)."""
        m = self.cizgi(pts, kalin)
        return m.astype(np.float32) * guc

    # --------------------------------------------------------- render ---
    def ciz(self, kontur_renk=(10, 8, 16), ao=0.45, isik_guc=1.0):
        H = np.full((self.h, self.w), -1e9, np.float32)
        idx = np.full((self.h, self.w), -1, np.int32)
        for i, p in enumerate(self.parcalar):
            top = np.where(p.maske, p.z0 + p.yuk, -1e9)
            on = top > H
            H = np.where(on, top, H)
            idx = np.where(on, i, idx)
        dolu = idx >= 0
        # normals from each part's own height (+ bump)
        nx = np.zeros((self.h, self.w), np.float32)
        ny = np.zeros((self.h, self.w), np.float32)
        for i, p in enumerate(self.parcalar):
            alan = idx == i
            if not alan.any():
                continue
            yk = p.yuk.copy()
            if p.bump is not None:
                yk = yk + p.bump * p.maske
            gy, gx = np.gradient(yk)
            nx = np.where(alan, -gx, nx)
            ny = np.where(alan, -gy, ny)
        nz = np.ones_like(nx)
        ln = np.sqrt(nx * nx + ny * ny + nz * nz)
        nx, ny, nz = nx / ln, ny / ln, nz / ln
        dif = np.clip(nx * ISIK[0] + ny * ISIK[1] + nz * ISIK[2], 0, 1)
        spec = np.clip(nx * YARIM[0] + ny * YARIM[1] + nz * YARIM[2], 0, 1) ** 18
        # ambient occlusion: lower than what is around it
        Hd = np.where(dolu, H, np.where(dolu, H, H[dolu].min() if dolu.any() else 0))
        tepe = ndimage.maximum_filter(Hd, size=7)
        aoh = np.clip((tepe - Hd) / 10.0, 0, 1)
        out = np.zeros((self.h, self.w, 4), np.uint8)
        yy, xx = np.mgrid[0:self.h, 0:self.w]
        bay = BAYER[yy % 4, xx % 4]
        for i, p in enumerate(self.parcalar):
            alan = idx == i
            if not alan.any():
                continue
            v = 0.16 + 0.84 * dif * isik_guc
            v = v + spec * p.parlak
            v = v * (1.0 - ao * aoh)
            v = np.clip(v, 0, 1)
            for (rm, rr) in [(None, p.malzeme)] + list(p.renkler):
                bolge = alan if rm is None else (alan & rm)
                if not bolge.any():
                    continue
                n = len(rr)
                k = np.clip(np.round(v * (n - 1) + bay * 0.9), 0, n - 1).astype(int)
                pal = np.array(rr, np.uint8)
                c = pal[k]
                out[bolge, :3] = c[bolge]
                out[bolge, 3] = 255
        # inner ridge lines: where a higher different part covers a lower one
        for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
            sh = np.roll(np.roll(H, dy, 0), dx, 1)
            si = np.roll(np.roll(idx, dy, 0), dx, 1)
            alt = dolu & (si >= 0) & (si != idx) & (sh - H > 2.5)
            for i, p in enumerate(self.parcalar):
                if not p.kontur:
                    continue
                m = alt & (idx == i)
                if m.any():
                    out[m, :3] = np.array(p.malzeme[0], np.uint8)
        # outer outline
        img = Image.fromarray(out, 'RGBA')
        big = Image.new('RGBA', (self.w + 2, self.h + 2), (0, 0, 0, 0))
        big.paste(img, (1, 1))
        a = np.asarray(big)[:, :, 3] > 0
        kenar = ndimage.binary_dilation(a, structure=np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]])) & ~a
        arr = np.asarray(big).copy()
        arr[kenar] = list(kontur_renk) + [255]
        return Image.fromarray(arr, 'RGBA')


def onizle(im, yol, olcek=4, zemin=(58, 88, 76)):
    bg = Image.new('RGBA', im.size, zemin + (255,))
    bg.alpha_composite(im)
    bg.resize((im.width * olcek, im.height * olcek), Image.NEAREST).save(yol)
