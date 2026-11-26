"""v5.50: geçiş sinematiğinin açılış arka planları, karne paneli çerçevesi ve derece madalyaları.

Kaynaklar (araclar/grafik/v548/kaynak/, yazısız):
  arka_karakol.png        1672x941  sınır karakolu, gün batımı (kamyon)
  arka_magma_helipad.png  1672x941  helipad + yanardağ (helikopter)
  gecis_set_b.png         ortak sayfa: sağ üst boş karne çerçevesi (x1102-1458, y10-456); altta 4 arka plan bandı
                          (karakol, nehir + iskele, fırlatma üssü, karlı üs); bantlar ~820x210-240 (3.4-3.9:1)
  gecis_set_a.png         harflı S / A / B madalyaları (y390-474)

Çıkış (assets/gecis/):
  arka_karakol.png, arka_helipad.png, arka_nehir.png, arka_buzul.png, arka_firlatma.png   426x240 (oyun iç çözünürlüğü)
  panel_v550.png          karne çerçevesi, TEK tip ölçek (0.52): köşe perçinleri ve yazı bozulmaz (9-dilim gerekmedi)
  madalya_S/A/B/C.png     derece madalyaları (C = bronz madalyanın harfi silinip gri tonlanmış, "C" çizilmiş)

Yöntem: kapak kırpma (cover) + zemin hizası: kaynakta yer çizgisi olan satır (ZEMIN_SRC) hedefte aracın tekerlek / su
çizgisine (ZEMIN_HEDEF) oturtulur; küçültmede alan ortalaması (cv2.INTER_AREA), bant büyütmesinde Lanczos; oyunda nearest.
Metin okunurluğu için hafif koyulaştırma + sol altta (levha / telsiz kutusu) ek karartma.

Çalıştır: python3 gecis_arka.py   (ARKA_ONIZLEME=klasör -> önizleme kopyaları)
"""
import os
import numpy as np
import cv2
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
KAYNAK = os.path.join(HERE, "kaynak")
OUT = os.path.abspath(os.path.join(HERE, "..", "..", "..", "assets", "gecis"))
W, H = 426, 240


def yukle(ad):
    return np.array(Image.open(os.path.join(KAYNAK, ad)).convert("RGB"))


def kapak(img, s, kaynak_nokta, hedef_nokta):
    """img'i s ile ölçekle; kaynak_nokta (x,y) hedef_nokta'ya düşsün; W x H pencereyi kırp (taşmayacak biçimde)."""
    h, w = img.shape[:2]
    nw, nh = int(round(w * s)), int(round(h * s))
    yont = cv2.INTER_AREA if s < 1.0 else cv2.INTER_LANCZOS4
    r = cv2.resize(img, (nw, nh), interpolation=yont)
    ox = int(round(kaynak_nokta[0] * s - hedef_nokta[0]))
    oy = int(round(kaynak_nokta[1] * s - hedef_nokta[1]))
    ox = int(np.clip(ox, 0, nw - W))
    oy = int(np.clip(oy, 0, nh - H))
    return r[oy:oy + H, ox:ox + W]


def koyulas(a, carpan=0.84, sol_alt=0.78):
    f = a.astype(np.float32) * carpan
    # sol altta (bölüm adı levhası + telsiz kutusu) ek karartma, yumuşak geçişli
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    k = np.clip((yy - 150.0) / 40.0, 0, 1) * np.clip((250.0 - xx) / 40.0, 0, 1)
    f *= (1.0 - (1.0 - sol_alt) * k)[..., None]
    return np.clip(f, 0, 255).astype(np.uint8)


def yaz(a, ad):
    Image.fromarray(a).save(os.path.join(OUT, ad))
    onz = os.environ.get("ARKA_ONIZLEME", "")
    if onz:
        os.makedirs(onz, exist_ok=True)
        Image.fromarray(a).resize((W * 3, H * 3), Image.NEAREST).save(os.path.join(onz, ad))


def arkalar():
    set_b = yukle("gecis_set_b.png")
    # tam çözünürlüklü iki arka plan (1672x941 -> 426x240, 3.9x küçültme, alan ortalaması)
    kar = yukle("arka_karakol.png")
    yaz(koyulas(kapak(kar, W / 1672.0, (0, 700), (0, 188))), "arka_karakol.png")
    # yol kenarı (yer) kaynakta ~y680-700; kamyon tekerleği 198'de yolun ortasında durur
    hel = yukle("arka_magma_helipad.png")
    # helipad: ön kenar (duvar üstü) kaynakta y~790 -> 4.0x; zemin 198'e inecek (ayak platformun içinde)
    yaz(koyulas(kapak(hel, W / 1672.0 * 1.06, (0, 790), (0, 214))), "arka_helipad.png")
    # bant arka planları (set_b): kaynak ~3.4-3.9:1, 426x240'a kapak kırpma = yükseklik tam, genişlik kırpılır
    nehir = set_b[478:684, 846:1662]        # 816x206
    # iskele güvertesi (kaynak y~630-645 mutlak -> bant içi ~160) 180'e (iskele x<180, tekne x 160-340)
    s = 240.0 / 206.0 * 1.0
    yaz(koyulas(kapak(nehir, s, (330, 168), (130, 182))), "arka_nehir.png")
    buzul = set_b[698:934, 846:1662]        # 816x236
    yaz(koyulas(kapak(buzul, 1.04 * 240.0 / 236.0, (500, 172), (213, 196))), "arka_buzul.png")
    firla = set_b[698:934, 10:828]
    yaz(koyulas(kapak(firla, 1.04 * 240.0 / 236.0, (400, 190), (213, 206))), "arka_firlatma.png")


def siyah_alfa(rgb, esik=14):
    lab, _ = ndi.label(rgb.max(axis=2) <= esik)
    kenar = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    a = (~np.isin(lab, list(kenar))).astype(np.uint8) * 255
    return np.dstack([rgb, a])


def kucult(rgba, s):
    """Önceden çarpılmış alfa ile alan ortalaması."""
    f = rgba.astype(np.float32)
    f[..., :3] *= f[..., 3:4] / 255.0
    h, w = rgba.shape[:2]
    r = cv2.resize(f, (int(round(w * s)), int(round(h * s))), interpolation=cv2.INTER_AREA)
    al = r[..., 3:4]
    r[..., :3] = np.where(al > 0.5, r[..., :3] / np.maximum(al, 1e-3) * 255.0, 0)
    return np.clip(r, 0, 255).astype(np.uint8)


def panel():
    set_b = yukle("gecis_set_b.png")
    cr = set_b[9:457, 1101:1459]
    p = kucult(siyah_alfa(cr), 0.52)
    Image.fromarray(p).save(os.path.join(OUT, "panel_v550.png"))
    print("panel", p.shape[1], "x", p.shape[0])


def madalyalar():
    a = yukle("gecis_set_a.png")
    kutu = {"S": (1310, 388, 1434, 480), "A": (1436, 388, 1552, 480), "B": (1554, 388, 1668, 480)}
    ham = {}
    for k, (x0, y0, x1, y1) in kutu.items():
        c = siyah_alfa(a[y0:y1, x0:x1], 12)
        ys, xs = np.where(c[..., 3] > 0)
        ham[k] = c[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    # C: bronz (B) madalyadan harf silinir, gri tonlanır, "C" çizilir
    b = ham["B"].copy()
    h, w = b.shape[:2]
    # harf maskesi: madalyonun orta kutusunda, diskten parlak
    kx0, kx1, ky0, ky1 = int(w * 0.33), int(w * 0.67), int(h * 0.17), int(h * 0.60)
    rgb = b[..., :3].astype(np.float32)
    lum = rgb.mean(axis=2)
    bolge = np.zeros((h, w), bool)
    bolge[ky0:ky1, kx0:kx1] = True
    disk = np.median(lum[bolge])
    mask = (bolge & (lum > disk * 1.12)).astype(np.uint8)
    mask = cv2.dilate(mask, np.ones((5, 5), np.uint8))
    boya = cv2.inpaint(np.ascontiguousarray(b[..., :3]), mask * 255, 6, cv2.INPAINT_TELEA)
    b[..., :3] = boya
    # gri ton: doygunluğu düşür, hafif koyulaştır
    g = b[..., :3].astype(np.float32)
    gri = g.mean(axis=2, keepdims=True)
    g = (gri * 0.80 + g * 0.20) * 0.88
    # hafif mavimsi gri
    g[..., 2] *= 1.06
    b[..., :3] = np.clip(g, 0, 255).astype(np.uint8)
    # "C" harfi: kalın yay + eğim (açık yüzey, koyu kenar), harf kutusunun ortasında
    cx, cy = (kx0 + kx1) // 2, (ky0 + ky1) // 2
    pil = Image.fromarray(b)
    im = Image.new("L", (w * 4, h * 4), 0)
    d = ImageDraw.Draw(im)
    R = int((ky1 - ky0) * 0.52) * 4
    t = int((ky1 - ky0) * 0.26) * 4
    bb = [cx * 4 - R * 0.86, cy * 4 - R, cx * 4 + R * 0.86, cy * 4 + R]
    d.arc(bb, 40, 320, fill=255, width=t)
    # uçlara blok kesim (S / A harfleriyle aynı köşeli stil)
    m = np.array(im.resize((w, h), Image.LANCZOS)).astype(np.float32) / 255.0
    yuz = np.array([214, 214, 226], np.float32)
    ust = np.roll(m, (-1, -1), axis=(0, 1))
    kenar_a = np.clip(cv2.dilate(m, np.ones((3, 3), np.uint8)) - m, 0, 1)
    out = b[..., :3].astype(np.float32)
    out = out * (1 - kenar_a[..., None] * 0.6)
    out = out * (1 - m[..., None]) + yuz * m[..., None] * (0.80 + 0.20 * np.clip(m - ust + 0.5, 0, 1)[..., None])
    b[..., :3] = np.clip(out, 0, 255).astype(np.uint8)
    ham["C"] = b
    for k, v in ham.items():
        # hepsi aynı genişliğe (44 px), orantılı
        s = 44.0 / v.shape[1]
        r = kucult(v, s)
        Image.fromarray(r).save(os.path.join(OUT, "madalya_%s.png" % k))
        print("madalya", k, r.shape[1], "x", r.shape[0])


if __name__ == "__main__":
    arkalar()
    panel()
    madalyalar()
