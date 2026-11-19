"""v5.36: koşu bacakları 8 gerçek kare -> 40 kare (K=5), yalnız bel altı.

Bacaklar bütün nişan satırlarında aynıdır (pg_kos_n / kosa'da çapaya göre 1 px
kaymış), bu yüzden bir kez üretilir ve her satırın gövdesiyle birleştirilir
(kosu_uret.py). Yöntem: RIFE (siluet + renk) ile ara kare, ardından:
  * yere basan ayak (temas aralıkları) doğrusal bir hedef izinde olsun diye
    bacak kalçadan ayağa doğru yatayda eğriltilir (ayak <= 1 px sapar),
  * zemine değmesi gereken karede ayak zemin satırına indirilir.
Çıktı: bacak40.npy (40,64,64,4) ve ayak.json (temas aralıkları ve ayak x'leri).

    python3 bacak_uret.py ÇIKTI_DİZİNİ
"""
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ortak import *

K = 5
N = 8 * K
# temas aralıkları (idx, 40'lık dizide; sonu dahil): B ayağı 35..50, A ayağı 15..30
YEDEK_UCUS = {12: 10}      # idx -> yerine konacak gerçek kare
TEMAS = {"B": list(range(35, 51)), "A": list(range(15, 31))}


def uret(cikti):
    os.makedirs(cikti, exist_ok=True)
    gercekler = [tuval(f"pg_kos_n_{i}_0") for i in range(8)]
    pal = paletten(gercekler, BEL)
    seri = []
    for i in range(8):
        a, b = gercekler[i], gercekler[(i + 1) % 8]
        for j in range(K):
            if j == 0:
                r = a.copy()
                r[:BEL] = 0
            else:
                r = temizle(ara(a, b, j / K, pal, BEL))
                # iki gerçek karenin 2 px yakınında olmayan piksel kaçaktır
                from scipy import ndimage
                yakin = ndimage.binary_dilation((a[:, :, 3] > 0) | (b[:, :, 3] > 0), iterations=2)
                r[~yakin, 3] = 0
            seri.append(r)
    seri = np.array(seri)
    np.save(os.path.join(cikti, "bacak_ham.npy"), seri)
    return seri


def indir(bacak, dy):
    """Bacak katmanını dy px aşağı (dy<0: yukarı) kaydırır; kalçada boşluk kalmasın
    diye dikiş satırı çoğaltılır."""
    out = np.zeros_like(bacak)
    if dy > 0:
        out[BEL + dy:] = bacak[BEL:TH - dy]
        out[BEL:BEL + dy] = bacak[BEL]
    elif dy < 0:
        out[BEL:TH + dy] = bacak[BEL - dy:]
    else:
        out = bacak.copy()
    return out


def duzelt(ham):
    """Temas karelerinde ayak hedef izine, uçuş karelerinde zeminin üstüne."""
    gercek_idx = {i * K: ham[i * K] for i in range(8)}
    hedef = {}
    for ad, aralik in TEMAS.items():
        for n in aralik:
            a = (n // K) * K
            b = a + K
            xa = ayak_x(gercek_idx[a % N])
            xb = ayak_x(gercek_idx[b % N])
            hedef[n % N] = xa + (xb - xa) * (n - a) / K
    out = np.array(ham)
    rapor = {}
    for n in range(N):
        if n % K == 0 and n in hedef:
            continue
        if n in hedef:
            t = hedef[n]
            pen = (int(CX + t - 4), int(CX + t + 4))
            x = ayak_x(ham[n], pen)
            r = None
            if x is not None and abs(x - t) <= 3:
                r = egrilt(ham[n], int(round(t - x)))
                x2 = ayak_x(r, pen)
                if x2 is None or abs(x2 - t) > 1.0:
                    r = None
            if r is None:
                # RIFE ayağı tutturamadı: en yakın gerçek kare, ayağı hedefe eğriltilmiş
                g = ((n + K // 2) // K * K) % N
                bg = ham[g]
                xg = ayak_x(bg)
                r = egrilt(bg, int(round(t - xg)))
                rapor[n] = "yedek"
            out[n] = temizle(r)
        else:
            # uçuş: ayak zeminde olmasın
            a = out[n]
            ys = np.nonzero((a[:, :, 3] > 0).any(axis=1))[0]
            if ys.max() >= ZEMIN - 1:
                out[n] = indir(a, -(ys.max() - (ZEMIN - 2)))
                rapor[n] = "yukari"
    # RIFE'ın çizim hatası verdiği (arka bacak kararıyor) kareler: en yakın gerçek kare, 1 px havada
    for n, g in YEDEK_UCUS.items():
        out[n] = indir(ham[g], -1)
        rapor[n] = "gercek%d" % g
    return out, hedef, rapor


if __name__ == "__main__":
    cikti = sys.argv[1]
    if len(sys.argv) > 2 and sys.argv[2] == "--ham":
        ham = np.load(os.path.join(cikti, "bacak_ham.npy"))
    else:
        ham = uret(cikti)
    seri, hedef, rapor = duzelt(ham)
    np.save(os.path.join(cikti, "bacak40.npy"), seri)
    sonuc = {}
    for n in range(N):
        x = ayak_x(seri[n], (int(CX + hedef[n] - 4), int(CX + hedef[n] + 4)) if n in hedef else None)
        sonuc[n] = x
        print(n, "hedef", round(hedef[n], 2) if n in hedef else "-", "olcum", x, rapor.get(n, ""))
    json.dump({"hedef": {str(k): v for k, v in hedef.items()}, "temas": TEMAS}, open(os.path.join(cikti, "ayak.json"), "w"))
    from PIL import Image
    sh = Image.new("RGBA", (TW * 10, 34 * 4), (40, 44, 60, 255))
    for n in range(N):
        im = Image.fromarray(seri[n][28:62])
        sh.paste(im, ((n % 10) * TW, (n // 10) * 34), im)
    sh.resize((sh.width * 2, sh.height * 2), Image.NEAREST).save(os.path.join(cikti, "bacak40.png"))
