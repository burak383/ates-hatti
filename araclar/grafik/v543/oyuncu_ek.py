"""v5.43: KOMANDO (Mavi, pg_*) icin kullanicinin ek hareket sayfasi (kaynak/oyuncu_ek_hareketler.png, 1774x887,
siyah zemin) oyuna kazinir. Sol buyuk referans figur ve satirlari ayiran gri cizgiler atilir.
  satir 1  ziplama / takla 8   -> pg_takla_0..7  (0 comelme, 1 siçrama + toz, 2 yukselis, 3-5 takla, 6 dusus, 7 inis + toz)
  satir 2  yatarak ates 4      -> pg_yatis_0..3  (1: namlu alevi SILINIR, oyunun kendi NamluAlevi'si var)
  satir 3  capraz yukari kosu 8 -> pg_kos8_u_0..7
  satir 4  dik yukari nisan 4  -> pg_yukari_0..3 (0..2 silah kalkiyor, 3 dik)
  satir 5  merdiven 6          -> pg_tirman_0..5 (kaynaktaki merdiven SILINIR: bolumun kendi merdiveni var)
Anahtarlar assets/v57/sprite/ + capalar.json'a yazilir; eski pg_* kareler yerinde kalir (OyuncuGorunum.ESKI_OYUNCU_EK).

Yontem (v5.43 / v5.42 ortak.py): siyah zemine gore on plan maskesi, satir / sutun bosluklardan; ortak olcek =
dik yukari nisan karesinde miğfer tepesi -> ayak tabani = ayakta karenin boyu (pg_08: 46 px); alan ortalamasi ile
kucultme (5x5 faz aramasi); sonra MEVCUT pg paletine (21 renk) oturtma: boylece Kamuflaj / Mor palet gorunumleri
(silah_boya.gdshader, game/gorunum.gd PALETLER tam renk eslemesi) yeni karelerde de calisir. Capa: yer
karelerinde ayak tabani = capanin 18 px alti (AYAK); yatay / havadaki kareler icin satirin kutle merkezi eski
karelerin ortalama kutle merkeziyle ayni (eski kare = ayni konum, ayni hasar kutusu).
Namlu ucu olcumleri --namlu ile yazdirilir (oyun/oyuncu/tabanca.gd KOMANDO_NAMLU).

    python3 oyuncu_ek.py                 # PNG'leri + capalar.json'u yazar
    python3 oyuncu_ek.py --kontak DIZIN  # eski <-> yeni kontak sayfasi
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

AD = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AD, "..", "v542"))
import ortak  # noqa: E402

KOK = os.path.abspath(os.path.join(AD, "..", "..", ".."))
KAY = os.path.join(AD, "kaynak", "oyuncu_ek_hareketler.png")
UST = os.path.join(KOK, "assets/v57/sprite")
AYAK = 18.0
AYAK_BOY = 46.0           # pg_08 (ayakta, silah ileri): miğfer tepesi -> ayak tabani

SATIR_KARE = [8, 4, 8, 4, 6]
ADLAR = ["pg_takla_%d", "pg_yatis_%d", "pg_kos8_u_%d", "pg_yukari_%d", "pg_tirman_%d"]


def doyum(rgb):
    mx, mn = rgb.max(-1), rgb.min(-1)
    return (mx - mn) / np.maximum(mx, 1)


def kaynak():
    a = np.array(Image.open(KAY).convert("RGB")).astype(np.float64)
    m = ortak.maske_yap(a, esik=24, min_alan=30)
    m[:, :235] = False                     # sol referans figur + dikey cizgi
    for y in range(m.shape[0]):
        if m[y].sum() > 1400:              # satir ayiran ince gri cizgiler
            m[y] = False
    sat = ortak.dilimle(m, [[1] * n for n in SATIR_KARE], bosluk_s=6, bosluk_c=30)
    return a, m, sat


def hucre(a, m, sat, r, i, pay=4):
    y0, y1, h = sat[r]
    c0, c1 = h[i]
    ya, yb, xa, xb = y0 - pay, y1 + pay + 1, c0 - pay, c1 + pay + 1
    mm = m[ya:yb, xa:xb].copy()
    mm[:, :c0 - xa] = False
    mm[:, c1 - xa + 1:] = False
    return a[ya:yb, xa:xb], (mm if r == 4 else ndimage.binary_fill_holes(mm)), (xa, ya)


def pg_palet():
    cols = set()
    for f in os.listdir(UST):
        if f.startswith("pg_") and f.endswith(".png") and not f.startswith(("pg_takla", "pg_yatis", "pg_kos8", "pg_yukari", "pg_tirman")):
            ar = np.array(Image.open(os.path.join(UST, f)).convert("RGBA"))
            cols.update(tuple(int(v) for v in c) for c in np.unique(ar[ar[:, :, 3] > 0][:, :3], axis=0))
    return sorted(cols)


def temizle(rgb, m, r, i):
    """Merdiven (satir 5) ve namlu alevi (satir 2, kare 1) silinir."""
    m = m.copy()
    s = doyum(rgb)
    lum = rgb.mean(-1)
    gri = (s < 0.2) & m
    if r == 4:
        # merdiven: acik gri ray + basamak. Koyu gri (govde / kemer) kalir. Raylar sabit sutunlardir:
        # sutun profili tam boyda dolu olanlar. Sag yari (eller ray uzerinde) dikkatle: yalniz acik gri.
        gl = gri & (lum > 35)
        prof = (gri & (lum > 90)).sum(0)
        cols = np.where(prof > 0.25 * prof.max())[0]
        sol0, sag1 = cols.min(), cols.max()
        kume, n = ndimage.label(prof > 0.25 * prof.max())
        sol1 = np.where(kume == 1)[0].max()
        sag0 = np.where(kume == n)[0].min()
        bant = np.zeros_like(m)
        bant[:, sol0 - 8:sol1 + 9] = True
        bant[:, sag0 - 8:sag1 + 9] = True
        m &= ~(gl & bant)
        gap = np.zeros_like(m)
        gap[:, sol1 + 9:sag0 - 8] = True
        fr = (gl & gap).sum(1) / float(max(1, sag0 - sol1 - 17))
        sat_r = np.where(fr > 0.45)[0]
        rows = np.zeros(m.shape[0], bool)
        for y in sat_r:
            rows[max(0, y - 1):y + 2] = True
        m &= ~(gl & gap & rows[:, None])
    if r == 1 and i == 1:
        gr = gri & (lum > 60)
        gy, gx = np.nonzero(gr)
        uc = gx.max()
        m[:, uc + 2:] = False                # namlu ucunun otesi = alev
    if r == 4:
        m = ndimage.binary_fill_holes(ndimage.binary_opening(m, structure=np.ones((2, 2))))
    return ortak_kucuk(m)


def ortak_kucuk(m):
    lab, n = ndimage.label(m, structure=np.ones((3, 3)))
    if n > 1:
        alan = ndimage.sum(m, lab, range(1, n + 1))
        for k, ar in enumerate(alan, 1):
            if ar < 25:
                m[lab == k] = False
    return m


def govde_maske(rgb, m):
    """Toz / duman (dusuk doygunluk, ayri parca) harici gövde: doygun (mavi / kirmizi) piksellerin bagli parcalari
    + ona degen gri parcalar (silah, kemer)."""
    s = doyum(rgb)
    lab, n = ndimage.label(m, structure=np.ones((3, 3)))
    out = np.zeros_like(m)
    for k in range(1, n + 1):
        kk = lab == k
        if (s[kk] > 0.35).sum() >= 40:
            out |= kk
    return out


def olc(m):
    ys, xs = np.nonzero(m)
    return ys.min(), ys.max() + 1, xs.min(), xs.max() + 1


def ref_merkez(oneklem, adlar):
    """Eski karelerin kutle merkezinin capaya gore ortalamasi (cikis px)."""
    cap = json.load(open(os.path.join(UST, "capalar.json")))
    atlas = json.load(open(os.path.join(KOK, "assets/sprites.json")))
    at = np.array(Image.open(os.path.join(KOK, "assets/sprites.png")).convert("RGBA"))
    off = []
    for ad in adlar:
        if ad in cap and os.path.exists(os.path.join(UST, ad + ".png")):
            ar = np.array(Image.open(os.path.join(UST, ad + ".png")).convert("RGBA"))
            ox, oy = cap[ad]
        else:
            x, y, w, h, ox, oy = atlas[ad]
            ar = at[y:y + h, x:x + w]
        ys, xs = np.nonzero(ar[:, :, 3] > 0)
        off.append((xs.mean() - ox, ys.mean() - oy))
    return np.mean(off, 0)


def ham_kareler():
    a, m, sat = kaynak()
    kar = {}
    for r, n in enumerate(SATIR_KARE):
        for i in range(n):
            rgb, mm, org = hucre(a, m, sat, r, i)
            mm = temizle(rgb, mm, r, i)
            gv = govde_maske(rgb, mm)
            kar[(r, i)] = (rgb, mm, gv)
    return kar


def olcek_bul(kar):
    rgb, mm, gv = kar[(3, 0)]
    s = doyum(rgb)
    ys = np.nonzero(((s > 0.35) & gv).any(1))[0]
    ust = ys.min()
    alt = olc(gv)[1]
    return AYAK_BOY / float(alt - ust)


def hedef_merkez():
    """Satir basina eski karelerin ortalama kutle merkezi (cikis px, capaya gore)."""
    kosu = ["pg_kos_u_%d_0" % i for i in range(0, 40, 4)]
    return {
        0: ref_merkez(None, ["pg_zipla_f_%d_0" % i for i in range(5)]),
        1: ref_merkez(None, ["pg_16_0", "pg_17_0"]),
        2: ref_merkez(None, kosu),
        3: ref_merkez(None, ["pg_18_0", "pg_19_0"]),
        4: ref_merkez(None, ["pg_merdiven_%d_0" % i for i in range(4)]),
    }


def uret():
    kar = ham_kareler()
    olcek = olcek_bul(kar)
    hed = hedef_merkez()
    pal = pg_palet()
    out = {}
    # satir bazinda sabit kayma: kaynak merkez - K = capa (K = kaynak merkezlerinin ortalamasi - hedef / olcek)
    for r, n in enumerate(SATIR_KARE):
        cs = []
        for i in range(n):
            rgb, mm, gv = kar[(r, i)]
            ys, xs = np.nonzero(gv)
            cs.append((xs.mean(), ys.mean()))
        cs = np.array(cs)
        ort = cs.mean(0)
        K = hed[r] / olcek                 # kutle merkezi - capa (kaynak px): her karede sabit
        alt = [olc(kar[(r, i)][2])[1] for i in range(n)]
        zemin = float(np.median(sorted(alt)[-max(2, n // 2):]))
        for i in range(n):
            rgb, mm, gv = kar[(r, i)]
            ax = cs[i][0] - K[0]
            if r in (0,) and i in (0, 7):
                ay = olc(gv)[1] - AYAK / olcek
            elif r in (2, 3, 1):
                ay = (zemin if r != 3 else olc(gv)[1]) - AYAK / olcek
            else:
                ay = cs[i][1] - K[1]
            en, es = None, -1
            for dx in np.linspace(-0.5 / olcek, 0.5 / olcek, 5):
                for dy in np.linspace(-0.5 / olcek, 0.5 / olcek, 5):
                    k, cp = ortak.kucult(rgb, mm, (ax + dx, ay + dy), olcek)
                    sk = ortak.keskinlik(k)
                    if sk > es:
                        en, es = (k, cp), sk
            k, cp = en
            k = ortak.palete_oturt(k, pal)
            op = k[:, :, 3] > 0
            ys, xs = np.where(op.any(1))[0], np.where(op.any(0))[0]
            k = k[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1].copy()
            out[ADLAR[r] % i] = (k, (cp[0] - xs[0], cp[1] - ys[0]))
    return out, olcek


def namlu_olc(k, cp, yon):
    """Silahin (gri, dusuk doygunluk) nisan yonundeki en uc noktasi + 2 px; ayaga gore (sagi bakarken)."""
    rgb = k[:, :, :3].astype(float)
    op = k[:, :, 3] > 0
    gri = op & (doyum(rgb) < 0.2) & (rgb.mean(-1) > 50)
    ys, xs = np.nonzero(gri)
    p = xs * yon[0] + ys * yon[1]
    j = np.argmax(p)
    ux, uy = xs[j] + 0.5 + 2 * yon[0], ys[j] + 0.5 + 2 * yon[1]
    return round(ux - cp[0], 1), round(uy - cp[1] - AYAK, 1)


def yaz():
    out, olcek = uret()
    cap = json.load(open(os.path.join(UST, "capalar.json")))
    for ad, (k, cp) in out.items():
        Image.fromarray(k).save(os.path.join(UST, ad + ".png"))
        cap[ad] = [int(round(cp[0])), int(round(cp[1]))]
    json.dump(cap, open(os.path.join(UST, "capalar.json"), "w"), indent=1, sort_keys=True)
    print("olcek %.4f, %d kare yazildi" % (olcek, len(out)))
    namlu(out)


def namlu(out=None):
    if out is None:
        out, _ = uret()
    d2 = 0.70710678
    for ad, yon in (("pg_yatis_%d", (1, 0)), ("pg_kos8_u_%d", (d2, -d2)), ("pg_yukari_%d", (0, -1)), ("pg_takla_%d", (1, 0))):
        n = 8 if "takla" in ad or "kos8" in ad else 4
        print(ad, [namlu_olc(*out[ad % i], yon) for i in range(n)])


def kontak(dizin):
    os.makedirs(dizin, exist_ok=True)
    out, olcek = uret()
    Z = 3
    bg = (58, 58, 64, 255)
    for r, n in enumerate(SATIR_KARE):
        cw, ch = 130 * Z, 100 * Z
        sh = Image.new("RGBA", (cw * n, ch), bg)
        for i in range(n):
            k, cp = out[ADLAR[r] % i]
            g = Image.fromarray(k).resize((k.shape[1] * Z, k.shape[0] * Z), Image.NEAREST)
            ox, oy = i * cw + 70 * Z - int(round(cp[0])) * Z, 60 * Z - int(round(cp[1])) * Z
            sh.alpha_composite(g, (ox, oy))
            px, py = i * cw + 70 * Z, 60 * Z
            for xx in range(cw):
                sh.putpixel((i * cw + xx, py + int(AYAK) * Z), (0, 255, 255, 255))
            for d in range(-5, 6):
                sh.putpixel((px + d, py), (255, 0, 80, 255))
                sh.putpixel((px, py + d), (255, 0, 80, 255))
        sh.save(os.path.join(dizin, "kontak_ek_%d.png" % (r + 1)))
    print("kontak yazildi:", dizin)


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "--kontak":
        kontak(sys.argv[2])
    elif len(sys.argv) > 1 and sys.argv[1] == "--namlu":
        namlu()
    else:
        yaz()
