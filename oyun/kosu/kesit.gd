## RASTGELE KOŞU odalarının haritası: bölüm metinlerinden alınmış kesitler (kesitler.json, araclar/kosu_kesit.py üretir).
## Kesidin iki ucuna düz zemin eklenir, istenirse aynalanır, oda ilerledikçe düşman eklenir ve sonuç bölüm editörünün
## kurucusuyla (BolumYapici) sahneye çevrilir. Kalıcı bölüm sahnelerine dokunmaz.
class_name KosuKesit

const ON := 5                  # girişe eklenen düz sütun (oyuncu 4. sütunda doğar)
const SON := 13                # çıkışa eklenen (kapı, bölüm sonundan 6 sütun önce)
const PATRON_ON := 16          # patron odasında yaklaşma payı
const KATI := "#%$_&"
const ZEMIN := "#/\\%&w$_<>=-~+^;"
## Fırtına odası yalnız açık havada geçer.
const ACIK := ["gunbatimi", "magma", "neon", "buzul", "col", "orman", "tren", "dusus", "karantina", "yaban", "kalinti"]
const RUZGAR := {"buzul": "tipi", "neon": "tipi", "orman": "tipi", "karantina": "tipi", "yaban": "tipi", "gunbatimi": "tipi"}
## Eklenen düşmanlar, zorlaşan sırayla: [tür, sayı]. Kovan bölümlerinde (12 ve sonrası) yaratıklar da gelir.
const EK := [["soldier", 0], ["soldier", 2], ["drone", 0], ["sniper", 1], ["grenade_thrower", 4], ["sniper", 2], ["drone", 1],
	["sandbag_sniper", 0], ["turret", 0], ["yumurta_taret", 0], ["lazer_taret", 0]]
const EK_KOVAN := [["yaratik", 0], ["yaratik", 1], ["yaratik", 7], ["yaratik", 3]]

static var _veri := {}


static func veri() -> Dictionary:
	if _veri.is_empty():
		_veri = JSON.parse_string(FileAccess.get_file_as_string("res://oyun/kosu/kesitler.json"))
	return _veri


static func liste(tur: String) -> Array:
	return veri()[tur]


static func bolum(k: Dictionary) -> Dictionary:
	return veri().bolum[str(int(k.b))]


static func acik_hava(k: Dictionary) -> bool:
	return bolum(k).tema in ACIK


## Aynı bölümün iki kesidini tek odaya dizer: zeminleri aynı satıra gelir, arada dört sütun düzlük kalır.
static func birles(a: Dictionary, b: Dictionary) -> Dictionary:
	var z := [Array(a.z, TYPE_STRING, "", null), Array(b.z, TYPE_STRING, "", null)]
	var t := [_taban(z[0], z[0][0].length() - 1), _taban(z[1], 0)]
	var ust := maxi(t[0], t[1])
	var alt := maxi(z[0].size() - t[0], z[1].size() - t[1])
	var kaydir: int = z[0][0].length() + 4
	var satir: Array[String] = []
	var arka: Array[String] = []
	for y in ust + alt:
		var s := ["", ""]
		var r := ["", ""]
		for i in 2:
			var k: Dictionary = [a, b][i]
			var n: int = z[i].size()
			var j: int = y - (ust - t[i])
			var bos := ".".repeat(z[i][0].length())
			s[i] = bos if j < 0 else z[i][mini(j, n - 1)]
			r[i] = k.a[j] if k.has("a") and j >= 0 and j < n else bos
		var ara: String = s[0][-1]
		satir.append(s[0] + (ara if y >= ust and ara in KATI and ara != "&" else ("#" if y >= ust and ara != "." else ".")).repeat(4) + s[1])
		arka.append(r[0] + "...." + r[1])
	var out := {"b": a.b, "c": [a.c[0], b.c[1]], "w": a.w, "z": satir}
	if a.has("a") or b.has("a"):
		out.a = arka
	if a.has("bolge"):
		out.bolge = a.bolge + ", " + ", ".join(Array(b.bolge.split(", ")).map(func(p): return "%s %d" % [p.get_slice(" ", 0), int(p.get_slice(" ", 1)) + kaydir]))
	if a.has("g") or b.has("g"):
		var g: String = a.get("g", b.get("g"))
		out.g = "%s %s:%s" % [g.get_slice(" ", 0), g.get_slice(" ", 1).get_slice(":", 0) if a.has("g") else str(kaydir + int(g.get_slice(" ", 1))),
			str(int(b.g.get_slice(":", 1)) + kaydir) if b.has("g") else g.get_slice(":", 1)]
	var hava := {}                 # tür -> aralıklar (boş: her yer)
	for i in 2:
		for tanim in [a, b][i].get("hava", "").split(";", false):
			var p: Array = Array(tanim.split(" ", false))
			var tur := " ".join(p.filter(func(q): return not ":" in q))
			var ar: Array = p.filter(func(q): return ":" in q)
			if ar.is_empty():
				ar = ["0:%d" % z[i][0].length()]
			hava[tur] = hava.get(tur, []) + ar.map(func(q): return "%d:%d" % [int(q.get_slice(":", 0)) + i * kaydir, int(q.get_slice(":", 1)) + i * kaydir])
	out.hava = "; ".join(hava.keys().map(func(h): return h + " " + " ".join(hava[h])))
	return out


## Uçları uzatılmış (ve aynalanmış) satırlar: {z, a, on}.
static func satirlar(k: Dictionary, ayna: bool, patron := "") -> Dictionary:
	var z: Array[String] = []
	var a: Array[String] = []
	var on := PATRON_ON if patron != "" else ON
	var son := 0 if patron == "buyuk" else SON
	for i in k.z.size():
		var s: String = k.z[i]
		var r: String = k.a[i] if k.has("a") else ""
		if ayna:
			s = s.reverse().replace("/", "?").replace("\\", "/").replace("?", "\\")
			r = r.reverse()
		z.append(s)
		a.append(r)
	var taban := [_taban(z, 0), _taban(z, z[0].length() - 1)]
	for i in z.size():
		var uc: Array[String] = []
		for j in 2:
			var ch := z[i][0 if j == 0 else -1]
			uc.append(ch if i >= taban[j] and ch in KATI and ch != "&" else ("#" if i >= taban[j] and ch != "." else "."))
		z[i] = uc[0].repeat(on) + z[i] + uc[1].repeat(son)
		if a[i] != "":
			a[i] = ".".repeat(on) + a[i] + ".".repeat(son)
	return {"z": z, "a": a, "on": on}


static func _taban(z: Array[String], x: int) -> int:
	var y := z.size() - 1
	while y > 0 and not z[y][x] in ZEMIN:
		y -= 1
	while y > 0 and z[y - 1][x] in ZEMIN:
		y -= 1
	return y


## Sütunların en alttaki zemini: üstü açık ve katıysa satırı, çukur ya da sıvıysa -1.
static func zeminler(z: Array[String]) -> PackedInt32Array:
	var out := PackedInt32Array()
	for x in z[0].length():
		var y := _taban(z, x)
		out.append(y if y > 0 and z[y][x] in KATI + "/\\<>" else -1)
	return out


## Baskın alanı: ekran bu sütunda kilitlenir. 27 sütunun hemen hepsinde zemin olmalı ve kat farkı küçük kalmalı; yoksa -1.
static func arena(z: Array[String]) -> int:
	var y := zeminler(z)
	for x in range(10, y.size() - 27):
		var bos := 0
		var ust := 99
		var alt := 0
		for i in 27:
			if y[x + i] < 0:
				bos += 1
			else:
				ust = mini(ust, y[x + i])
				alt = maxi(alt, y[x + i])
		if bos == 0 and alt - ust <= 2:
			return x
	return -1


## Rüzgârın eseceği aralıklar: altında ve 4 sütun yakınında çukur olmayan yerler.
static func ruzgar(z: Array[String]) -> String:
	var y := zeminler(z)
	var out := ""
	var bas := -1
	for x in y.size() + 1:
		var saglam := x < y.size()
		for i in range(-4, 5):
			saglam = saglam and (x + i < 0 or x + i >= y.size() or y[x + i] >= 0)
		if saglam and bas < 0:
			bas = x
		elif not saglam and bas >= 0:
			if x - bas >= 8:
				out += " %d:%d" % [bas, x]
			bas = -1
	return out


## `sec`: {tur, oda, ayna, patron ("" / "ara" / "buyuk"), ad, alt}; `rng` odanın kendi üretecidir.
static func kur(k: Dictionary, sec: Dictionary, rng: RandomNumberGenerator) -> Node2D:
	var bl := bolum(k)
	var s := satirlar(k, sec.ayna, sec.patron)
	var b := BolumYapici.new()
	b.zemin = s.z
	if k.has("a"):
		b.arka = s.a
	b.w = s.z[0].length()
	b.h = s.z.size()
	var dusman: Dictionary = BolumYapici.DUSMAN.duplicate()
	for ch in bl.dusman:
		dusman[ch] = bl.dusman[ch]
	b.info = {"ad": sec.ad, "alt_baslik": sec.alt, "tema": bl.tema, "muzik": bl.muzik, "boss_muzik": bl.boss, "asagi_kaydir": "evet",
		"su": bl.su, "dusman": dusman, "hava": _kaydir(k.get("hava", ""), k, s.on, sec.ayna), "yercekimi": _kaydir(k.get("g", ""), k, s.on, sec.ayna)}
	if k.has("bolge"):
		# aynada bölgeler ters sırayla geçmesin diye odanın tamamı ilk bölgeyi kullanır
		b.info.bolgeler = _bolge(k.bolge, s.on) if not sec.ayna else str(k.bolge).get_slice(" ", 0) + " 0"
	if sec.tur == "firtina":
		var sakin := ";".join(Array(b.info.hava.split(";")).filter(func(h): return not h.contains("tipi") and not h.contains("firtina") and not h.contains("yagmur")))
		var r := ruzgar(b.zemin)
		b.info.hava = sakin + ("; yagmur simsek" if bl.tema in ["gunbatimi", "neon", "orman", "karantina", "yaban"] else "") \
			+ ("; %s%s" % [RUZGAR.get(bl.tema, "firtina"), r] if r != "" else "")
	_dusmanlar(b, sec, rng, int(k.b) >= 12, s.on)
	var g := _taban(b.zemin, 4)
	b.zemin[g - 1][4] = "*"
	b.tema = BolumYapici.TEMALAR[bl.tema]
	b.tiles = JSON.parse_string(FileAccess.get_file_as_string(b.tema.json))
	var kok := b._make_scene("Kosu")
	for h in b.errors:
		push_error("koşu odası %d: %s" % [int(k.b), h])
	return kok


## "kar 0:20; tipi 5:18" -> eklenen sütunlar kadar kaydırılmış (aynada çevrilmiş) aralıklar; uçtaki aralık uca kadar uzar.
static func _kaydir(metin: String, k: Dictionary, on: int, ayna: bool) -> String:
	var w: int = k.z[0].length()
	var out := PackedStringArray()
	for tanim in metin.split(";", false):
		var yeni := PackedStringArray()
		for p in tanim.split(" ", false):
			if p.contains(":"):
				var x := int(p.get_slice(":", 0))
				var y := int(p.get_slice(":", 1))
				if ayna:
					var t := x
					x = w - y
					y = w - t
				p = "%d:%d" % [x + on if x > 0 else 0, y + on if y < w else w + on + SON]
			yeni.append(p)
		out.append(" ".join(yeni))
	return "; ".join(out)


static func _bolge(metin: String, on: int) -> String:
	var out := PackedStringArray()
	for p in metin.split(", "):
		var x := int(p.get_slice(" ", 1))
		out.append("%s %d" % [p.get_slice(" ", 0), x + on if x > 0 else 0])
	return ", ".join(out)


# Hazinede düşmanların çoğu çekilir, iki silah sandığı eklenir; öteki odalarda derinliğe göre yeni düşman gelir.
static func _dusmanlar(b: BolumYapici, sec: Dictionary, rng: RandomNumberGenerator, kovan: bool, on: int) -> void:
	var dolu := {}
	for y in b.h:
		for x in b.w:
			var ch := b.zemin[y][x]
			if not b.info.dusman.has(ch):
				continue
			var tur: String = b.info.dusman[ch][0]
			if tur == "elektrik_zemin" and sec.ayna:       # plakalar işaretten sağa dizilir: aynada başa al
				var n := int(b.info.dusman[ch][1]) & 15
				b.zemin[y][x] = "."
				b.zemin[y][maxi(on, x - (n if n > 0 else 4) + 1)] = ch
			elif sec.tur == "hazine" and sec.patron == "" and tur != "flying_capsule" and rng.randf() < 0.65:
				b.zemin[y][x] = "."
				continue
			dolu[x] = true
	if sec.patron != "":
		return
	var tavan := clampi(3 + int(sec.oda), 4, EK.size())
	var havuz := EK.slice(maxi(0, tavan - 8), tavan) + (EK_KOVAN if kovan else [])
	if sec.tur == "hazine":
		havuz = [0, 1, 2, 3, 7, 8, 10, 11].map(func(i): return ["flying_capsule", i])
	var adet := 2 if sec.tur == "hazine" else roundi((0.5 + 0.35 * int(sec.oda)) * b.w / 60.0)
	var yerler := []
	for x in range(26, b.w - SON):
		for y in range(5, b.h):
			if b.zemin[y][x] in "#%$_=-" and range(-1, 2).all(func(i): return b.zemin[y][x + i] in "#%$_=-" \
					and range(1, 4).all(func(j): return not b.zemin[y - j][x + i] in ZEMIN)):
				yerler.append(Vector2i(x, y - 1))
	while adet > 0 and not yerler.is_empty():
		var p: Vector2i = yerler.pop_at(rng.randi() % yerler.size())
		if range(-2, 3).any(func(i): return dolu.has(p.x + i)):
			continue
		var e: Array = havuz[rng.randi() % havuz.size()]
		if e[0] == "drone" or e == ["yaratik", 7]:
			p.y = maxi(1, p.y - 6)
		if b.zemin[p.y][p.x] in ZEMIN:
			continue
		var ch := char(0x2460 + adet)                      # haritada geçmeyen bir harf
		b.info.dusman[ch] = e
		b.zemin[p.y][p.x] = ch
		dolu[p.x] = true
		adet -= 1
