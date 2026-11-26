"""v5.45: yeni Mavi Komando (KOMANDO / pg_*) karelerini uretir: assets/v545/oyuncu/ + capalar.json + harita.json,
oyun/oyuncu/kos_faz.gd (16 karelik kosu faz tablosu), namlu tablolari ve HUD portresi.

Ham kareler (ad_N): dur (6, ek sayfa nefes), ates (6, ana sayfa SHOOT; alev silindi), yukari (4, dik yukari nisan),
cu (4, ana sayfa "AIM UP" = capraz yukari), cc (6, "AIM DIAGONAL UP"), da (4, capraz asagi nisan), kos (16, kosu_a.gif),
kdr (8, capraz asagi kosu), kosu (16, kompozit: capraz yukari govde + kosu bacaklari), kosd (16, kompozit: capraz asagi
kosu govdesi + kosu bacaklari), zp (zipla), atil, vurul, olum, tirman, yat, yates, yuz (yuzme), comel.
harita.json: oyunun "pg_*" anahtarlari -> ham kare (OyuncuGorunum mantigi ayni; Sprites bu haritayi ESKI_MAVI_V545 false
iken yukler ve eski pg_* karelerini kaldirir: eski + yeni karisimi olmaz).

Kosu kaynagi karari: ana sayfadaki 11 kucuk kare (ayak x'i govdeye gore ilerlemiyor, silah kucuk, 1 px kenar bozuk) ile
kosu_a.gif (16 kare, oyun olcegine 2x daha cok kaynak pikseli) karsilastirildi; GIF secildi: ayni olcekte daha net,
silah ek sayfadaki ayakta karelerle ayni boyut. Ayak kilidi: 16 kare x 2 fizik karesi (32 px dongu) + DX.

    python3 v545.py                      # her seyi yazar
    python3 v545.py --kontak DIZIN       # ham kare kontak sayfalari
"""
import json
import os
import random
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

AD = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AD)
sys.path.insert(0, os.path.join(AD, "..", "v543"))
import uret  # noqa: E402
from uret import AYAK, ortak  # noqa: E402

KOK = uret.KOK
CIKTI = os.path.join(KOK, "assets/v545/oyuncu")
KOS_N = 8
PAL_JSON = os.path.join(AD, "palet.json")


def eski_merkez(adlar):
    import oyuncu_ek
    return oyuncu_ek.ref_merkez(None, adlar)


def kompozit(ust, alt, kesim=-4):
    """ust ve alt (arr, capa): capalar cakisir; capanin `kesim` px alti (y >= kesim) alttan, ustu ustten."""
    (ua, uc), (aa, ac) = ust, alt
    sol = max(uc[0], ac[0])
    sag = max(ua.shape[1] - uc[0], aa.shape[1] - ac[0])
    yst = max(uc[1], ac[1])
    yal = max(ua.shape[0] - uc[1], aa.shape[0] - ac[1])
    out = np.zeros((yst + yal, sol + sag, 4), np.uint8)
    for (a, c, sel) in ((ua, uc, "ust"), (aa, ac, "alt")):
        y0, x0 = yst - c[1], sol - c[0]
        for yy in range(a.shape[0]):
            ry = yy - c[1]
            if (sel == "ust" and ry >= kesim) or (sel == "alt" and ry < kesim):
                continue
            out[y0 + yy, x0:x0 + a.shape[1]] = np.where(a[yy][:, 3:4] > 0, a[yy], out[y0 + yy, x0:x0 + a.shape[1]])
    return out, (sol, yst)


def yeni_kareler():
    """v5.52: kullanicinin capraz yukari sayfasi (cz: ayakta 4, ck: capraz yukari kosu 8) ve ayaklari yere basan duz kosu
    (ks, 8). Olcek: ayakta boy 46 px (cz ve ks medyan boy), ck: miğfer genisligi cz ile ayni (kosu kareleri egilik, boy olcmez).
    Ayakta: ayak cizgisi capanin AYAK px alti (zemine); kosu: her karenin en alt pikseli zemine (kos GIF'i gibi)."""
    import kes2
    n = kes2.kareler()
    S = {}
    for ad in ("cz", "ks"):
        S[ad] = uret.AYAK_BOY / float(np.median([uret.boy(c[1]) for c in n[ad]]))
    S["ck"] = np.median([uret.kask_gen(c[0], c[1]) for c in n["cz"]]) * S["cz"] / float(
        np.median([uret.kask_gen(c[0], c[1]) for c in n["ck"]]))
    F = {}
    for ad in ("cz", "ck", "ks"):
        satir = uret.uret_satir(n[ad], S[ad], "yer", None, None, zemine=(ad == "cz"))
        for i, (a, cp) in enumerate(satir):
            F["%s_%d" % (ad, i)] = (a, cp)
    return F, S


def uret_tum():
    k, o = uret.hepsi()
    F = {}

    def ekle(ad, satir):
        for i, (a, cp) in enumerate(satir):
            F["%s_%d" % (ad, i)] = (a, cp)

    def yer(anahtar, olcek, zemine=True, ust=3, kendi=False):
        h = k[anahtar]
        z = None if kendi else uret.zemin_abs(h, ust)
        return uret.uret_satir(h, olcek, "yer", z, None, zemine=zemine)

    ekle("dur", yer("ek_bekle", o["ek"]))
    ekle("ates", yer("ana_ates", o["ana"]))
    ekle("yukari", yer("ek_yukari", o["ek"]))
    ekle("da", yer("ek_asagi", o["ek"]))
    ekle("kdr", yer("ek_kosd", o["ek"], zemine=False, ust=4))
    ekle("atil", yer("ana_atil", o["ana"], zemine=False, ust=3))
    ekle("vurul", yer("ana_vurul", o["ana"]))
    ekle("olum", yer("ana_olum", o["ana"], zemine=False, ust=3))
    ekle("tirman", yer("ana_merdiven", o["ana"], zemine=False, ust=4))
    ekle("yat", yer("ana_yat", o["ana"]))
    ekle("yates", yer("ana_yatates", o["ana"]))
    ekle("comel", yer("ana_comel", o["ana"]))
    ekle("yuz", uret.uret_satir(k["ana_yuz"], o["ana"], "ust", None, None))
    mk = eski_merkez(["pg_zipla_f_%d_0" % i for i in range(5)])
    ekle("zp", uret.uret_satir(k["ana_zipla"], o["ana"], "hava", None, None, merkez_k=mk))
    # takla (v5.45, takla_b.gif 16 kare): 0-2 comelme, 3-6 yukselis, 7-10 takla (top), 11-14 dusus, 15 inis. Kosu GIF'iyle
    # ayni olcek. Yer kareleri (0, 1, 2, 15): ayak cizgisi capanin AYAK px alti. Hava kareleri: govde kutle merkezi, ayakta
    # kare 0 / 15 ile ayni noktada (capaya gore); x: doygun piksellerin ortalamasi.
    tk = k["gif_takla"]
    yer_i = [0, 1, 2, 15]
    yer_s = dict(zip(yer_i, uret.uret_satir([tk[i] for i in yer_i], o["gif"], "yer", None, None, zemine=True)))
    ys0 = []
    for i in (0, 15):
        a, cp = yer_s[i]
        yy, xx = np.nonzero(a[:, :, 3] > 0)
        ys0.append((xx.mean() - cp[0], yy.mean() - cp[1]))
    mk = (float(np.mean([v[0] for v in ys0])), float(np.mean([v[1] for v in ys0])))
    for i in range(16):
        F["tk_%d" % i] = yer_s[i] if i in yer_s else uret.uret_satir([tk[i]], o["gif"], "hava", None, None, merkez_k=mk, x_mod="tum")[0]
    # v5.52: capraz yukari ayakta (cz 4) + kosu (ck 8) ve duz kosu (ks 8, ayaklari yere basan cizim): kompozit gerekmez.
    # Capraz asagi kosu: kdr govdesi + ks bacaklari (8 kare, ayni faz).
    Fy, _ = yeni_kareler()
    F.update(Fy)
    for i in range(KOS_N):
        F["kosd_%d" % i] = kompozit(F["kdr_%d" % (i * 8 // KOS_N)], F["ks_%d" % i])
    for i in range(3):
        del F["yukari_%d" % i]          # capraz yukari ayakta kareleri artik cz (yukari_3 = dik yukari kalir)
    return F, k, o


def snap(F):
    # v5.52: palet SABIT (palet.json, 40 renk: silah_boya.gdshader / gorunum.gd tablolari ayni kalir); yeni kareler (cz / ck /
    # ks) ve tum eski kareler bu 40 renge oturur. (v5.45 paleti pg_palet() + palet_genislet ile uretilmisti.)
    P = json.load(open(PAL_JSON))
    pal, ek = [tuple(c) for c in P["palet"]], [tuple(c) for c in P["ek"]]
    for ad, (a, cp) in list(F.items()):
        F[ad] = (ortak.palete_oturt(a.copy(), pal), cp)
    return F, pal, ek


# ------------------------------------------------------------------ harita ----
def harita_yap():
    H = {}

    def al(anahtar, ham):
        H[anahtar] = ham

    for i in range(6):
        al("pg_bekle_%d" % i, "dur_%d" % i)
        al("pg_ates_%d" % i, "ates_%d" % i)
    al("pg_ates_6", "ates_4")
    al("pg_ates_7", "ates_5")
    for k in ("pg_08_0", "pg_02_0", "pg_03_0"):
        al(k, "dur_0")
    al("pg_0b_0", "dur_0")
    # v5.52: capraz yukari ayakta (yukari_0..2 ve gecis kareleri) = cz (kullanicinin capraz_yukari.png sayfasi); dik yukari = yukari_3
    for i in range(3):
        al("pg_yukari_%d" % i, "cz_%d" % i)
    al("pg_yukari_3", "yukari_3")
    al("pg_18_0", "yukari_3")
    al("pg_19_0", "yukari_3")
    al("pg_dur_nu_0", "cz_1")
    al("pg_dur_nua_0", "cz_2")
    for k, h in (("pg_yatis_0", "yat_0"), ("pg_yatis_1", "yates_1"), ("pg_yatis_2", "yat_1"), ("pg_yatis_3", "yat_2"),
                 ("pg_16_0", "yat_0"), ("pg_17_0", "yates_1"), ("pg_23_0", "yat_0"), ("pg_24_0", "yates_1")):
        al(k, h)
    # kosu: 8 kare; n / f -> ks (duz), u -> ck (capraz yukari), d -> kosd (ates ve gecis varyantlari ayni kareler: namlu alevi oyunun)
    for i in range(KOS_N):
        for on, satir, ham in (("kos", "n", "ks"), ("kosa", "f", "ks"), ("kosa", "n", "ks"), ("kos", "f", "ks"),
                               ("kos", "u", "ck"), ("kosa", "u", "ck"), ("kos", "nu", "ck"), ("kosa", "fu", "ck"),
                               ("kos", "d", "kosd"), ("kosa", "d", "kosd"), ("kos", "nd", "kosd"), ("kosa", "fd", "kosd")):
            al("pg_%s_%s_%d_0" % (on, satir, i), "%s_%d" % (ham, i))
    # ziplama: takla (ileri) 8 anahtar
    for n in range(16):
        al("pg_takla_%d" % n, "tk_%d" % n)
    # havada nisan yonleri: 5 bacak asamasi
    f_asama = ["zp_1", "zp_2", "zp_3", "zp_5", "zp_5"]
    yon_kare = {"y": "yukari_3", "yu": "cz_2", "u": "cz_1", "uf": "cz_0", "fd": "da_1", "d": "da_2",
                "da": "da_3", "a": "da_3"}
    for ad in ("zipla", "ziplaa"):
        for s in range(5):
            al("pg_%s_f_%d_0" % (ad, s), f_asama[s])
            for yon, h in yon_kare.items():
                al("pg_%s_%s_%d_0" % (ad, yon, s), h)
    al("pg_01_0", "zp_5")
    al("pg_04_0", "atil_3")
    for i in range(5):
        al("pg_atil_%d" % i, "atil_%d" % i)
    for i in range(3):
        al("pg_sendele_%d" % i, "vurul_%d" % (i + 1))
    for i in range(4):
        al("pg_hasar_%d" % i, "vurul_%d" % i)
    # olum: 12 anahtar (1-6 savrulma, 7-8 carpma, 9-11 yatis)
    for n, h in enumerate(["olum_0", "olum_0", "olum_0", "olum_1", "olum_1", "olum_2", "olum_2", "olum_3", "olum_3",
                           "olum_4", "olum_5", "olum_6"]):
        al("pg_olum_%d" % n, h)
    for i in range(8):
        al("pg_tirman_%d" % i, "tirman_%d" % i)
    for i in range(4):
        al("pg_merdiven_%d_0" % i, "tirman_%d" % (i * 2))
    al("pg_merdiven_ates_0", "ates_1")
    al("pg_merdiven_ates_1", "ates_4")
    for i in range(8):
        al("pg_yuz_%d" % i, "yuz_%d" % i)
    for k in ("pg_25_0", "pg_26_0", "pg_29_0", "pg_2b_0"):
        al(k, "yuz_0")
    for k in ("pg_27_0", "pg_28_0"):
        al(k, "yuz_2")
    al("pg_2a_0", "yukari_3")
    return H


# ---------------------------------------------------------------- ayak kilidi ----
def ayak_liste(a, cp):
    """Zemine degen ayaklar: [(x, yukseklik)] (yukseklik 0 = zeminde); x capaya gore (sagi bakarken)."""
    op = a[:, :, 3] > 0
    b = np.where(op.any(1))[0].max()
    sub = op[max(0, b - 7):b + 1]
    xs = np.nonzero(sub.any(0))[0]
    kum, bas, onc = [], xs[0], xs[0]
    for x in xs[1:]:
        if x - onc > 2:
            kum.append((bas, onc))
            bas = x
        onc = x
    kum.append((bas, onc))
    out = []
    for c0, c1 in kum:
        ys = np.nonzero(op[:, c0:c1 + 1].any(1))[0].max()
        out.append(((c0 + c1) / 2.0 + 0.5 - cp[0], int(ys + 1 - cp[1] - 18)))
    return out


def faz_tablo(ay, holds, C, tur=6):
    """Greedy: her fizik karesinde zemindeki ayagi dunyada sabit tutan dx (|dx| <= C). Doner: idx, dx (son donguden)."""
    n = len(ay)
    idx = []
    for i, h in enumerate(holds):
        idx += [i] * h
    L = len(idx)
    W = None
    dxs = []
    for t in range(L * tur):
        i = idx[t % L]
        cand = [f for f in ay[i] if f[1] >= -1]
        dx = 0
        if cand:
            if W is not None:
                best = min(cand, key=lambda f: abs(W - (t + f[0])))
                err = W - (t + best[0])
                if abs(err) <= 6:
                    dx = int(np.clip(round(err), -C, C))
                else:
                    W = None
            if W is None:
                best = max(cand, key=lambda f: (f[1], f[0]))
                W = t + best[0]
        else:
            W = None
        dxs.append(dx)
    return idx, dxs[L * (tur - 1):]


def kayma_olc(ay, idx, dx, tur=8, esik=5):
    """Tabloyla ayak kaymasi: ardisik karelerde en yakin zemin ayagi (<= esik) bir temas; kayma = temas boyunca dunya x (maks - min).
    Doner: (maks, ort, sayi)."""
    L = len(idx)
    aktif = []
    bit = []
    for t in range(L * tur):
        i, d = idx[t % L], dx[t % L]
        cand = [t + f[0] + d for f in ay[i] if f[1] >= -1]
        yeni = []
        for w in cand:
            e = None
            for a in aktif:
                if abs(w - a[0]) <= esik and (e is None or abs(w - a[0]) < abs(w - e[0])):
                    e = a
            if e is not None:
                e[0] = w
                e[1] = min(e[1], w)
                e[2] = max(e[2], w)
                e[3] += 1
                yeni.append(e)
            else:
                yeni.append([w, w, w, 1])
        for a in aktif:
            if a not in yeni:
                bit.append(a)
        aktif = yeni
    bit += aktif
    s = [a[2] - a[1] for a in bit if a[3] >= 3]
    s = s[2:-2] if len(s) > 6 else s
    return max(s), sum(s) / len(s), len(s)


def faz_uret(F):
    """v5.52: duz kosu (ks, 8 kare) ve capraz yukari kosu (ck, 8 kare) AYNI faza baglanir: ayni kare sureleri (holds) ve ayni
    kare sirasi, ama her biri kendi yatay duzeltme (DX) tablosuyla (ayak kilidi). Boylece kosu sirasinda nisan yonu degisince
    faz kesilmez. Kare sureleri (2..5 fizik karesi, dongu ~30 px) iki kosunun ortak kaymasini en aza indirir.
    Doner: idx, dx_duz, dx_capraz, (maks, ort) duz, (maks, ort) capraz, rapor (dict)."""
    ayd = [ayak_liste(*F["ks_%d" % i]) for i in range(KOS_N)]
    ayu = [ayak_liste(*F["ck_%d" % i]) for i in range(KOS_N)]
    C = 4

    def puan(holds):
        tot, res = 0.0, []
        for ay in (ayd, ayu):
            idx, dx = faz_tablo(ay, holds, C)
            m, ort, n = kayma_olc(ay, idx, dx)
            tot += m * 10 + ort * 2
            res.append((idx, dx, m, ort, n))
        return tot + abs(sum(holds) - 30) * 0.05, res

    en, ep, er = None, 1e9, None
    for tohum in (1, 2, 3):
        rnd = random.Random(552 + tohum)
        h = [3] * KOS_N
        p0, r0 = puan(h)
        for _ in range(2500):
            g = list(h)
            for _ in range(rnd.choice((1, 2, 3))):
                j = rnd.randrange(KOS_N)
                g[j] = max(2, min(5, g[j] + rnd.choice((-1, 1))))
            pg, rg = puan(g)
            if pg < p0:
                h, p0, r0 = g, pg, rg
        if p0 < ep:
            en, ep, er = h, p0, r0
    (idx, dxd, md, od, nd), (_, dxu, mu, ou, nu) = er
    # karsilastirma: capraz kosu duz kosunun DX tablosunu kullansaydi (tek tablo)
    m1, o1, _ = kayma_olc(ayu, idx, dxd)
    # eski 16 karelik GIF kosusu (v5.45): maks 1.5, ort 0.62 (v545.py v5.45 ciktisi)
    print("kos faz: holds", en, "dongu", sum(en))
    print("  duz kosu (ks)     maks kayma %.1f ort %.2f (%d temas)" % (md, od, nd))
    print("  capraz kosu (ck)  maks kayma %.1f ort %.2f (%d temas); duz tablosunu paylasirsa: maks %.1f ort %.2f" % (mu, ou, nu, m1, o1))
    return idx, dxd, dxu, (md, od), (mu, ou)


def kos_faz_yaz(idx, dx, dxu):
    gd = '''## v5.45 / v5.52: koşu faz tablosu (araclar/grafik/v545/v545.py üretir, elle değiştirme).
## v5.52: düz koşu (ks, kullanıcının "ayakları yere basan" 8 karelik çizimi) ve çapraz yukarı koşu (ck, 8 kare) AYNI faza
## bağlıdır (aynı kare sırası ve süreleri; koşarken nişan değişince faz kesilmez). Her fizik karesi (60 px/s = kare başına 1 px)
## için koşu döngüsünden hangi karenin gösterileceği (IDX) ve çizimin yatay düzeltmesi: DX düz koşu (ve çapraz aşağı koşu),
## DX_U çapraz yukarı koşu. Yere basan ayak temas boyunca dünyaya göre sabit kalır (ölçülen en çok kayma v545.py çıktısında /
## DEGISIKLIKLER.txt). v5.45 koşusu (kosu_a.gif, 16 kare, 40 px döngü) bu tabloyla değişti.
## ESKI_MAVI_V545 true ise v5.36 tablosu (40 kare, 52 px) kullanılır.
class_name KosFaz
extends RefCounted

const ESKI := OyuncuGorunum.ESKI_MAVI_V545
const KARE := 40 if ESKI else %(kare)d
const DONGU := 52 if ESKI else %(dongu)d
const IDX_ESKI := [0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 15, 16, 17, 17, 18, 18, 19, 19, 20, 21, 21, 22, 22, 23, 24, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 39]
const DX_ESKI := [0, 0, -1, 0, 0, 0, -1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, -1, 0, 0, 0, 0, 0, 0, -1, 0, 0, 0, 0, -1, 0, 0, -1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
const IDX_YENI := [%(idx)s]
const DX_YENI := [%(dx)s]
const DX_U := [%(dxu)s]
## Temas başlangıç kareleri ve "iki ayak altta" duruş kareleri (yalnız eski 40 karelik tablo).
const DURUS := [0, 20]


## Faz sırası için çizim düzeltmesi.
static func dx(faz: int) -> int:
	return DX_ESKI[posmod(faz, DONGU)] if ESKI else DX_YENI[posmod(faz, DONGU)]


## Faz sırası (0..DONGU-1) için kare.
static func kare(faz: int) -> int:
	return IDX_ESKI[posmod(faz, DONGU)] if ESKI else IDX_YENI[posmod(faz, DONGU)]


## Çapraz yukarı koşu (ck) için faz sırasının çizim düzeltmesi (kare: kare(faz), düz koşuyla aynı).
static func dx_u(faz: int) -> int:
	return 0 if ESKI else DX_U[posmod(faz, DONGU)]


## Verilen kareye (ileri yönde) en yakın fazın sırası.
static func faz_bul(k: int) -> int:
	var en := 0
	var fark := 1000
	for i in DONGU:
		var d: int = posmod(kare(i) - k, KARE)
		if d < fark:
			fark = d
			en = i
	return en
''' % {"kare": KOS_N, "dongu": len(idx), "idx": ", ".join(str(v) for v in idx), "dx": ", ".join(str(v) for v in dx),
          "dxu": ", ".join(str(v) for v in dxu)}
    open(os.path.join(KOK, "oyun/oyuncu/kos_faz.gd"), "w").write(gd)


# ------------------------------------------------------------------- namlu ----
def namlu_ucu(a, cp, yon, ymax=4):
    """Silahin (gri / koyu metal, dusuk doygunluk) nisan yonundeki en uc noktasi + 2 px; ayaga gore (sagi bakarken)."""
    rgb = a[:, :, :3].astype(float)
    op = a[:, :, 3] > 0
    s = uret.doyum(rgb)
    lum = rgb.mean(-1)
    gri = op & (s < 0.22) & (lum > 45)
    gri[int(cp[1] + ymax) + 1:] = False        # bot / bacak grileri silah sayilmaz
    ys, xs = np.nonzero(gri)
    p = xs * yon[0] + ys * yon[1]
    j = np.argmax(p)
    ux, uy = xs[j] + 0.5 + 2 * yon[0], ys[j] + 0.5 + 2 * yon[1]
    return ux - cp[0], uy - cp[1] - AYAK


def namlu_tablo(F):
    d2 = 0.70710678

    def ort(adlar, yon, ymax=4):
        v = np.array([namlu_ucu(*F[a], yon, ymax) for a in adlar])
        return [round(float(v[:, 0].mean()), 1), round(float(v[:, 1].mean()), 1)]

    T = {}
    T["0,0"] = T["0,2"] = T["0,3"] = ort(["yukari_3"], (0, -1))
    T["1,1"] = ort(["ck_%d" % i for i in range(KOS_N)], (d2, -d2))
    T["1,0"] = ort(["cz_%d" % i for i in range(3)], (d2, -d2))       # ayakta (gecis kareleri cz_0..2)
    T["1,2"] = T["1,3"] = ort(["cz_1"], (d2, -d2))                    # havada (cz_1) / suda
    T["2,0"] = ort(["dur_%d" % i for i in range(6)], (1, 0))
    T["2,1"] = ort(["ks_%d" % i for i in range(KOS_N)], (1, 0))
    T["2,2"] = ort(["tk_%d" % i for i in (3, 4, 5, 6, 11, 12, 13, 14)], (1, 0))   # havada ileri ates: silah duz takla kareleri
    T["2,3"] = ort(["yuz_%d" % i for i in range(8)], (1, 0))
    T["2,4"] = ort(["ates_1", "ates_4"], (1, 0))
    T["3,1"] = ort(["kosd_%d" % i for i in range(KOS_N)], (d2, d2))
    T["3,0"] = T["3,2"] = T["3,3"] = ort(["da_2"], (d2, d2))
    T["4,0"] = ort(["yat_%d" % i for i in range(3)], (1, 0), 99)
    T["5,0"] = ort(["yates_1"], (1, 0), 99)
    T["6,2"] = ort(["da_3"], (0.3, 0.95), 12)
    return T


# --------------------------------------------------------------------- portre ----
def portre_yaz(F):
    """HUD portresi 18x16: ayakta karenin miğfer + omuz bolgesi; 2. oyuncu: mavi -> yesil, kirmizi -> sari (shader ikinci)."""
    import colorsys
    a, cp = F["dur_0"]
    op = a[:, :, 3] > 0
    ys = np.nonzero(op.any(1))[0]
    y0 = ys.min()
    # miğfer ortasi: ust 12 satirda doygun mavi piksellerin x ortalamasi
    mavi = (a[y0:y0 + 12, :, 2] > a[y0:y0 + 12, :, 0] + 40) & op[y0:y0 + 12]
    cx = int(round(np.nonzero(mavi.any(0))[0].mean()))
    x0 = cx - 9
    pk = np.zeros((16, 18, 4), np.uint8)
    for yy in range(16):
        for xx in range(18):
            sy, sx = y0 - 1 + yy, x0 + xx
            if 0 <= sy < a.shape[0] and 0 <= sx < a.shape[1]:
                pk[yy, xx] = a[sy, sx]
    pk2 = pk.copy()
    for yy in range(16):
        for xx in range(18):
            r, g, b, al = pk[yy, xx]
            if al == 0:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if s > 0.22:
                if 0.5 < h < 0.8:
                    h -= 0.27
                elif h < 0.06 or h > 0.93:
                    h = 0.12
            rr, gg, bb = colorsys.hsv_to_rgb(h % 1.0, s, v)
            pk2[yy, xx] = (round(rr * 255), round(gg * 255), round(bb * 255), 255)
    d = os.path.join(KOK, "assets/v36/hud")
    Image.fromarray(pk).save(os.path.join(d, "portre_pgn.png"))
    Image.fromarray(pk2).save(os.path.join(d, "portre_pgn_2.png"))


# --------------------------------------------------------------------- kayit ----
def kaydet(F, H):
    os.makedirs(CIKTI, exist_ok=True)
    for f in os.listdir(CIKTI):
        if f.endswith(".png") or f.endswith(".json"):
            os.remove(os.path.join(CIKTI, f))
    cap = {}
    for ad, (a, cp) in F.items():
        Image.fromarray(a).save(os.path.join(CIKTI, ad + ".png"))
        cap[ad] = [int(cp[0]), int(cp[1])]
    json.dump(cap, open(os.path.join(CIKTI, "capalar.json"), "w"), indent=0, sort_keys=True)
    json.dump(H, open(os.path.join(CIKTI, "harita.json"), "w"), indent=0, sort_keys=True)


def kontak(F, dizin):
    os.makedirs(dizin, exist_ok=True)
    gruplar = {}
    for ad in F:
        on = ad.rsplit("_", 1)[0]
        gruplar.setdefault(on, []).append(ad)
    sirali = list(gruplar)
    for j in range(0, len(sirali), 4):
        sat = []
        for on in sirali[j:j + 4]:
            sat.append([F[a] for a in sorted(gruplar[on], key=lambda s: int(s.rsplit("_", 1)[1]))])
        uret.kontak_yaz(sat, os.path.join(dizin, "ham_%d.png" % (j // 4 + 1)), 3)
    print(sirali)


if __name__ == "__main__":
    F, k, o = uret_tum()
    F, PAL, EK = snap(F)
    print("palet", len(PAL), "ek", EK)
    if len(sys.argv) > 2 and sys.argv[1] == "--kontak":
        kontak(F, sys.argv[2])
    else:
        H = harita_yap()
        for v in H.values():
            assert v in F, v
        idx, dx, dxu, _, _ = faz_uret(F)
        kaydet(F, H)
        kos_faz_yaz(idx, dx, dxu)
        portre_yaz(F)
        print(json.dumps(namlu_tablo(F)))
