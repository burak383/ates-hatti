"""v5.45: yeni Mavi Komando (mavi zirh, kirmizi omuz, plazma tufegi) kaynak sayfalarini hucrelere keser ve temizler.

Kaynaklar (kaynak/): ana_sayfa.png (etiketli, siyah zemin), mavi_yeni_ek_nisan.png (4 satir), kosu_a.gif / yuru_a.gif.
Her hucre: (rgb float (h,w,3), maske bool (h,w)). Temizlik:
  * etiket kutulari, gri ayirici cizgiler, siyah lekeler (kucuk bilesenler) atilir;
  * merdiven rayi / basamak ve bar (merdiven + asili kareleri) silinir, yalniz karakter kalir;
  * ilk olum karesindeki "!" (sari tac), vurulma kivilcimlari (sari, kucuk) silinir;
  * ana sayfadaki namlu alevi silinir (oyunun kendi NamluAlevi'si var): silahin gri ucunun otesi + turuncu / sari pikseller.
kullanim: from kes import kareler; k = kareler()  ->  {"bekle": [(rgb, m), ...], "kos": [...], ...}
"""
import os
import sys

import numpy as np
from PIL import Image, ImageSequence
from scipy import ndimage

AD = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AD, "..", "v542"))
import ortak  # noqa: E402

KAY = os.path.join(AD, "kaynak")

# ana sayfa bantlari: ad -> (y0, y1, x0, x1). Sol sutun x 145..836, sag sutun 962..1535 (etiket kutulari disarda).
ANA = {
    "ana_bekle": (4, 108, 145, 836), "ana_yuru": (110, 200, 145, 836), "ana_kos": (202, 292, 145, 836),
    "ana_ates": (294, 380, 145, 836), "ana_kosates": (382, 470, 145, 836),
    "ana_yukari": (472, 552, 145, 836), "ana_capraz": (554, 628, 145, 836), "ana_asagi": (629, 697, 145, 836),
    "ana_comel": (700, 764, 145, 836), "ana_comelates": (768, 842, 145, 836),
    "ana_yat": (850, 914, 145, 836), "ana_yatates": (922, 982, 145, 836),
    "ana_zipla": (4, 141, 962, 1535), "ana_atil": (148, 238, 962, 1535), "ana_vurul": (244, 328, 962, 1535),
    "ana_olum": (334, 438, 950, 1535), "ana_merdiven": (443, 568, 982, 1535), "ana_asili": (574, 684, 982, 1535),
    "ana_yuz": (690, 805, 962, 1535), "ana_dal": (815, 965, 962, 1535),
}
EK_SATIR = {"ek_yukari": 0, "ek_asagi": 1, "ek_kosd": 2, "ek_bekle": 3}
EK_Y = [(0, 235), (240, 450), (455, 660), (668, 887)]


def _yuk(f):
    return np.array(Image.open(os.path.join(KAY, f)).convert("RGB")).astype(np.float64)


def doyum(rgb):
    mx, mn = rgb.max(-1), rgb.min(-1)
    return (mx - mn) / np.maximum(mx, 1)


def _kumeler(m, bosluk=6):
    return ortak.araliklar(m.sum(0), bosluk)


def _hucreler(a, bant, esik=36, min_alan=300, bosluk=6, bol=False):
    y0, y1, x0, x1 = bant
    sub = a[y0:y1, x0:x1]
    m = sub.max(2) > esik
    for y in range(m.shape[0]):
        if m[y].sum() > 0.6 * m.shape[1]:
            m[y] = False                       # gri ayirici cizgi
    m = ndimage.binary_opening(m, structure=np.ones((2, 2)))
    out = []
    kum = _kumeler(m, bosluk)
    if bol:
        gen = np.median([c1 - c0 + 1 for c0, c1 in kum])
        yeni = []
        prof = m.sum(0)
        for c0, c1 in kum:
            n = int(round((c1 - c0 + 1) / gen))
            if n <= 1:
                yeni.append((c0, c1))
                continue
            kes = [c0 - 1]
            for q in range(1, n):
                tah = c0 + (c1 - c0 + 1) * q / n
                lo, hi = int(tah - gen * 0.25), int(tah + gen * 0.25)
                kes.append(lo + int(np.argmin(prof[lo:hi])))
            kes.append(c1)
            for q in range(n):
                yeni.append((kes[q] + 1, kes[q + 1]))
        kum = yeni
    for c0, c1 in kum:
        mm = m[:, c0:c1 + 1]
        if mm.sum() < min_alan:
            continue
        ys = np.nonzero(mm.any(1))[0]
        pad = 3
        ya, yb = max(0, ys.min() - pad), min(sub.shape[0], ys.max() + pad + 1)
        xa, xb = max(0, c0 - pad), min(sub.shape[1], c1 + pad + 1)
        rgb = sub[ya:yb, xa:xb].copy()
        mk = np.zeros(rgb.shape[:2], bool)
        mk[:, :] = m[ya:yb, xa:xb]
        # komsu kareye tasan sutunlari kes
        mk[:, :max(0, c0 - xa)] = False
        mk[:, c1 - xa + 1:] = False
        out.append((rgb, mk, (x0 + xa, y0 + ya)))
    return out


def _maske(rgb, mk, min_alan=40, esik=24):
    m = (rgb.max(2) > esik) & (mk | ndimage.binary_dilation(mk, iterations=1))
    m = ndimage.binary_opening(m, structure=np.ones((2, 2)))
    m = ndimage.binary_closing(m, structure=np.ones((3, 3)))
    lab, n = ndimage.label(m, structure=np.ones((3, 3)))
    if n:
        alan = ndimage.sum(m, lab, range(1, n + 1))
        buyuk = alan.max()
        for i, ar in enumerate(alan, 1):
            if ar < min_alan or (ar < 0.04 * buyuk):
                m[lab == i] = False
    return m


def sari_mi(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    return (r > 170) & (g > 90) & (b < 140) & (r - b > 80) & (g > 0.45 * r)


def kahve_mi(rgb):
    """merdiven rayi / basamak: kahve-turuncu, kirmizidan ayri (G/R >= 0.35)."""
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    return (r > 70) & (r - b > 35) & (g > 0.32 * r) & (g < 0.8 * r) & (doyum(rgb) > 0.3)


def sar_kucuk_sari(rgb, m, maks=220):
    """Sari bilesenlerden (kivilcim, '!' tacı) kucuk olanlari siler."""
    sm = sari_mi(rgb) & m
    sm = ndimage.binary_dilation(sm, iterations=1) & m & (sari_mi(rgb) | (rgb.max(2) > 150))
    lab, n = ndimage.label(sm, structure=np.ones((3, 3)))
    for i in range(1, n + 1):
        k = lab == i
        if k.sum() < maks:
            m[k] = False
    return m


def namlu_alevi_sil(rgb, m):
    """Silahin (gri, dusuk doygunluk) en uc x'inin otesini ve namlu ucundaki turuncu / sari alevi siler (yatay kareler)."""
    s = doyum(rgb)
    lum = rgb.mean(-1)
    gri = m & (s < 0.2) & (lum > 55) & (lum < 215)
    # silah satirlari: gri piksellerin en yogun oldugu bant
    ys, xs = np.nonzero(gri)
    if len(xs) == 0:
        return m
    prof = gri.sum(1)
    ymer = int(np.argmax(prof))
    bant = np.zeros_like(gri)
    bant[max(0, ymer - 7):ymer + 8] = True
    gx = np.nonzero((gri & bant).any(0))[0]
    uc = gx.max()
    m = m.copy()
    # uctan sonra; sari / beyaz alev renkleri
    fl = (sari_mi(rgb) | (lum > 200)) & m
    fl[:, :max(0, uc - 6)] = False
    m &= ~fl
    m[:, uc + 3:] = False
    return m


def ray_sil(rgb, m, tur):
    """tur 'merdiven': iki dikey kahve ray + basamaklar; tur 'asili': ust bar."""
    m = m.copy()
    h, w = m.shape
    km = kahve_mi(rgb) & m
    if tur == "merdiven":
        prof = km.sum(0)
        cols = np.nonzero(prof > 0.5 * h)[0]
        if len(cols):
            kume = ortak.araliklar(np.isin(np.arange(w), cols).astype(int), 2)
            bant = np.zeros_like(m)
            for c0, c1 in kume:
                bant[:, max(0, c0 - 3):c1 + 4] = True
            m &= ~(bant & (km | (rgb.mean(-1) < 90) & (doyum(rgb) < 0.5)) )
            m &= ~(bant & (np.abs(rgb[..., 0] - rgb[..., 2]) < 70) & (rgb.max(2) < 150) & (doyum(rgb) < 0.6) & ~(rgb[..., 2] > rgb[..., 0] + 20))
            sol = kume[0][1] + 4
            sag = kume[-1][0] - 3
            bos = np.zeros_like(m)
            bos[:, sol:sag] = True
            fr = (km & bos).sum(1) / float(max(1, sag - sol))
            rows = np.zeros(h, bool)
            for y in np.nonzero(fr > 0.35)[0]:
                rows[max(0, y - 1):y + 2] = True
            m &= ~(km & bos & rows[:, None])
    else:
        # bar: en ustteki, genisligin cogunu kaplayan yatay gri / kahve serit
        lum = rgb.mean(-1)
        acik = m & (doyum(rgb) < 0.45) & (lum > 60) | km
        rows = np.zeros(h, bool)
        for y in range(min(h, 40)):
            if (acik[y] & m[y]).sum() > 0.7 * w:
                rows[y] = True
        if rows.any():
            yy = np.nonzero(rows)[0]
            y1 = yy.max() + 2
            band = np.zeros_like(m)
            band[:y1 + 1] = True
            sil = band & (acik | (lum < 110))
            # eller (kirmizi eldiven) kalsin: yalniz gri / kahve / koyu bar pikselleri
            sil &= ~((rgb[..., 0] > rgb[..., 2] + 60) & (rgb[..., 1] < 0.45 * rgb[..., 0]))
            m &= ~sil
    return m


def hizala_temizle(rgb, m):
    m = ndimage.binary_opening(m, structure=np.ones((2, 2)))
    lab, n = ndimage.label(m, structure=np.ones((3, 3)))
    if n > 1:
        alan = ndimage.sum(m, lab, range(1, n + 1))
        for i, ar in enumerate(alan, 1):
            if ar < 0.06 * alan.max():
                m[lab == i] = False
    return m


def ana_kareler():
    a = _yuk("ana_sayfa.png")
    out = {}
    for ad, bant in ANA.items():
        hs = []
        for rgb, mk, org in _hucreler(a, bant, bol=ad in ("ana_kos", "ana_yuru")):
            m = _maske(rgb, mk)
            if ad in ("ana_ates", "ana_kosates", "ana_comelates", "ana_yatates"):
                m = namlu_alevi_sil(rgb, m)
            if ad == "ana_merdiven":
                m = ray_sil(rgb, m, "merdiven")
            if ad == "ana_asili":
                m = ray_sil(rgb, m, "asili")
            if ad in ("ana_vurul", "ana_olum"):
                m = sar_kucuk_sari(rgb, m)
                if ad == "ana_olum" and len(hs) == 0:
                    # ilk olum karesi: miğferin ustundeki "!" izi (turuncu / kirmizi lekeler) silinir
                    mv = m & (rgb[..., 2] > rgb[..., 0] + 50) & (rgb[..., 2] > 120)
                    ust = np.nonzero(mv.any(1))[0].min()
                    m[:max(0, ust - 1)] = False
                    br = (rgb[..., 0] > rgb[..., 2] + 25) & (rgb[..., 1] > 0.25 * rgb[..., 0])
                    br[ust + 12:] = False
                    m &= ~br
            if ad == "ana_atil" and rgb.shape[1] > 100:
                # hiz cizgileri (ince, mavi): ince yapilari ac, govdeyi geri kazan
                kr = (rgb[..., 0] > 150) & (rgb[..., 1] < 90) & (rgb[..., 2] < 90) & m
                xs_r = np.nonzero(kr.any(0))[0]
                m[:, :max(0, xs_r.min() - 10)] = False
            m = hizala_temizle(rgb, m)
            hs.append((rgb, m, org))
        out[ad] = hs
    return out


def ek_kareler():
    a = _yuk("mavi_yeni_ek_nisan.png")
    out = {}
    for ad, r in EK_SATIR.items():
        y0, y1 = EK_Y[r]
        hs = []
        for rgb, mk, org in _hucreler(a, (y0, y1, 0, a.shape[1]), esik=36, min_alan=3000, bosluk=14):
            m = _maske(rgb, mk, min_alan=60)
            m = ndimage.binary_fill_holes(m)
            hs.append((rgb, hizala_temizle(rgb, m), org))
        out[ad] = hs
    return out


def gif_kareler(f):
    im = Image.open(os.path.join(KAY, f))
    hs = []
    for fr in ImageSequence.Iterator(im):
        rgb = np.array(fr.convert("RGB")).astype(np.float64)
        m = _maske(rgb, rgb.max(2) > 36, min_alan=200)
        m = ndimage.binary_fill_holes(m)
        ys, xs = np.nonzero(m)
        pad = 3
        sl = (slice(max(0, ys.min() - pad), ys.max() + pad + 1), slice(max(0, xs.min() - pad), xs.max() + pad + 1))
        hs.append((rgb[sl].copy(), hizala_temizle(rgb[sl], m[sl]), (sl[1].start, sl[0].start)))
    return hs


def kareler():
    k = {}
    k.update(ana_kareler())
    k.update(ek_kareler())
    k["gif_kos"] = gif_kareler("kosu_a.gif")
    k["gif_yuru"] = gif_kareler("yuru_a.gif")
    k["gif_takla"] = gif_kareler("takla_b.gif")      # ana kaynak (v5.45: top gibi toplanan takla)
    k["gif_takla_a"] = gif_kareler("takla.gif")      # ilk surum (yalniz karsilastirma kontagi)
    return k


def kontak(k, yol, ad_list=None, z=1):
    """Hucre kontak sayfasi (kaba onizleme)."""
    ad_list = ad_list or list(k)
    satirlar = []
    for ad in ad_list:
        hs = k[ad]
        W = sum(r.shape[1] + 6 for r, *_ in hs) + 6
        H = max(r.shape[0] for r, *_ in hs) + 6
        im = np.full((H, W, 3), 50, np.uint8)
        x = 6
        for rgb, m, *_ in hs:
            sub = np.where(m[..., None], rgb, 50).astype(np.uint8)
            im[3:3 + sub.shape[0], x:x + sub.shape[1]] = sub
            x += rgb.shape[1] + 6
        satirlar.append(im)
    W = max(s.shape[1] for s in satirlar)
    H = sum(s.shape[0] for s in satirlar)
    sh = np.full((H, W, 3), 50, np.uint8)
    y = 0
    for s in satirlar:
        sh[y:y + s.shape[0], :s.shape[1]] = s
        y += s.shape[0]
    Image.fromarray(sh).save(yol)


if __name__ == "__main__":
    k = kareler()
    for ad, hs in k.items():
        print(ad, len(hs), [c[0].shape[:2] for c in hs][:3])
    if len(sys.argv) > 1:
        os.makedirs(sys.argv[1], exist_ok=True)
        kontak(k, os.path.join(sys.argv[1], "k1.png"), [x for x in k if x.startswith("ana_") and x[4:] in ("bekle", "yuru", "kos", "ates", "kosates", "yukari", "capraz", "asagi")])
        kontak(k, os.path.join(sys.argv[1], "k2.png"), ["ana_comel", "ana_comelates", "ana_yat", "ana_yatates", "ana_zipla", "ana_atil", "ana_vurul", "ana_olum"])
        kontak(k, os.path.join(sys.argv[1], "k3.png"), ["ana_merdiven", "ana_asili", "ana_yuz", "ana_dal", "ek_yukari", "ek_asagi"])
        kontak(k, os.path.join(sys.argv[1], "k4.png"), ["ek_kosd", "ek_bekle", "gif_kos", "gif_yuru"])
