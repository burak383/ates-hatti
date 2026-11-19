#!/usr/bin/env python3
"""v5.37: JSONL dosyalarından bölüm x zorluk için tek satırlık özet (konsol)."""
import json, sys, statistics, collections

g = collections.defaultdict(list)
for f in sys.argv[1:]:
    for l in open(f, encoding="utf-8"):
        if l.strip():
            r = json.loads(l)
            g[(r["bolum"], r["zorluk"])].append(r)
print("bol | KOLAY | NORMAL | ZOR   (sonuc sure/olum/vurulma/isinlama [patron sureleri sn, a=ara])")
for b in range(1, 22):
    out = []
    for z in ["KOLAY", "NORMAL", "ZOR"]:
        rs = g.get((b, z))
        if not rs:
            out.append("-")
            continue
        sure = statistics.median(r["sure"] for r in rs)
        olum = statistics.median(r["olum"] for r in rs)
        vur = statistics.median(r["vurulma"] for r in rs)
        isin = statistics.median(r["isinlama"] for r in rs)
        ok = sum(1 for r in rs if r["sonuc"] == "clear")
        pt = ",".join(("a" if rs[0]["patronlar"][i]["ara"] else "s") + "%d" % statistics.median(r["patronlar"][i]["sure"] // 60 for r in rs if len(r["patronlar"]) > i)
                      for i in range(min(len(r["patronlar"]) for r in rs)))
        out.append("%d/%d %3d/%2d/%2d/%d [%s]" % (ok, len(rs), sure, olum, vur, isin, pt))
    print("%2d | %s" % (b, " | ".join(out)))
