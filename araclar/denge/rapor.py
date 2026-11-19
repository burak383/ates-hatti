#!/usr/bin/env python3
"""v5.37: denge ölçümü raporu. olc.sh'in JSON satırlarından denge_raporu.html ve
DENGE_RAPORU.md üretir.

Kullanım: rapor.py ETIKET=DOSYA[,DOSYA...] [ETIKET2=...] --html X.html --md Y.md [--ozet-notu DOSYA]
Aynı (bölüm, zorluk) için birden çok satır (farklı tohum) varsa ortanca alınır.
Birden çok ETIKET verilirse ilki "ana" ölçümdür; diğerleri (örn. önce/sonra) karşılaştırma
tablosuna girer.
"""
import json, sys, statistics, html, argparse, collections

ZORLUK = ["KOLAY", "NORMAL", "ZOR"]
RENK = {"KOLAY": "#4caf50", "NORMAL": "#ffb300", "ZOR": "#e53935"}


def oku(dosyalar):
    satirlar = []
    for d in dosyalar:
        try:
            for s in open(d, encoding="utf-8"):
                s = s.strip()
                if s:
                    satirlar.append(json.loads(s))
        except FileNotFoundError:
            pass
    return satirlar


def med(v):
    v = [x for x in v if x is not None]
    return statistics.median(v) if v else None


def grupla(satirlar):
    g = collections.defaultdict(list)
    for s in satirlar:
        g[(s["bolum"], s["zorluk"])].append(s)
    return g


def ozet(g):
    """(bolum, zorluk) -> ortanca sözlük."""
    out = {}
    for k, rows in g.items():
        ara = [p["sure"] / 60 for r in rows for p in r["patronlar"] if p["ara"] and p["sure"] >= 0]
        son = [p["sure"] / 60 for r in rows for p in r["patronlar"] if not p["ara"] and p["sure"] >= 0]
        sil = collections.Counter()
        for r in rows:
            for h, n in r["silahlar"].items():
                sil[h] += n
        tops = sum(sil.values()) or 1
        en = sil.most_common(1)[0][0] if sil else "-"
        out[k] = {
            "n": len(rows),
            "sure": med([r["sure"] for r in rows]),
            "olum": med([r["olum"] for r in rows]),
            "vurulma": med([r["vurulma"] for r in rows]),
            "kredi": med([r["kredi"] for r in rows]),
            "isabet": med([100.0 * r["isabet"] / r["atis"] if r["atis"] else 0 for r in rows]),
            "ara": med(ara), "son": med(son),
            "silah": en,
            "silah_pay": 100.0 * sil[en] / tops if sil else 0,
            "temiz": sum(1 for r in rows if r["sonuc"] == "clear"),
            "isinlama": med([r["isinlama"] for r in rows]),
            "kalp": med([r["kalp_son"] for r in rows]),
            "kalp_azami": rows[0]["kalp_azami"],
            "genislik": rows[0]["genislik"],
            "hedef": rows[0]["hedef_sure"],
            "ad": rows[0]["ad"],
            "olumler": [o for r in rows for o in r["olumler"]],
            "vurulma_x": [x for r in rows for x in r["vurulma_x"]],
        }
    return out


def f1(x, nd=0):
    return "-" if x is None else ("%.*f" % (nd, x))


def svg_cizgi(baslik, veri, bolumler, ykey, birim, w=720, h=260):
    """veri[zorluk][bolum] -> değer. Çizgi grafik."""
    ml, mr, mt, mb = 44, 12, 26, 28
    vals = [v for z in veri.values() for v in z.values() if v is not None]
    ymax = max(vals) * 1.1 if vals else 1
    if ymax <= 0:
        ymax = 1

    def X(b):
        return ml + (w - ml - mr) * (bolumler.index(b) / max(1, len(bolumler) - 1))

    def Y(v):
        return mt + (h - mt - mb) * (1 - v / ymax)

    s = ['<svg viewBox="0 0 %d %d" role="img" aria-label="%s">' % (w, h, html.escape(baslik))]
    s.append('<text x="%d" y="16" class="gb">%s (%s)</text>' % (ml, html.escape(baslik), birim))
    for i in range(5):
        v = ymax * i / 4
        s.append('<line x1="%d" x2="%d" y1="%.1f" y2="%.1f" class="gr"/>' % (ml, w - mr, Y(v), Y(v)))
        s.append('<text x="%d" y="%.1f" class="ek" text-anchor="end">%s</text>' % (ml - 4, Y(v) + 3, f1(v, 0 if ymax > 20 else 1)))
    for b in bolumler:
        s.append('<text x="%.1f" y="%d" class="ek" text-anchor="middle">%d</text>' % (X(b), h - 10, b))
    for z in ZORLUK:
        if z not in veri:
            continue
        pts = [(X(b), Y(veri[z][b])) for b in bolumler if veri[z].get(b) is not None]
        if not pts:
            continue
        s.append('<polyline fill="none" stroke="%s" stroke-width="2" points="%s"/>' % (RENK[z], " ".join("%.1f,%.1f" % p for p in pts)))
        for p in pts:
            s.append('<circle cx="%.1f" cy="%.1f" r="2.6" fill="%s"/>' % (p[0], p[1], RENK[z]))
    lx = w - mr - 230
    for i, z in enumerate(ZORLUK):
        if z in veri:
            s.append('<rect x="%d" y="6" width="10" height="10" fill="%s"/><text x="%d" y="15" class="ek">%s</text>' % (lx + i * 76, RENK[z], lx + i * 76 + 14, z))
    s.append("</svg>")
    return "\n".join(s)


def svg_patron(oz, bolumler, w=720):
    """Patron sürelerini bölüm başına yatay çubuk (NORMAL, ara+son)."""
    rows = []
    for b in bolumler:
        r = oz.get((b, "NORMAL"))
        if r:
            rows.append((b, r["ara"], r["son"]))
    if not rows:
        return ""
    mx = max(max(a or 0, s or 0) for _, a, s in rows) or 1
    bh = 14
    h = 30 + len(rows) * (bh + 4)
    s = ['<svg viewBox="0 0 %d %d" role="img" aria-label="Patron süreleri (NORMAL)">' % (w, h)]
    s.append('<text x="44" y="16" class="gb">Patron süreleri, NORMAL (sn; açık: ara patron, koyu: son patron)</text>')
    for i, (b, a, so) in enumerate(rows):
        y = 28 + i * (bh + 4)
        s.append('<text x="38" y="%d" class="ek" text-anchor="end">%d</text>' % (y + 11, b))
        x0 = 44
        wmax = w - 44 - 60
        if a:
            s.append('<rect x="%d" y="%d" width="%.1f" height="%d" fill="#90caf9"/>' % (x0, y, wmax * a / mx, bh // 2))
            s.append('<text x="%.1f" y="%d" class="ek">%s</text>' % (x0 + wmax * a / mx + 4, y + 6, f1(a, 1)))
        if so:
            s.append('<rect x="%d" y="%d" width="%.1f" height="%d" fill="#e53935"/>' % (x0, y + bh // 2, wmax * so / mx, bh // 2))
            s.append('<text x="%.1f" y="%d" class="ek">%s</text>' % (x0 + wmax * so / mx + 4, y + bh, f1(so, 1)))
    s.append("</svg>")
    return "\n".join(s)


def svg_isi(oz, bolum, w=720):
    """Bir bölümün ölüm x konumu ısı haritası (üç zorluk üst üste şeritler)."""
    gen = None
    for z in ZORLUK:
        if (bolum, z) in oz:
            gen = oz[(bolum, z)]["genislik"]
            break
    if not gen:
        return ""
    nb = 40
    h = 22 + 3 * 16
    s = ['<svg viewBox="0 0 %d %d" role="img" aria-label="Bölüm %d ölüm ısı haritası">' % (w, h, bolum)]
    s.append('<text x="0" y="12" class="gb">Bölüm %d - ölüm x konumu (0-%d px)</text>' % (bolum, gen))
    for zi, z in enumerate(ZORLUK):
        r = oz.get((bolum, z))
        y = 20 + zi * 16
        s.append('<text x="0" y="%d" class="ek">%s</text>' % (y + 11, z[:1]))
        if not r:
            continue
        say = [0] * nb
        for o in r["olumler"]:
            say[min(nb - 1, max(0, int(o["x"] / gen * nb)))] += 1
        mx = max(say) or 1
        bw = (w - 20) / nb
        for i, c in enumerate(say):
            a = c / mx
            col = "rgba(229,57,53,%.2f)" % (0.08 + 0.92 * a) if c else "rgba(128,128,128,0.10)"
            s.append('<rect x="%.1f" y="%d" width="%.1f" height="14" fill="%s"><title>%d ölüm</title></rect>' % (20 + i * bw, y, bw - 1, col, c))
    s.append("</svg>")
    return "\n".join(s)


def tablo(oz, bolumler, zorluklar):
    s = ['<table><thead><tr><th rowspan="2">Böl.</th><th rowspan="2">Ad</th>']
    for z in zorluklar:
        s.append('<th colspan="6" style="color:%s">%s</th>' % (RENK[z], z))
    s.append("</tr><tr>")
    for z in zorluklar:
        s.append("<th>süre sn</th><th>ölüm</th><th>vurulma</th><th>ara p.</th><th>son p.</th><th>kredi</th>")
    s.append("</tr></thead><tbody>")
    for b in bolumler:
        ad = next((oz[(b, z)]["ad"] for z in ZORLUK if (b, z) in oz), "")
        s.append("<tr><td>%d</td><td class='ad'>%s</td>" % (b, html.escape(ad)))
        for z in zorluklar:
            r = oz.get((b, z))
            if not r:
                s.append('<td colspan="6" class="yok">-</td>')
                continue
            s.append("<td>%s</td><td>%s</td><td>%s</td><td>%s</td><td>%s</td><td>%s</td>" % (
                f1(r["sure"]), f1(r["olum"], 1 if r["n"] > 1 else 0), f1(r["vurulma"]), f1(r["ara"], 1), f1(r["son"], 1), f1(r["kredi"])))
        s.append("</tr>")
    s.append("</tbody></table>")
    return "\n".join(s)


def tablo2(oz, bolumler):
    s = ['<table><thead><tr><th>Böl.</th><th>Zorluk</th><th>isabet %</th><th>en çok silah</th><th>silah payı %</th><th>kalp son/azami</th><th>ışınlama</th><th>hedef sn</th><th>örnek</th></tr></thead><tbody>']
    for b in bolumler:
        for z in ZORLUK:
            r = oz.get((b, z))
            if r:
                s.append("<tr><td>%d</td><td>%s</td><td>%s</td><td>%s</td><td>%s</td><td>%s/%d</td><td>%s</td><td>%s</td><td>%d</td></tr>" % (
                    b, z, f1(r["isabet"]), r["silah"], f1(r["silah_pay"]), f1(r["kalp"], 1), r["kalp_azami"], f1(r["isinlama"]), f1(r["hedef"]), r["n"]))
    s.append("</tbody></table>")
    return "\n".join(s)


CSS = """
:root{--bg:#fff;--fg:#1d1d22;--mut:#666;--gr:#ddd;--kart:#f6f6f8}
@media (prefers-color-scheme:dark){:root:not([data-theme=light]){--bg:#15151a;--fg:#e8e8ee;--mut:#9a9aa6;--gr:#33333b;--kart:#1e1e25}}
body{background:var(--bg);color:var(--fg);font:14px/1.5 system-ui,sans-serif;margin:0 auto;max-width:1100px;padding:16px}
h1{font-size:22px}h2{font-size:17px;margin-top:28px;border-bottom:1px solid var(--gr);padding-bottom:4px}
table{border-collapse:collapse;font-size:12px;width:100%}th,td{border:1px solid var(--gr);padding:3px 5px;text-align:right}
td.ad{text-align:left;white-space:nowrap}td.yok{text-align:center;color:var(--mut)}th{background:var(--kart)}
.kaydir{overflow-x:auto}
svg{width:100%;height:auto;background:var(--kart);border-radius:6px;margin:8px 0}
.gb{font:600 12px system-ui;fill:var(--fg)}.ek{font:10px system-ui;fill:var(--mut)}.gr{stroke:var(--gr);stroke-width:1}
.not{background:var(--kart);padding:8px 12px;border-radius:6px}
"""


def html_yaz(yol, ana, oz_ana, karsilastirma, notlar_html):
    bolumler = sorted({k[0] for k in oz_ana})
    veri_sure = {z: {b: oz_ana[(b, z)]["sure"] for b in bolumler if (b, z) in oz_ana} for z in ZORLUK}
    veri_olum = {z: {b: oz_ana[(b, z)]["olum"] for b in bolumler if (b, z) in oz_ana} for z in ZORLUK}
    veri_vur = {z: {b: oz_ana[(b, z)]["vurulma"] for b in bolumler if (b, z) in oz_ana} for z in ZORLUK}
    veri_kredi = {z: {b: oz_ana[(b, z)]["kredi"] for b in bolumler if (b, z) in oz_ana} for z in ZORLUK}
    veri_son = {z: {b: oz_ana[(b, z)]["son"] for b in bolumler if (b, z) in oz_ana} for z in ZORLUK}
    h = ['<!doctype html><html lang="tr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">',
         "<title>Ateş Hattı denge raporu</title><style>%s</style></head><body>" % CSS,
         "<h1>Ateş Hattı - denge raporu (v5.37)</h1>",
         '<p class="not"><b>Yöntem.</b> Test botu (oyun/bot) her bölümü baştan sona oynar; ölünce yeniden doğup devam eder (ölümler sayılır). '
         "Mağaza yetenekleri ve zırhlı araç kapalıdır. Değerler tohum başına koşuların <b>ortancasıdır</b> (örnek sayısı son tabloda). "
         "<b>Botun sınırları:</b> bot insandan farklıdır (sürekli ateş eder, atılma / sektirme / aşırı yüklemeyi kullanmaz, silah sandıklarını bilerek aramaz, "
         "yol bulamayınca 25 sn sonra ışınlanır). Bu yüzden mutlak süre / ölüm sayıları insana taşınmamalı; bölümler arası eğri ve zorluk seviyeleri arası "
         "<i>göreli</i> fark okunmalıdır.</p>",
         notlar_html,
         "<h2>Süre (sn) ve ölüm: bölüm x zorluk</h2><div class='kaydir'>%s</div>" % tablo(oz_ana, bolumler, ZORLUK),
         "<h2>Grafikler</h2>",
         svg_cizgi("Bölüm süresi", veri_sure, bolumler, "sure", "sn"),
         svg_cizgi("Ölüm sayısı", veri_olum, bolumler, "olum", "adet"),
         svg_cizgi("Alınan vuruş (kalp kaybı + ölüm)", veri_vur, bolumler, "vurulma", "adet"),
         svg_cizgi("Son patron süresi", veri_son, bolumler, "son", "sn"),
         svg_cizgi("Bölüm sonu kredisi", veri_kredi, bolumler, "kredi", "kredi"),
         svg_patron(oz_ana, bolumler),
         "<h2>Ölüm ısı haritaları (K / N / Z şeritleri, koyu = çok ölüm)</h2>"]
    for b in bolumler:
        h.append(svg_isi(oz_ana, b))
    h.append("<h2>Ayrıntı (isabet, silah, kalp, ışınlama)</h2><div class='kaydir'>%s</div>" % tablo2(oz_ana, bolumler))
    for etiket, oz in karsilastirma.items():
        h.append("<h2>Karşılaştırma: %s</h2><div class='kaydir'>%s</div>" % (html.escape(etiket), tablo(oz, sorted({k[0] for k in oz}), ZORLUK)))
    h.append("</body></html>")
    open(yol, "w", encoding="utf-8").write("\n".join(h))


def md_tablo(oz, bolumler):
    s = ["| Böl. | Ad | " + " | ".join("%s sn/ölüm/son p." % z for z in ZORLUK) + " |", "|---|---|" + "---|" * len(ZORLUK)]
    for b in bolumler:
        ad = next((oz[(b, z)]["ad"] for z in ZORLUK if (b, z) in oz), "")
        cells = []
        for z in ZORLUK:
            r = oz.get((b, z))
            cells.append("-" if not r else "%s / %s / %s" % (f1(r["sure"]), f1(r["olum"], 1 if r["n"] > 1 else 0), f1(r["son"], 1)))
        s.append("| %d | %s | %s |" % (b, ad, " | ".join(cells)))
    return "\n".join(s)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("girdi", nargs="+")
    ap.add_argument("--html", default="denge_raporu.html")
    ap.add_argument("--md-tablo", default="")
    ap.add_argument("--notlar-html", default="")
    a = ap.parse_args()
    etiketler = []
    for g in a.girdi:
        e, _, d = g.partition("=")
        etiketler.append((e, d.split(",")))
    ozler = {e: ozet(grupla(oku(d))) for e, d in etiketler}
    ana = etiketler[0][0]
    notlar = open(a.notlar_html, encoding="utf-8").read() if a.notlar_html else ""
    html_yaz(a.html, ana, ozler[ana], {e: o for e, o in ozler.items() if e != ana}, notlar)
    if a.md_tablo:
        bol = sorted({k[0] for k in ozler[ana]})
        open(a.md_tablo, "w", encoding="utf-8").write(md_tablo(ozler[ana], bol))
    print("tamam", len(ozler[ana]), "hücre")
