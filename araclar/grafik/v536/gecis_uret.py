"""v5.36: zıplama aşamaları ve nişan geçişi ara kareleri (KOMANDO, pg).

1) Zıplama: her yönde (y u f d a) ve her ateş durumunda (zipla / ziplaa) 5 bacak
   aşaması: 0 kalkış (bacaklar uzanık), 1 dizler toplanıyor, 2 toplanmış (gerçek
   zıplama pozu), 3 açılıyor, 4 iniş hazırlığı (uzanık). Gövde yönün kendi
   gerçek karesinden, bacaklar ortak aşama setinden (ayakta duruş <-> toplanmış
   zıplama bacakları arasında RIFE). Anahtar: pg_<zipla|ziplaa>_<yön>_<aşama>_0.
2) Nişan ara kareleri (tek kare; oyun 2 fizik karesi gösterir):
   koşu: pg_kos_nu/nd_<idx>_0, pg_kosa_fu/fd_<idx>_0 (iki satırın gövdelerinin
   ortası, bacaklar ortak), ayakta: pg_dur_nu_0 / pg_dur_nua_0 (yukarı çapraz
   gövde + ayakta bacaklar), havada: pg_<zipla|ziplaa>_<yu|uf|fd|da>_<aşama>_0.

    python3 gecis_uret.py BACAK_DIZINI [--atla-kosu]
"""
import argparse, json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ortak import *

ap = argparse.ArgumentParser()
ap.add_argument("bacak")
ap.add_argument("--atla-kosu", action="store_true")
arg = ap.parse_args()

capa_yol = os.path.join(UST_DIR, "capalar.json")
capalar = json.load(open(capa_yol))
YONLER = ["y", "u", "f", "d", "a"]
# yu (dikey silah <-> çapraz) ve da: RIFE silahı eriten kare verdi, elle de döndürülmedi; yok
ARA = ["uf", "fd"]
GOVDE_ALT = BEL + 10


def dikis(govde, bac, aralik=(BEL, BEL + 5)):
    en, rr = None, aralik[0]
    for r in range(aralik[0], aralik[1]):
        c = 0
        for y in (r - 1, r):
            c += ((govde[y, :, 3] > 0) ^ (bac[y, :, 3] > 0)).sum()
        if en is None or c < en:
            en, rr = c, r
    out = govde.copy()
    out[rr:] = bac[rr:]
    return temizle(out)


def bacak_kisim(a):
    b = a.copy()
    b[:BEL] = 0
    return b


# ---------------------------------------------------------------- zıplama
S = tuval("pg_08_0")
Z = tuval("pg_zipla_f_0")


def diz_topla(a, dy, dx, diz_alt=42, x0=25):
    """Ayakta duruş bacağının sağ (öndeki) bacağında bacak dy satır kısalır (diz yükselir,
    ayak yukarı çıkar) ve ayak aşağıdan yukarıya doğru artan şekilde dx px geriye eğilir.
    RIFE bu iki pozun arasında botu karartıyordu (kopuk, siyah leke); bu yüzden elle."""
    out = a.copy()
    alt = ZEMIN - 1
    out[diz_alt + 1:, x0:] = 0
    for y in range(diz_alt + 1, alt - dy + 1):
        satir = a[y + dy, x0:].copy()
        k = int(round(dx * (y - diz_alt) / max(alt - dy - diz_alt, 1)))
        out[y, x0:] = np.roll(satir, -k, axis=0)
    return out


# aşama 1: dizler toplanmaya başlar, aşama 3: açılıyor (ayak aşağı iniyor)
asamalar = [bacak_kisim(S),
            bacak_kisim(diz_topla(S, 3, 1)),
            bacak_kisim(Z),
            bacak_kisim(diz_topla(S, 2, 2)),
            bacak_kisim(S)]
# yön -> aşama -> kare (tuval)
zip_kareler = {}
for tur, kay in (("zipla", 0), ("ziplaa", -1)):
    for y in YONLER:
        g = tuval(f"pg_{tur}_{y}_0")
        # ateşli setin tuvali zaten 1 px solda; bacak aşamaları kos setindeki gibi (ateşsiz) üretildi
        for a in range(5):
            bac = kaydir(asamalar[a], kay)
            if a == 2 and y in "yuf":
                r = g.copy()                     # gerçek poz olduğu gibi
            else:
                r = dikis(g, bac)
            zip_kareler[(tur, y, a)] = r
            kaydet(f"pg_{tur}_{y}_{a}_0", r, capalar)
for tur in ("zipla", "ziplaa"):
    for a in range(5):
        for ad, (p, q) in zip(ARA, (("u", "f"), ("f", "d"))):
            A, B = zip_kareler[(tur, p, a)], zip_kareler[(tur, q, a)]
            pal = paletten([A, B], 0, GOVDE_ALT)
            govde = temizle(ara(A, B, 0.5, pal, 0, GOVDE_ALT))
            kaydet(f"pg_{tur}_{ad}_{a}_0", dikis(govde, A), capalar)
    print(tur, "tamam", flush=True)

# ------------------------------------------------------- ayakta nişan ara
for ad, govde_anahtar, dur in (("pg_dur_nu_0", "pg_kos_u_0_0", "pg_08_0"), ("pg_dur_nua_0", "pg_kosa_u_0_0", "pg_0b_0")):
    G = tuval(govde_anahtar)
    D = tuval(dur)
    kaydet(ad, dikis(G, D), capalar)

# ---------------------------------------------------------- koşu ara kareleri
if not arg.atla_kosu:
    seriler = {}
    for tur, sat in (("kos", "n"), ("kos", "u"), ("kos", "d"), ("kosa", "f"), ("kosa", "u"), ("kosa", "d")):
        seriler[(tur, sat)] = np.load(os.path.join(arg.bacak, f"seri_{tur}_{sat}.npy"))
    for tur, ana, hedefler in (("kos", "n", ("u", "d")), ("kosa", "f", ("u", "d"))):
        for h in hedefler:
            ad = ana + h
            for i in range(40):
                A, B = seriler[(tur, ana)][i], seriler[(tur, h)][i]
                pal = paletten([A, B], 0, GOVDE_ALT)
                govde = temizle(ara(A, B, 0.5, pal, 0, GOVDE_ALT))
                kaydet(f"pg_{tur}_{ad}_{i}_0", dikis(govde, A), capalar)
            print(tur, ad, "tamam", flush=True)

json.dump(capalar, open(capa_yol, "w"), indent=1, sort_keys=True)
