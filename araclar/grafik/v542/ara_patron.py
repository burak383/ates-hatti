"""v5.42: kullanicinin KAYA ve TIRPAN ara patron sayfalarini (kaynak/kaya_sayfa.png,
kaynak/tirpan_sayfa.png, 1448x1086, saf siyah zemin) oyuna kazir. Eski iskeletli cizimler
(assets/v57/patron/kaya|tirpan, iskelet.json) SILINMEZ: ara_kaya.gd / ara_tirpan.gd icindeki
ESKI_ISKELET sabitiyle geri acilir.

Cikti (assets/v542/patron/<ad>/): Serit seridi PNG'leri (esit kare = KARE x KARE, sagda bakar, oyunda
ayna alinir): Idle Walk Run Prepare[2,3] Attack[2,3] WalkAttack Death Jump Fall + kutular.json
(kare basina gorunur kutu "g", saldiri kutusu "s", el noktasi "e"; ayaga gore, sagda bakan, oyun px).

Yontem: ortak.py (dilimleme, alan ortalamasi + palet). Olcek: bekleme karesinin yuksekligi, v5.31
patronunun gorunur boyuna (Kaya ~84, Tirpan ~120) esitlenir. Capa: ayak cizgisi (satir medyani) ve
ayaklarin yatay ortasi (enkazda kutu ortasi). Alt-piksel kaymasi 3x3 aranip en keskini secilir.

    python3 ara_patron.py                  # PNG + kutular.json yazar
    python3 ara_patron.py --kontak DIZIN   # kaynak <-> oyun karesi kontak sayfalari
"""
import json
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ortak  # noqa: E402

KOK = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
KAY = os.path.join(os.path.dirname(os.path.abspath(__file__)), "kaynak")
CIKTI = os.path.join(KOK, "assets/v542/patron")

# ad: kaynak, hedef bekleme yuksekligi (px), palet, grup (satir basina bosluklarla ayrilan kare sayilari)
PATRON = {
    "kaya": dict(dosya="kaya_sayfa.png", yuk=84.0, palet=48,
                 gruplar=[[1] * 6, [1] * 8, [1, 1, 1, 1, (2, [870]), 1, 1], [1] * 6 + [(2, [1038]), 1]],
                 satirlar=["bekle", "yuru", "saldiri", "olum"]),
    "tirpan": dict(dosya="tirpan_sayfa.png", yuk=120.0, palet=48,
                   gruplar=[[1] * 6, [1] * 8, [1, 1, 1, (3, [666, 858]), 1, 1], [1] * 6 + [(4, [990, 1128, 1268])]],
                   satirlar=["bekle", "yuru", "saldiri", "olum"],
                   sil=[(666, 570, 702, 640)]),    # onceki karenin eli (iz kareye degiyor)
}

# serit adi -> [(satir, kare), ...]
SERITLER = {
    "kaya": {
        "Idle": [("bekle", i) for i in range(6)],
        "Walk": [("yuru", i) for i in range(8)],
        "Prepare": [("saldiri", i) for i in (1, 2, 3, 3, 2)],
        "Attack": [("saldiri", i) for i in (2, 3, 4, 5, 6, 7)],
        "Attack2": [("saldiri", i) for i in (1, 2, 3, 4, 5, 6)],
        "Attack3": [("saldiri", i) for i in (2, 3, 4, 5, 6, 7)],
        "Jump": [("saldiri", 3), ("saldiri", 3)],
        "Fall": [("saldiri", 2), ("saldiri", 2)],
        "Death": [("olum", i) for i in range(9)],
    },
    "tirpan": {
        "Idle": [("bekle", i) for i in range(6)],
        "Walk": [("yuru", i) for i in range(8)],
        "Prepare": [("saldiri", i) for i in (1, 2, 2)],
        "Prepare2": [("yuru", 6), ("yuru", 6)],
        "Prepare3": [("saldiri", i) for i in (2, 3, 3)],
        "Attack": [("saldiri", i) for i in (2, 3, 4, 5, 6, 7)],
        "Attack3": [("saldiri", i) for i in (2, 3, 3, 4, 5, 6)],
        "WalkAttack": [("saldiri", i) for i in (2, 3, 4, 5, 6, 7)],
        "Jump": [("yuru", 5), ("yuru", 6), ("yuru", 1)],
        "Fall": [("yuru", 2), ("yuru", 3)],
        "Death": [("olum", i) for i in range(10)],
    },
}

# eski Serit yolu "Run" ister (Kaya kosusu): Walk ile ayni kareler
KOPYA = {"kaya": {"Run": "Walk"}, "tirpan": {}}


def yukle(ad):
    c = PATRON[ad]
    B = np.array(Image.open(os.path.join(KAY, c["dosya"])).convert("RGB")).astype(np.float64)
    m = ortak.maske_yap(B)
    sat = ortak.dilimle(m, c["gruplar"])
    # zemin golgesi: kare tabanindaki koyu seritler on plandan sayilmaz
    for (a, b, hucre) in sat:
        koyu = B.max(2) < 44
        koyu[:b - 7] = False
        koyu[b + 12:] = False
        m &= ~koyu
    for (x0, y0, x1, y1) in c.get("sil", []):
        m[y0:y1, x0:x1] = False
    kareler = {}
    for si, (a, b, hucre) in enumerate(sat):
        for ki, (c0, c1) in enumerate(hucre):
            kareler[(c["satirlar"][si], ki)] = (a, b, c0, c1)
    return B, m, kareler


def ham_kare(B, m, hucre, pad=8):
    a, b, c0, c1 = hucre
    y0, y1 = max(0, a - pad), min(B.shape[0], b + pad + 1)
    x0, x1 = max(0, c0 - pad), min(B.shape[1], c1 + pad + 1)
    rgb = B[y0:y1, x0:x1].copy()
    mm = m[y0:y1, x0:x1].copy()
    mm[:, :c0 - x0] = False
    mm[:, c1 - x0 + 1:] = False
    # saga bakar (kaynak sola bakiyor)
    return rgb[:, ::-1], mm[:, ::-1], (y0, x0, x1)


def capa_bul(mm, satir_zemin, y0, olum):
    ys, xs = np.nonzero(mm)
    if olum:
        cx = (xs.min() + xs.max()) / 2.0
    else:
        h = ys.max() - ys.min()
        alt = ys >= ys.max() - max(6, int(h * 0.10))
        cx = (xs[alt].min() + xs[alt].max()) / 2.0
    return cx, satir_zemin - y0


def uret(ad):
    c = PATRON[ad]
    B, m, hucreler = yukle(ad)
    # satir zemin cizgisi: karelerin alt kenarlarinin medyani
    zemin = {}
    for s in set(k[0] for k in hucreler):
        alt = [hucreler[k][1] for k in hucreler if k[0] == s]
        zemin[s] = float(np.median(alt))
    # bekleme yuksekligi -> olcek
    yuks = [hucreler[("bekle", i)][1] - hucreler[("bekle", i)][0] + 1 for i in range(6)]
    olcek = c["yuk"] / float(np.median(yuks))
    print(ad, "olcek %.4f (bekleme kaynak yuksekligi %.0f)" % (olcek, np.median(yuks)))
    ham = {}
    for anah, h in hucreler.items():
        rgb, mm, (y0, x0, x1) = ham_kare(B, m, h)
        cx, cy = capa_bul(mm, zemin[anah[0]], y0, anah[0] == "olum")
        en, ens = None, -1
        adim = 1.0 / olcek
        for dx in np.linspace(-0.5 * adim, 0.5 * adim, 3):
            for dy in np.linspace(-0.5 * adim, 0.5 * adim, 3):
                k, cp = ortak.kucult(rgb, mm, (cx + dx, cy + dy), olcek)
                sk = ortak.keskinlik(k)
                if sk > ens:
                    en, ens = (k, cp), sk
        ham[anah] = en
    pal = ortak.palet_yap([k for k, _ in ham.values()], c["palet"])
    sonuc = {}
    for anah, (k, cp) in ham.items():
        k = ortak.palete_oturt(k, pal)
        op = k[:, :, 3] > 0
        ys = np.where(op.any(1))[0]
        xs = np.where(op.any(0))[0]
        sonuc[anah] = (k[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1].copy(), (cp[0] - xs[0], cp[1] - ys[0]))
    return sonuc, olcek


def kare_olcu(sonuc, ad):
    """Kullanilan tum karelerin capaya gore en genis yayilimi -> KARE ve capa."""
    kullan = set(a for s in SERITLER[ad].values() for a in s)
    sol = sag = ust = alt = 0
    for a in kullan:
        k, cp = sonuc[a]
        sol = max(sol, cp[0])
        sag = max(sag, k.shape[1] - cp[0])
        ust = max(ust, cp[1])
        alt = max(alt, k.shape[0] - cp[1])
    return sol, sag, ust, alt


def yerlestir(k, cp, K, capa):
    kare = np.zeros((K, K, 4), np.uint8)
    x0, y0 = capa[0] - cp[0], capa[1] - cp[1]
    kare[y0:y0 + k.shape[0], x0:x0 + k.shape[1]] = k
    return kare


def kutular(ad, sonuc, K, capa):
    """kare basina gorunur kutu / saldiri kutusu / el noktasi (ayaga gore, sagda bakan)."""
    out = {}
    # bekleme on kenari: kolun uzanmasi bunun otesinde sayilir
    on0 = max(sonuc[("bekle", i)][0].shape[1] - sonuc[("bekle", i)][1][0] for i in range(6))
    for anim, liste in SERITLER[ad].items():
        o = []
        for a in liste:
            k, cp = sonuc[a]
            op = k[:, :, 3] > 0
            gov = op.copy()
            if ad == "tirpan":
                # turuncu iz / pence yayi govdeden sayilmaz; boynuz govde sutunlari icinde kalir
                r, g, b = k[:, :, 0].astype(int), k[:, :, 1].astype(int), k[:, :, 2].astype(int)
                tur = op & (r > g + 22)
                gov = op & ~tur
                if gov.any():
                    xs = np.where(gov.any(0))[0]
                    ys = np.where(gov.any(1))[0]
                    ic = np.zeros_like(gov)
                    ic[max(0, ys[0] - 22):ys[-1] + 4, xs[0]:xs[-1] + 1] = True
                    gov = gov | (tur & ic)
            ys = np.where(gov.any(1))[0]
            xs = np.where(gov.any(0))[0]
            g = [int(xs[0] - cp[0]), int(ys[0] - cp[1]), int(xs[-1] - xs[0] + 1), int(ys[-1] - ys[0] + 1)]
            s = None
            e = None
            if anim.startswith("Attack") or anim == "WalkAttack":
                # on kenar: bekleme on kenarindan 5 px otesi
                lim = on0 + 5
                tum_xs = np.where(op.any(0))[0]
                if tum_xs[-1] - cp[0] + 1 > lim:
                    sx0 = lim - 12 + cp[0]
                    kol = op[:, sx0:]
                    yy = np.where(kol.any(1))[0]
                    xx = np.where(kol.any(0))[0] + sx0
                    s = [int(xx[0] - cp[0]), int(yy[0] - cp[1]), int(xx[-1] - xx[0] + 1), int(yy[-1] - yy[0] + 1)]
                    # el: en one uzanan opak piksel satirlarinin ortasi
                    on = tum_xs[-1]
                    sut = np.where(op[:, max(0, on - 3):on + 1].any(1))[0]
                    e = [int(on - cp[0]), int((sut[0] + sut[-1]) // 2 - cp[1])]
            o.append({"g": g, "s": s, "e": e})
        out[anim] = o
    return out


def yaz(ad):
    sonuc, olcek = uret(ad)
    sol, sag, ust, alt = kare_olcu(sonuc, ad)
    K = int(np.ceil(max(sol + sag, ust + alt) / 8.0)) * 8
    capa = (int(np.ceil(sol)) + (K - (int(np.ceil(sol)) + int(np.ceil(sag)))) // 2, K - 1 - max(0, int(alt)))
    # ayak cizgisi: capa.y = karenin alt satiri (zeminden alta sarkan parca yok varsayimi; alt>0 ise yukari kayar)
    capa = (capa[0], K - 1 - int(alt) if alt > 0 else K - 1)
    dizin = os.path.join(CIKTI, ad)
    os.makedirs(dizin, exist_ok=True)
    for anim, liste in SERITLER[ad].items():
        kareler = [yerlestir(*sonuc[a], K, capa) for a in liste]
        Image.fromarray(np.concatenate(kareler, 1)).save(os.path.join(dizin, anim + ".png"))
        for yeni, eski in KOPYA[ad].items():
            if eski == anim:
                Image.fromarray(np.concatenate(kareler, 1)).save(os.path.join(dizin, yeni + ".png"))
    kt = kutular(ad, sonuc, K, capa)
    for yeni, eski in KOPYA[ad].items():
        kt[yeni] = kt[eski]
    meta = {"kare": K, "capa": [capa[0], capa[1]], "olcek": round(olcek, 4), "kutu": kt}
    json.dump(meta, open(os.path.join(dizin, "kutular.json"), "w"), separators=(",", ":"))
    print(ad, "KARE", K, "capa", capa, "yayilim sol/sag/ust/alt", sol, sag, ust, alt)
    return sonuc, olcek, K, capa


def kontak(ad, dizin):
    """ust: kaynak (olcekli), alt: oyun karesi; her seritin her karesi."""
    os.makedirs(dizin, exist_ok=True)
    B, m, hucreler = yukle(ad)
    sonuc, olcek, K, capa = yaz(ad)
    Z = 3
    bg = (58, 58, 64, 255)
    for anim, liste in SERITLER[ad].items():
        n = len(liste)
        cw = K * Z
        sut = min(n, 5)
        sat = (n + sut - 1) // sut
        sh = Image.new("RGBA", (cw * sut, K * Z * 2 * sat), bg)
        for i, a in enumerate(liste):
            r, c = divmod(i, sut)
            h = hucreler[a]
            ay, by, c0, c1 = h
            src = Image.fromarray(B[ay - 4:by + 5, c0 - 4:c1 + 5].astype(np.uint8))[::1] if False else \
                Image.fromarray(B[ay - 4:by + 5, c0 - 4:c1 + 5].astype(np.uint8)).transpose(Image.FLIP_LEFT_RIGHT)
            src = src.resize((max(1, int(src.width * olcek * Z)), max(1, int(src.height * olcek * Z))), Image.LANCZOS).convert("RGBA")
            sh.alpha_composite(src, (c * cw + 2, r * K * Z * 2 + 2))
            k = yerlestir(*sonuc[a], K, capa)
            g = Image.fromarray(k).resize((K * Z, K * Z), Image.NEAREST)
            ox, oy = c * cw, r * K * Z * 2 + K * Z
            sh.alpha_composite(g, (ox, oy))
            px, py = ox + capa[0] * Z, oy + capa[1] * Z
            for d in range(-5, 6):
                for xx, yy in ((px + d, py), (px, py + d)):
                    if 0 <= xx < sh.width and 0 <= yy < sh.height:
                        sh.putpixel((xx, yy), (255, 0, 80, 255))
        sh.save(os.path.join(dizin, "kontak_%s_%s.png" % (ad, anim)))
    print("kontak yazildi:", dizin)


if __name__ == "__main__":
    adlar = ["kaya", "tirpan"]
    if len(sys.argv) > 2 and sys.argv[1] == "--kontak":
        for a in adlar:
            kontak(a, sys.argv[2])
    else:
        for a in adlar:
            yaz(a)
