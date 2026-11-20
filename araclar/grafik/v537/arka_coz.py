"""v5.37: bölüm .tscn içindeki 'Arka' TileMapLayer (iç mekân tuğla dikdörtgenleri) çözümü.
Her bağlı sütun grubu için (x0, x1, satır aralığı, konum) yazar.
    python3 arka_coz.py bolum13"""
import base64, re, struct, sys, collections

ad = sys.argv[1]
s = open(f"levels/{ad}.tscn").read()
for m in re.finditer(r'\[node name="([^"]+)" type="TileMapLayer"[^\n]*\n((?:(?!\n\[).)*)', s, re.S):
    isim, govde = m.group(1), m.group(2)
    t = re.search(r'tile_map_data = PackedByteArray\("([^"]+)"\)', govde)
    pos = re.search(r"position = Vector2\(([^)]*)\)", govde)
    if not t:
        continue
    b = base64.b64decode(t.group(1))
    hucre = {}
    for i in range(2, len(b) - 11, 12):
        x, y, src, ax, ay, alt = struct.unpack_from("<hhhhhh", b, i)
        hucre[(x, y)] = (ax, ay)
    print(isim, "pos", pos.group(1) if pos else "0,0", "hücre", len(hucre))
    sut = collections.defaultdict(list)
    for (x, y) in hucre:
        sut[x].append(y)
    xs = sorted(sut)
    gruplar, g = [], [xs[0]]
    for x in xs[1:]:
        if x == g[-1] + 1:
            g.append(x)
        else:
            gruplar.append(g)
            g = [x]
    gruplar.append(g)
    for g in gruplar:
        ys = sorted({y for x in g for y in sut[x]})
        print("  x", g[0], "-", g[-1], " px", g[0] * 16, "-", (g[-1] + 1) * 16, " satır", ys[0], "-", ys[-1], "px y", ys[0] * 16, "-", (ys[-1] + 1) * 16,
              " üst-satır atlas", sorted({hucre[(x, ys[0])] for x in g if (x, ys[0]) in hucre}))
