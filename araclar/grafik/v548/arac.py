"""v5.49: geçiş sinematiğinin yeni araç çizimleri (kullanıcının 4 kareli sayfaları, siyah zemin, sağa bakar).

  kaynak/arac_kamyon.png  zeytin yeşili 6 tekerlekli kamyon (açık kasa), altında ince gri zemin çizgisi (silinir)
  kaynak/arac_heli.png    nakliye helikopteri, kapıdan sarkan ip (silinir: ip kodda çizilir, _ip katmanı)
  kaynak/arac_tekne.png   saldırı botu + köpük (4 asker + makineli tüfekçi çizimin parçası, mürettebat olarak kalır)
  kaynak/arac_mekik.png   uzay mekiği, titreyen motor alevi

Adımlar: siyah zemin kenardan taşırılarak (flood fill) şeffaflaştırılır (araç içindeki koyu çizgiler korunur) -> kareler
çapaya göre hizalanır (kamyon: kasa arka kenarı + tekerlek altı; tekne: sol kenar + üst; mekik: burun + üst; heli: gövde
SAD ilintisi) -> hepsi AYNI genişlikte ortak tuvale konur -> alan ortalaması (cv2.INTER_AREA, önceden çarpılmış alfa)
-> assets/gecis/*3.png (oyunda nearest filtre). 4 kare yan yana, hücre boyutu sabit.

Ön katmanlar (komandonun ÖNÜNDE çizilir; ana sayfayla aynı hücre boyutu, aynı kare sayısı, hizalı):
  kamyon3_on.png  kasanın yan paneli (korkuluk + tahtalar), kareden kareye kasa sıçramasını izler
  tekne3_on.png   teknenin gövde / küpeşte şeridi (güverte çizgisinin altı)

Çalıştır: python3 arac.py   (ölçümler stdout'a: AYARLAR_V549 bu sayılardan türer;
ARAC_ONIZLEME=klasör ile kontrol görüntüleri yazılır)
"""
import os
import numpy as np
import cv2
from PIL import Image
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
KAYNAK = os.path.join(HERE, "kaynak")
OUT = os.path.abspath(os.path.join(HERE, "..", "..", "..", "assets", "gecis"))
ONIZ = os.environ.get("ARAC_ONIZLEME", "")

N = 4
ESIK = 14
OLCEK = {"kamyon": 0.28, "heli": 0.17, "tekne": 0.36, "mekik": 0.25}   # çıkış / kaynak
PAD = 2

# kamyon yan paneli (kare 0, kasa arka kenarına / tekerlek altına göre kaynak px)
PANEL_DX0, PANEL_DX1 = 4, 242
PANEL_UST, PANEL_ALT = 172, 94          # tekerlek altından yukarı
# tekne güverte şeridi (kare 0 hücre koordinatı, kaynak px)
LIP_X0, LIP_X1 = 85, 330
LIP_Y0, LIP_Y1 = 366, 358
GOVDE_ALT = 400


def yukle(ad):
    rgb = np.array(Image.open(os.path.join(KAYNAK, "arac_%s.png" % ad)).convert("RGB"))
    cw = rgb.shape[1] // N
    kare = []
    for k in range(N):
        c = rgb[:, k * cw:(k + 1) * cw].copy()
        lab, _ = ndi.label(c.max(axis=2) <= ESIK)
        kenar = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
        a = (~np.isin(lab, list(kenar))).astype(np.uint8) * 255
        kare.append(np.dstack([c, a]))
    return kare


def bbox(f):
    ys, xs = np.where(f[..., 3] > 0)
    return xs.min(), ys.min(), xs.max(), ys.max()


def zemin_cizgisi_sil(kare):
    """Kamyon: tekerlek altındaki ince çizgiyi siler, her karenin tekerlek-altı satırını döndürür."""
    alt = []
    for f in kare:
        x0, y0, x1, y1 = bbox(f)
        sayi = (f[..., 3] > 0).sum(axis=1)
        y = y1
        while sayi[y] > 0.8 * (x1 - x0 + 1):
            y -= 1
        while sayi[y] == 0:
            y -= 1
        f[y + 1:, :, 3] = 0
        alt.append(int(y))
    return alt


def ip_sil(kare):
    """Heli: kapıdan sarkan ip. Eşiğin altı şeffaf, kapı içi Telea boyama."""
    for f in kare:
        r, g, b = [f[..., i].astype(int) for i in range(3)]
        tan = (r > 95) & (r - b > 45) & (r >= g) & (g > b) & (f[..., 3] > 0)
        ys, xs = np.where(tan)
        ip_x = int(np.median(xs[ys > ys.max() - 40]))
        bant = np.zeros_like(tan)
        bant[:, ip_x - 14:ip_x + 15] = True
        ip = ndi.binary_dilation(tan & bant, iterations=1) & bant
        govde = (f[..., 3] > 0) & ~ndi.binary_dilation(tan & bant, iterations=3) & bant
        esik = np.where(govde.any(axis=1))[0].max()
        alt_ip = ip.copy()
        alt_ip[:esik + 1] = False
        f[alt_ip] = 0
        ic = (ip & ~alt_ip).astype(np.uint8) * 255
        f[..., :3] = cv2.inpaint(np.ascontiguousarray(f[..., :3]), ic, 3, cv2.INPAINT_TELEA)


def kayma(a, b, kutu, ara=14):
    """a[kutu] ~ b[kutu + (dx,dy)] en iyi (dx, dy) (gri SAD)."""
    x0, y0, x1, y1 = kutu
    pw = ((ara, ara), (ara, ara), (0, 0))
    a, b = np.pad(a, pw), np.pad(b, pw)
    x0, y0, x1, y1 = x0 + ara, y0 + ara, x1 + ara, y1 + ara
    ga = a[y0:y1, x0:x1, :3].astype(np.float32).mean(axis=2)
    en = (1e18, 0, 0)
    for dy in range(-ara, ara + 1):
        for dx in range(-ara, ara + 1):
            gb = b[y0 + dy:y1 + dy, x0 + dx:x1 + dx, :3].astype(np.float32).mean(axis=2)
            sd = np.abs(ga - gb).mean()
            if sd < en[0]:
                en = (sd, dx, dy)
    return en[1], en[2]


class Sayfa:
    """Hizalı tuval: ofs = her karenin tuvaldeki sol-üst yeri (kaynak px)."""

    def __init__(self, ad, kare, ofs):
        self.ad, self.s = ad, OLCEK[ad]
        self.kare, self.ofs = kare, list(ofs)
        x0 = min(bbox(f)[0] + o[0] for f, o in zip(kare, ofs))
        y0 = min(bbox(f)[1] + o[1] for f, o in zip(kare, ofs))
        x1 = max(bbox(f)[2] + o[0] for f, o in zip(kare, ofs)) + 1
        y1 = max(bbox(f)[3] + o[1] for f, o in zip(kare, ofs)) + 1
        s = self.s
        self.W2 = int(np.ceil((x1 - x0) * s)) + 2 * PAD
        self.H2 = int(np.ceil((y1 - y0) * s)) + 2 * PAD
        self.W, self.H = int(round(self.W2 / s)), int(round(self.H2 / s))
        pp = int(round(PAD / s))
        self.sh = (-x0 + pp, -y0 + pp)
        self.tuval = []
        for f, o in zip(kare, ofs):
            t = np.zeros((self.H, self.W, 4), np.uint8)
            ox, oy = o[0] + self.sh[0], o[1] + self.sh[1]
            fh, fw = f.shape[:2]
            sx0, sy0 = max(0, -ox), max(0, -oy)
            dx0, dy0 = max(0, ox), max(0, oy)
            cw, ch = min(fw - sx0, self.W - dx0), min(fh - sy0, self.H - dy0)
            t[dy0:dy0 + ch, dx0:dx0 + cw] = f[sy0:sy0 + ch, sx0:sx0 + cw]
            self.tuval.append(t)

    def kucult(self, t):
        a = t[..., 3:4].astype(np.float32) / 255.0
        pre = np.concatenate([t[..., :3].astype(np.float32) * a, a * 255.0], axis=2)
        k = cv2.resize(pre, (self.W2, self.H2), interpolation=cv2.INTER_AREA)
        al = k[..., 3:4]
        rgb = np.where(al > 0.5, k[..., :3] / np.maximum(al / 255.0, 1e-4), 0.0)
        return np.clip(np.round(np.concatenate([np.clip(rgb, 0, 255), al], axis=2)), 0, 255).astype(np.uint8)

    def kaydet(self, adi, tuvaller=None):
        tl = tuvaller if tuvaller is not None else self.tuval
        im = Image.new("RGBA", (self.W2 * N, self.H2), (0, 0, 0, 0))
        for k, t in enumerate(tl):
            im.paste(Image.fromarray(self.kucult(t), "RGBA"), (k * self.W2, 0))
        im.save(os.path.join(OUT, adi))
        if ONIZ:
            bg = Image.new("RGBA", im.size, (255, 0, 255, 255))
            bg.alpha_composite(im)
            bg.resize((im.width * 3, im.height * 3), Image.NEAREST).save(os.path.join(ONIZ, adi))

    def tv(self, x, y, k=0):
        """Kare-k kaynak hücre koordinatı -> tuval koordinatı."""
        return x + self.ofs[k][0] + self.sh[0], y + self.ofs[k][1] + self.sh[1]

    def rel(self, x, y, k=0):
        """Kare-k kaynak hücre koordinatı -> çıkış hücresinin MERKEZİNE göre px."""
        tx, ty = self.tv(x, y, k)
        return round(tx * self.s - self.W2 / 2.0, 1), round(ty * self.s - self.H2 / 2.0, 1)


def kutu_katman(sf, kutular):
    out = []
    for t, (x0, y0, x1, y1) in zip(sf.tuval, kutular):
        o = np.zeros_like(t)
        o[y0:y1, x0:x1] = t[y0:y1, x0:x1]
        out.append(o)
    return out


def kamyon():
    kare = yukle("kamyon")
    alt = zemin_cizgisi_sil(kare)
    ofs = [(-bbox(f)[0], -a) for f, a in zip(kare, alt)]
    sf = Sayfa("kamyon", kare, ofs)
    x0 = bbox(kare[0])[0]
    tx0, ty0 = sf.tv(x0 + PANEL_DX0, alt[0] - PANEL_UST)
    tx1, ty1 = sf.tv(x0 + PANEL_DX1, alt[0] - PANEL_ALT)
    kutular = [(tx0, ty0, tx1, ty1)]
    for k in range(1, N):
        dx, dy = kayma(sf.tuval[0], sf.tuval[k], (tx0 + 6, ty0 + 4, tx1 - 6, ty1 - 4), 20)
        kutular.append((tx0 + dx, ty0 + dy, tx1 + dx, ty1 + dy))
    # tahtaların arası siyah çizimde şeffaf kalmış: panel içinde satırın ilk ve son opak pikseli arasını koyu doldur
    for t, (a0, b0, a1, b1) in zip(sf.tuval, kutular):
        for y in range(b0, b1):
            op = np.where(t[y, a0:a1, 3] > 0)[0]
            if len(op) > 1:
                seg = t[y, a0 + op[0]:a0 + op[-1] + 1]
                seg[seg[:, 3] == 0] = (10, 13, 9, 255)
    sf.kaydet("kamyon3.png")
    sf.kaydet("kamyon3_on.png", kutu_katman(sf, kutular))
    print("kamyon hücre %dx%d (kaynak tuval %dx%d, ölçek %.2f)" % (sf.W2, sf.H2, sf.W, sf.H, sf.s))
    print("  tekerlek altı (zemin) y=%.1f  arka kenar x=%.1f  panel üst y=%.1f alt y=%.1f  sağ x=%.1f"
          % (sf.rel(0, alt[0])[1], sf.rel(x0, 0)[0], sf.rel(0, alt[0] - PANEL_UST)[1],
             sf.rel(0, alt[0] - PANEL_ALT)[1], sf.rel(x0 + PANEL_DX1, 0)[0]))
    print("  kasa panel kutuları (tuval):", kutular)


def tekne():
    kare = yukle("tekne")
    ofs = [(-bbox(f)[0], -bbox(f)[1]) for f in kare]
    sf = Sayfa("tekne", kare, ofs)
    sf.kaydet("tekne3.png")
    x0 = bbox(kare[0])[0]
    out = []
    for k in range(N):
        o = np.zeros_like(sf.tuval[k])
        for xs in range(LIP_X0, LIP_X1):
            yl = LIP_Y0 + (LIP_Y1 - LIP_Y0) * (xs - LIP_X0) / float(LIP_X1 - LIP_X0)
            xt, ya = sf.tv(xs, int(yl), k)
            yb = sf.tv(0, GOVDE_ALT, k)[1]
            o[ya:yb, xt] = sf.tuval[k][ya:yb, xt]
        out.append(o)
    sf.kaydet("tekne3_on.png", out)
    print("tekne hücre %dx%d (kaynak tuval %dx%d)" % (sf.W2, sf.H2, sf.W, sf.H))
    print("  güverte çizgisi sol=%s baş=%s  gövde altı y=%.1f  sol x=%.1f  şerit x %.1f..%.1f"
          % (sf.rel(LIP_X0, LIP_Y0), sf.rel(LIP_X1, LIP_Y1), sf.rel(0, GOVDE_ALT)[1], sf.rel(x0, 0)[0],
             sf.rel(LIP_X0, 0)[0], sf.rel(LIP_X1, 0)[0]))


def heli():
    kare = yukle("heli")
    ip_sil(kare)
    kutu = (60, 290, 500, 420)
    ofs = [(0, 0)]
    for k in range(1, N):
        dx, dy = kayma(kare[0], kare[k], kutu, 14)
        ofs.append((-dx, -dy))
    sf = Sayfa("heli", kare, ofs)
    sf.kaydet("helikopter3.png")
    print("heli hücre %dx%d" % (sf.W2, sf.H2))
    print("  kapı eşiği (kare0 x=328,y=397) merkeze göre:", sf.rel(328, 397), " tekerlek altı y:", sf.rel(0, 428)[1], "ofs", ofs)


def mekik():
    kare = yukle("mekik")
    ofs = [(-bbox(f)[2], -bbox(f)[1]) for f in kare]
    sf = Sayfa("mekik", kare, ofs)
    sf.kaydet("mekik3.png")
    x1, y1 = bbox(kare[0])[2], bbox(kare[0])[3]
    print("mekik hücre %dx%d" % (sf.W2, sf.H2))
    print("  burun x=%.1f alt y=%.1f ; motor ~ %s" % (sf.rel(x1, 0)[0], sf.rel(0, y1)[1], sf.rel(x1 - 360, y1 - 140)))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    if ONIZ:
        os.makedirs(ONIZ, exist_ok=True)
    kamyon()
    tekne()
    heli()
    mekik()
