#!/usr/bin/env python3
"""RASTGELE KOŞU odaları: bölüm metinlerinden (levels/bolumN.txt) kesit alıp oyun/kosu/kesitler.json yazar.
Bölüm metinleri yayın paketine girmez, oyun yalnız bu dosyayı okur. `--denetle`: dosya güncel mi bakar.

Kesit: (bölüm, ilk sütun, son sütun). İlk ve son sütun düz, üstü açık zemin olmalı; oyun iki uca bu sütunun
zeminini uzatır. Asansör, kayan platform, bayrak ve (düz odada) patron harfleri atılır. Yeni kesitten sonra
testler/kosu.tscn her kesidin baştan sona (düz ve aynalı) geçildiğini sınar."""
import json, os, sys

KOK = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CIKTI = os.path.join(KOK, "oyun/kosu/kesitler.json")

ODA = [
    (1, 6, 62), (1, 58, 108), (1, 104, 158), (2, 78, 136), (2, 131, 178), (3, 4, 51), (3, 55, 94), (3, 152, 226),
    (4, 2, 60), (4, 49, 100), (4, 128, 180), (4, 167, 222), (5, 3, 66), (5, 63, 112), (5, 120, 172), (5, 174, 232),
    (6, 4, 66), (6, 58, 109), (6, 94, 146), (6, 162, 222), (7, 3, 60), (7, 72, 126), (7, 140, 198),
    (9, 18, 76), (9, 62, 118), (9, 102, 152), (9, 160, 214), (10, 2, 58), (10, 64, 132), (10, 141, 200),
    (11, 2, 59), (11, 57, 118), (11, 160, 204), (11, 178, 224), (12, 2, 58), (12, 48, 97), (12, 74, 126), (12, 136, 196),
    (13, 17, 72), (13, 62, 122), (13, 110, 168), (13, 160, 202), (14, 2, 56), (14, 52, 103), (14, 88, 134), (14, 141, 194),
    (15, 2, 58), (15, 46, 104), (15, 116, 162), (15, 147, 188), (16, 2, 44), (16, 36, 84), (16, 70, 124), (16, 142, 184),
    (16, 176, 222), (17, 2, 64), (17, 57, 108), (17, 92, 139), (17, 152, 204), (18, 2, 62), (18, 54, 92), (18, 86, 128),
    (18, 143, 204), (19, 2, 60), (19, 46, 106), (19, 114, 172), (20, 2, 55), (20, 46, 98), (20, 109, 164),
    (21, 2, 58), (21, 57, 106), (21, 118, 172),
]
# aynalanınca geçilmeyenler (iniş kuyusu tırmanışa döner)
TEK_YON = {(3, 152)}
# ara patron: (bölüm, ilk, son, patronun adı)
ARA = [
    (1, 58, 76, "KAYA"), (2, 106, 145, "TIRPAN"), (3, 127, 160, "AĞIR MUHAFIZ"), (4, 70, 101, "DEMİR KOMİSER"),
    (5, 142, 180, "KAR MEKANİĞİ"), (6, 132, 167, "İKİ AYAKLI"), (7, 134, 163, "BATAKLIK YARATIĞI"),
    (9, 127, 153, "AVCI GEMİSİ"), (10, 141, 172, "SAVAŞ GEMİSİ"), (11, 130, 168, "SON MUHAFIZ"), (13, 84, 122, "KRİSTAL DEV"),
    (15, 90, 131, "KURBAĞA KRAL"), (17, 92, 138, "DEV SALYANGOZ"), (19, 92, 133, "ELE GEÇMİŞ AVCI"),
    (20, 82, 126, "KOVAN MUHAFIZI"),
]
# büyük patron: kesit bölümün sonuna kadar sürer
BUYUK = [
    (1, 168, "ZEHİR TANKI"), (2, 157, "ÇELİK DEV"), (3, 222, "GİGA-DRAKE"), (4, 208, "KARA AKBABA"), (5, 222, "BUZUL TANKI"),
    (6, 206, "KUM SOLUCANI"), (7, 204, "BİYO ÇEKİRDEK"), (9, 219, "LOKOMOTİF"), (10, 214, "YÖRÜNGE LAZERİ"),
    (11, 215, "DEMİR ZİHİN"), (12, 200, "TOHUM KOVANI"), (13, 180, "YÜRÜYEN KOVAN"), (14, 183, "ŞAHMERAN"),
    (15, 174, "DERİN KRAKEN"), (16, 209, "ANA YENGEÇ"), (17, 182, "ORMAN RUHU"), (18, 203, "KADİM BEKÇİ"),
    (19, 158, "KAF KAPISI"), (20, 160, "KOVAN ÇEKİRDEĞİ"), (21, 172, "KOVAN ZİHNİ"),
]
SABIT = {"K": "ara_kaya", "O": "ara_tirpan", "Q": "ara_muhafiz", "P": "ara_komiser", "@": "boss_tank", "M": "boss_mech",
         "Z": "boss_drake", "A": "boss_akbaba", "[": "asansor", "]": "yatay_platform"}
ZEMIN = "#/\\%&w$_<>=-~+"
KATI = "#%$_&<>"


def oku(n):
    bas, z, a, kisim = {"dusman": {}}, [], [], ""
    for ham in open(os.path.join(KOK, "levels/bolum%d.txt" % n), encoding="utf-8").read().split("\n"):
        s = ham.rstrip()
        if s.startswith("[") and s.endswith("]"):
            kisim = s[1:-1].strip().upper()
        elif kisim == "ZEMIN":
            z.append(s)
        elif kisim == "ARKA":
            a.append(s)
        elif ":" in s and not s.startswith("#"):
            k, v = [p.strip() for p in s.split(":", 1)]
            if k == "dusman" and "=" in v:
                ch, tur = [p.strip() for p in v.split("=", 1)]
                p = tur.split()
                bas["dusman"][ch] = [p[0], int(p[1]) if len(p) > 1 else 0]
            else:
                bas[k] = v
    while not z[-1].strip():
        z.pop()
    w = max(map(len, z))
    z = [s.ljust(w, ".") for s in z]
    a = [s.ljust(w, ".")[:w] for s in a][:len(z)]
    return bas, z, a + ["." * w] * (len(z) - len(a)), w


def kaydir(metin, c0, c1):
    """"kar 0:100 140:262; tipi 18:44" -> kesidin kendi sütunları (kesişmeyen aralıklar atılır)."""
    out = []
    for tanim in metin.split(";"):
        p = tanim.split()
        ar = [q for q in p if ":" in q]
        yeni = []
        for q in ar:
            x, y = map(int, q.split(":"))
            if y > c0 and x < c1:
                yeni.append("%d:%d" % (max(x, c0) - c0, min(y, c1 + 1) - c0))
        if p and (yeni or not ar):
            out.append(" ".join([q for q in p if ":" not in q] + yeni))
    return "; ".join(out)


def taban(z, x):
    """Sütunun en alttaki zemin kütlesinin üst satırı."""
    y = next((y for y in range(len(z) - 1, -1, -1) if z[y][x] in ZEMIN), None)
    while y and z[y - 1][x] in ZEMIN:
        y -= 1
    return y


def kes(n, c0, c1, patron=""):
    bas, z, a, w = oku(n)
    tur = dict(SABIT)
    tur.update({k: v[0] for k, v in bas["dusman"].items()})
    at = {k for k, v in tur.items() if v in ("asansor", "yatay_platform") or (v[:4] in ("ara_", "boss") and v[:len(patron) or 9] != patron)}
    at |= {"*", "!"}
    z = ["".join("." if ch in at else ch for ch in s[c0:c1 + 1]) for s in z]
    a = [s[c0:c1 + 1] for s in a]
    ust = [taban(z, x) for x in range(len(z[0]))]
    for x in (0, 1, 2, -1, -2):
        y = ust[x]
        assert y is not None and z[y][x] in KATI, "%d. bölüm %d-%d: uç zemini yok" % (n, c0, c1)
        assert y == ust[0 if x >= 0 else -1], "%d. bölüm %d-%d: uç düz değil" % (n, c0, c1)
        assert all(z[y - k][x] not in ZEMIN for k in (1, 2, 3)), "%d. bölüm %d-%d: ucun üstü kapalı" % (n, c0, c1)
    en_ust = min(y for y in ust if y is not None)
    en_alt = max(y for y in range(len(z)) for x in range(len(z[0])) if z[y][x] in ZEMIN + "^" and z[y - 1][x] not in ZEMIN + "^;w")
    r0, r1 = max(0, en_ust - 15), min(len(z), en_alt + 6)
    k = {"b": n, "c": [c0, c1], "w": w, "z": z[r0:r1]}
    if (n, c0) in TEK_YON:
        k["tek"] = 1
    if any(s.strip(".") for s in a[r0:r1]):
        k["a"] = a[r0:r1]
    bolge = [(p.split()[0], int(p.split()[1])) for p in bas.get("bolgeler", "").split(",") if p.strip()]
    if bolge:
        ilk = [b for b in bolge if b[1] <= c0][-1][0]
        k["bolge"] = ", ".join(["%s 0" % ilk] + ["%s %d" % (b, x - c0) for b, x in bolge if c0 < x <= c1])
    if bas.get("hava") and kaydir(bas["hava"], c0, c1):
        k["hava"] = kaydir(bas["hava"], c0, c1)
    if bas.get("yercekimi"):
        g, ar = bas["yercekimi"].split()
        if kaydir(ar, c0, c1):
            k["g"] = g + " " + kaydir(ar, c0, c1)
    return k


def uret():
    bolum = {}
    for n in sorted({k[0] for k in ODA + ARA + BUYUK}):
        bas, _z, _a, _w = oku(n)
        bolum[str(n)] = {"ad": bas["alt_baslik"], "tema": bas.get("tema", "gunbatimi"), "muzik": bas["muzik"], "boss": bas["boss_muzik"],
                         "su": bas.get("su", ""), "dusman": bas["dusman"]}
    return {"bolum": bolum, "oda": [kes(*k) for k in ODA], "ara": [dict(kes(*k[:3], "ara_"), ad=k[3]) for k in ARA],
            "buyuk": [dict(kes(n, c0, oku(n)[3] - 1, "boss_"), ad=ad) for n, c0, ad in BUYUK]}


if __name__ == "__main__":
    if "--uclar" in sys.argv:       # bütün kesitlerin uç hatalarını listele
        for l, on in ((ODA, ""), (ARA, "ara_"), ([(n, c, oku(n)[3] - 1) for n, c, _ in BUYUK], "boss_")):
            for k in l:
                try:
                    kes(*k[:3], on)
                except AssertionError as h:
                    print(h)
        sys.exit()
    d = uret()
    metin = "{\n" + ",\n".join('"%s": %s' % (k, json.dumps(v, ensure_ascii=False) if k == "bolum" else
                                "[\n" + ",\n".join(json.dumps(q, ensure_ascii=False) for q in v) + "\n]") for k, v in d.items()) + "\n}\n"
    if "--denetle" in sys.argv:
        ayni = open(CIKTI, encoding="utf-8").read() == metin
        print("güncel" if ayni else "ESKİ: araclar/kosu_kesit.py çalıştır")
        sys.exit(0 if ayni else 1)
    open(CIKTI, "w", encoding="utf-8").write(metin)
    print("%d oda, %d ara patron, %d büyük patron, %d KB" % (len(d["oda"]), len(d["ara"]), len(d["buyuk"]), len(metin) // 1024))
