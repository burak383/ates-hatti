"""v5.54: kullanicinin patlama / carpma efekt sayfasi (kaynak/efekt_patlama_carpma.png, 1536x1024, siyah zemin)
oyuna kazinir: assets/v542/efekt/fx_*.png + capalar.json (Sprites._ust_yukle bu klasoru zaten okur; v5.42 efektleriyle
ayni capalar.json, eski anahtarlara dokunulmaz).  8 satir:
  1 kucuk patlama 7   -> fx_kpat_0..6     (dusman olumu / roket isabeti)
  2 buyuk patlama 11  -> fx_bpat_0..10    (patron / arac / taret olumu)
  3 metal parcalanma 8-> fx_kirik_0..7    (robot olumu enkazi, Parcacik.parca ile)
  4 yesil asit 8      -> fx_asit_0..7     (yaratik olumu / asit isabeti)
  5 mavi enerji kivilcimi 6 -> fx_mavi_0..5   (lazer / kalkan isabeti, TOPLAMALI)
  6 turuncu kivilcim 6 -> fx_turuncu_0..5 (metal isabeti, TOPLAMALI)
  7 toz bulutu 6      -> fx_toz_0..5      (inis / carpma / atilma)
  8 siyah duman sutunu 8 -> fx_duman_0..7 (yanan enkaz, tank / taret kalintisi)

Yontem (v5.42 efekt.py ile ayni): alfa = parlaklik (siyah zemin = alfa 0; "siyah anahtar"), carpilmis (premultiplied)
alan ortalamasi ile kucultme (renk alfa agirlikli: parlak cekirdek ve kor korunur), alfa 4 (kivilcim 6) kademe, palet
yok (parlama gradyani bozulmasin).  Toplamali efektlerde (mavi, turuncu) kor alfasi yumusak birakilir.
Isik hassasiyeti: parlak beyaz cekirdek iceren karelerin sonuna _s (kisik, renk tonlu) surum yazilir; kod
Erisim.flas_kademe() != NORMAL ise onu secer.  Yeni yanip sonme yok.
Capa: x = karelerin sinirlayici kutu merkezine dogrusal uyum; y = patlama / kivilcim / parcalanma icin kare ortasi
(satir ortanca), asit / toz / duman icin zemin (ortanca taban).

    python3 efekt.py                 # PNG'leri + capalar.json'u yazar
    python3 efekt.py --kontak DOSYA  # kaynak karsilastirmali kontak sayfasi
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
import efekt as eski  # noqa: E402  (v5.42: kucult_pre, ayir, parlak_alfa, kademe, kirp)

KOK = os.path.abspath(os.path.join(AD, "..", "..", ".."))
KAYNAK = os.path.join(AD, "kaynak", "efekt_patlama_carpma.png")
CIKTI = os.path.join(KOK, "assets/v542/efekt")

# anahtar, kare sayisi, olcek (oyun px / kaynak px), capa_y kipi ("orta" / "zemin"), alfa (alt, ust), kademe, _s tonu
SATIRLAR = [
    ("fx_kpat", 7, 0.34, "orta", (8, 60), 4, (0.9, 0.68, 0.5)),
    ("fx_bpat", 11, 0.36, "orta", (8, 60), 4, (0.9, 0.68, 0.5)),
    ("fx_kirik", 8, 0.30, "orta", (8, 60), 4, (0.9, 0.7, 0.55)),
    ("fx_asit", 8, 0.30, "zemin", (8, 50), 4, None),
    ("fx_mavi", 6, 0.26, "orta", (6, 90), 6, (0.55, 0.75, 0.95)),
    ("fx_turuncu", 6, 0.26, "orta", (6, 90), 6, (0.9, 0.62, 0.45)),
    ("fx_toz", 6, 0.28, "zemin", (8, 50), 4, None),
    ("fx_duman", 8, 0.30, "zemin", (6, 40), 4, None),
]
# kare _s gerektirir: "beyaz" (min kanal > 185) piksel alani en az bu kadar
BEYAZ_PIKSEL = 6


def satirlari_bul(a):
    m = ortak.maske_yap(a, esik=10, min_alan=6)
    sat = ortak.araliklar(m.sum(1), 4)
    assert len(sat) == 8, sat
    out = []
    for si, (y0, y1) in enumerate(sat):
        n = SATIRLAR[si][1]
        c = ortak.araliklar(m[y0:y1 + 1].sum(0), 6)
        while len(c) > n:                       # parcalanan kareleri en yakin komsuyla birlestir
            j = int(np.argmin([c[i + 1][0] - c[i][1] for i in range(len(c) - 1)]))
            c[j:j + 2] = [(c[j][0], c[j + 1][1])]
        assert len(c) == n, (si, len(c), n)
        out.append((y0, y1, c))
    return out, m


def isle():
    a = np.array(Image.open(KAYNAK).convert("RGB")).astype(np.float64)
    sat, m = satirlari_bul(a)
    sonuc = {}
    for si, (y0, y1, cols) in enumerate(sat):
        anah, n, olcek, kip, (alt, ust), kad, ton = SATIRLAR[si]
        ham = []
        for (x0, x1) in cols:
            ya0, ya1, xa0, xa1 = max(0, y0 - 4), y1 + 5, max(0, x0 - 4), min(a.shape[1], x1 + 5)
            rgb = a[ya0:ya1, xa0:xa1].copy()
            al = eski.parlak_alfa(rgb, alt, ust)
            al = ndimage.binary_opening(al > 0.05, structure=np.ones((2, 2))) * al
            # komsu kareden sizan kucuk lekeler
            lab, nl = ndimage.label(al > 0.1, structure=np.ones((3, 3)))
            for j in range(1, nl + 1):
                if (lab == j).sum() < 5:
                    al[lab == j] = 0
            ys, xs = np.nonzero(al > 0.3)
            bb = (xs.min(), xs.max() + 1, ys.min(), ys.max() + 1)
            ham.append((rgb, al, xa0, ya0, bb))
        # x capasi: sinirlayici kutu merkezlerine dogrusal uyum (mutlak kaynak px)
        cx = np.array([(h[4][0] + h[4][1]) / 2.0 + h[2] for h in ham])
        k, b0 = np.polyfit(np.arange(n), cx, 1)
        cy_orta = float(np.median([(h[4][2] + h[4][3]) / 2.0 + h[3] for h in ham]))
        taban = float(np.median([h[4][3] + h[3] for h in ham]))
        tepe_h = float(max(h[4][3] - h[4][2] for h in ham))
        for i, (rgb, al, xa0, ya0, bb) in enumerate(ham):
            ax = k * i + b0 - xa0
            if kip == "orta":
                if anah in ("fx_kpat", "fx_bpat"):       # alttan buyuyen patlama: sabit orta = taban - tepe_h / 2
                    ay = taban - tepe_h / 2.0 - ya0
                else:
                    ay = cy_orta - ya0
            else:
                ay = taban - ya0
            pre = eski.ayir(rgb, al)
            # en keskin izgara: 3x3 faz aramasi
            en = None
            for dx in np.linspace(-0.5 / olcek, 0.5 / olcek, 3):
                for dy in np.linspace(-0.5 / olcek, 0.5 / olcek, 3):
                    co, ao, cp = eski.kucult_pre(pre, al, (ax + dx, ay + dy), olcek)
                    sk = float((np.abs(np.diff(ao, axis=1)) ** 2).sum() + (np.abs(np.diff(ao, axis=0)) ** 2).sum())
                    if en is None or sk > en[0]:
                        en = (sk, co, ao, cp)
            _, co, ao, cp = en
            ao = eski.kademe(ao * 1.15, kad)
            q = np.zeros(ao.shape + (4,), np.uint8)
            q[:, :, :3] = np.clip(co, 0, 255).astype(np.uint8)
            q[:, :, 3] = (ao * 255).astype(np.uint8)
            q[ao < 0.2] = 0
            q, cp = eski.kirp(q, cp)
            beyaz = (q[:, :, 3] > 0) & (q[:, :, :3].min(2) > 185)
            sonuc[(si, i)] = (q, cp, int(beyaz.sum()) >= BEYAZ_PIKSEL)
    return sonuc


def soluk(q, ton):
    s = q.copy().astype(np.float64)
    t = np.array(ton)
    s[:, :, :3] = np.clip(s[:, :, :3] * t * 0.82, 0, 255)
    return s.astype(np.uint8)


def yaz():
    os.makedirs(CIKTI, exist_ok=True)
    cj = os.path.join(CIKTI, "capalar.json")
    capalar = json.load(open(cj))
    son = isle()
    parlak = {}
    for (si, i), (q, cp, b) in son.items():
        anah = SATIRLAR[si][0]
        ad = "%s_%d" % (anah, i)
        Image.fromarray(q).save(os.path.join(CIKTI, ad + ".png"))
        capalar[ad] = [int(round(cp[0])), int(round(cp[1]))]
        ton = SATIRLAR[si][6]
        if b and ton:
            Image.fromarray(soluk(q, ton)).save(os.path.join(CIKTI, ad + "_s.png"))
            capalar[ad + "_s"] = capalar[ad]
            parlak.setdefault(anah, []).append(i)
        print(ad, q.shape[1], "x", q.shape[0], "capa", capalar[ad], "(_s)" if b and ton else "")
    json.dump(capalar, open(cj, "w"), indent=1, sort_keys=True)
    print("parlak kareler (_s):", parlak)


def kontak(dosya):
    from PIL import ImageDraw
    son = isle()
    Z = 3
    bg = (58, 58, 64, 255)
    cw, ch = 70 * Z, 64 * Z
    satirlar = [(SATIRLAR[si][0], SATIRLAR[si][1]) for si in range(8)]
    eskiler = [("patlama_k", 8), ("patlama_b", 16), ("isabet_k", 6), ("puf", 6)]
    sh = Image.new("RGBA", (16 * cw, (8 + 4) * ch), bg)
    d = ImageDraw.Draw(sh)
    for si, (anah, n) in enumerate(satirlar):
        for i in range(n):
            q, cp, b = son[(si, i)]
            g = Image.fromarray(q).resize((q.shape[1] * Z, q.shape[0] * Z), Image.NEAREST)
            ox, oy = i * cw + 30 * Z, si * ch + 36 * Z
            sh.alpha_composite(g, (ox - int(cp[0]) * Z, oy - int(cp[1]) * Z))
            d.line([(ox - 4, oy), (ox + 4, oy)], fill=(255, 0, 80, 255))
            d.line([(ox, oy - 4), (ox, oy + 4)], fill=(255, 0, 80, 255))
            if b:
                d.rectangle([i * cw + 2, si * ch + 2, i * cw + 8, si * ch + 8], fill=(255, 255, 0, 255))
    ust = os.path.join(KOK, "assets/v542/efekt")
    pb = os.path.join(KOK, "assets/v57/sprite")
    capa = {}
    capa.update(json.load(open(os.path.join(ust, "capalar.json"))))
    capa.update(json.load(open(os.path.join(pb, "capalar.json"))))
    for ri, (on, n) in enumerate(eskiler):
        for i in range(n):
            ad = "%s_%d" % (on, i)
            yol = os.path.join(pb if on == "patlama_b" else ust, ad + ".png")
            g0 = Image.open(yol).convert("RGBA")
            g = g0.resize((g0.width * Z, g0.height * Z), Image.NEAREST)
            ox, oy = (i % 16) * cw + 30 * Z, (8 + ri) * ch + 36 * Z
            sh.alpha_composite(g, (ox - capa[ad][0] * Z, oy - capa[ad][1] * Z))
    sh.save(dosya)
    print("kontak yazildi:", dosya)


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "--kontak":
        kontak(sys.argv[2])
    else:
        yaz()
