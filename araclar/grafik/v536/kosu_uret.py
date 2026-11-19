"""v5.36: oyuncu (KOMANDO, pg) koşu kareleri: 40 kare / satır.

Gövde (kollar, silah): satırın kendi gerçek kareleri arasında RIFE ara karesi.
Bacaklar: bacak_uret.py'nin bacak40.npy dosyası (bütün satırlarda ortak;
ateşli "kosa" setinde çapaya göre 1 px solda). Gövde ile bacak arasındaki dikiş,
iki katmanın en iyi uyuştuğu satırda seçilir. 2. palet (altın parlama):
gerçek karelerdeki renk eşlemesinden.

Satırlar: kos n/u/d, kosa f/u/d (oyunun kullandıkları). Eski y/a satırları
ve 24'lük eski kareler silinir.

    python3 kosu_uret.py BACAK_DIZINI [--onizle DIZIN]
"""
import argparse, glob, json, os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ortak import *

K = 5
N = 8 * K
GRUPLAR = [("kos", "n"), ("kos", "u"), ("kos", "d"), ("kosa", "f"), ("kosa", "u"), ("kosa", "d")]
DIKIS_ARALIK = {"n": (BEL, BEL + 1), "f": (BEL, BEL + 1), "u": (BEL, BEL + 1), "d": (BEL, BEL + 5)}
GOVDE_ALT = BEL + 10        # gövde RIFE'ı bu satıra kadar
GHOST_ESIK = 90             # bkz. aşağıdaki kötü kare ayıklaması

ap = argparse.ArgumentParser()
ap.add_argument("bacak")
ap.add_argument("--onizle", default="")
ap.add_argument("--devam", action="store_true", help="bacak dizinindeki hazır seri_*.npy gövde serilerini yeniden kullan")
arg = ap.parse_args()

bacak = np.load(os.path.join(arg.bacak, "bacak40.npy"))
capa_yol = os.path.join(UST_DIR, "capalar.json")
capalar = json.load(open(capa_yol))

# eski koşu karelerini sil
for yol in glob.glob(os.path.join(UST_DIR, "pg_kos_*")) + glob.glob(os.path.join(UST_DIR, "pg_kosa_*")):
    os.remove(yol)
for k in [k for k in capalar if k.startswith(("pg_kos_", "pg_kosa_"))]:
    del capalar[k]


def dikis(govde, bac, aralik):
    """govde ve bac aynı tuvalde; en uyumlu dikiş satırı r: govde[:r] + bac[r:]."""
    en, rr = None, aralik[0]
    for r in range(aralik[0], aralik[1]):
        c = 0
        for y in (r - 1, r):
            a = govde[y, :, 3] > 0
            b = bac[y, :, 3] > 0
            c += (a ^ b).sum()
        if en is None or c < en:
            en, rr = c, r
    out = govde.copy()
    out[rr:] = bac[rr:]
    return out


onizle = []
for tur, sat in GRUPLAR:
    g0 = [tuval(f"pg_{tur}_{sat}_{i}_0") for i in range(8)]
    g1 = [tuval(f"pg_{tur}_{sat}_{i}_1") for i in range(8)]
    pal = paletten(g0, 0, GOVDE_ALT)
    es = {}
    for a, b in zip(g0, g1):
        m = a[:, :, 3] > 0
        for c0, c1 in zip(a[m][:, :3], b[m][:, :3]):
            es[tuple(c0)] = tuple(c1)
    kaydirma = -1 if tur == "kosa" else 0
    seri = []
    hazir = os.path.join(arg.bacak, f"seri_{tur}_{sat}.npy")
    if arg.devam and os.path.exists(hazir):
        seri = list(np.load(hazir))
    for i in range(8 if not seri else 0):
        for j in range(K):
            n = i * K + j
            if j == 0:
                r = g0[i].copy()
            else:
                govde = temizle(ara(g0[i], g0[(i + 1) % 8], j / K, pal, 0, GOVDE_ALT))
                bac = kaydir(bacak[n], kaydirma)
                r = dikis(govde, bac, DIKIS_ARALIK[sat])
                r = temizle(r)
            seri.append(r)
    # RIFE'ın kolları / silahı eriten (bulanık, karanlık) kareleri: normal ara karelerin gerçek
    # karelerden farkı ~0-30 piksel; 90'ı aşanlar en yakın gerçek gövdeyle değiştirilir
    kotu = []
    for n in range(N):
        if n % K == 0:
            continue
        a, b = (n // K) * K, ((n // K + 1) * K) % N
        f = seri[n][:BEL]
        fark = min(int((f != seri[a][:BEL]).any(axis=2).sum()), int((f != seri[b][:BEL]).any(axis=2).sum()))
        if fark > GHOST_ESIK:
            yakin = g0[(n // K + (1 if (n % K) * 2 >= K else 0)) % 8]
            seri[n] = temizle(dikis(yakin, kaydir(bacak[n], kaydirma), DIKIS_ARALIK[sat]))
            kotu.append(n)
    if kotu:
        print("  gerçek gövdeyle değiştirilen kareler:", kotu)
    for n, r in enumerate(seri):
        kaydet(f"pg_{tur}_{sat}_{n}_0", r, capalar)
        r1 = r.copy()
        m = r1[:, :, 3] > 0
        r1[m, :3] = [es.get(tuple(c), tuple(c)) for c in r1[m][:, :3]]
        kaydet(f"pg_{tur}_{sat}_{n}_1", r1, capalar)
    np.save(os.path.join(arg.bacak, f"seri_{tur}_{sat}.npy"), np.array(seri))
    onizle.append(seri)
    json.dump(capalar, open(capa_yol, "w"), indent=1, sort_keys=True)
    print(tur, sat, "tamam", flush=True)

json.dump(capalar, open(capa_yol, "w"), indent=1, sort_keys=True)
if arg.onizle:
    os.makedirs(arg.onizle, exist_ok=True)
    for g, seri in enumerate(onizle):
        s = Image.new("RGBA", (TW * 10, TH * 4), (40, 44, 60, 255))
        for n, r in enumerate(seri):
            im = Image.fromarray(r)
            s.paste(im, ((n % 10) * TW, (n // 10) * TH), im)
        s.resize((s.width * 2, s.height * 2), Image.NEAREST).save(os.path.join(arg.onizle, f"seri_{g}.png"))
