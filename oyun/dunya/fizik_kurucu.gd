## v5 motoru: bölüm sahnesindeki karoların çarpışma kodlarından ("col"
## özel verisi) Godot fizik dünyası kurar:
##   Zemin       StaticBody2D: katı hücreler birleştirilmiş dikdörtgenler
##               olarak (az şekil, takılmayan duvarlar) ve eğimler çokgen
##   Platformlar StaticBody2D: içinden geçilen platformlar (tek yönlü)
##   SuTabani    StaticBody2D: suyun içindeki taban (bele kadar suya girilir)
##   Su, Lav, Merdivenler  Area2D bölgeleri
## Kodlar: 0 boş, 1 platform, 2-3 katı, 4 su, 6-8 yükselen, 9-11 alçalan
## eğim. Görünen zemin hücrenin tepesinden YUZEY piksel aşağıdadır.
class_name FizikKurucu
extends RefCounted

const H := 16
const YUZEY := 6.0                 # görünen zemin çizgisi, hücre tepesine göre
const SU_DERINLIK := 0.0           # su tabanı yüzeyle aynı (bele kadar gömülme kare çizimde)
## eğim hücresinin sol kenarındaki yüzey yüksekliği (hücre tepesine göre)
const EGIM_SOL := [6.0, -2.0, 14.0, -1.0, -9.0, 7.0]

var izgara := PackedByteArray()
var gw := 0
var gh := 0
var lav := PackedByteArray()
var buz := PackedByteArray()
var merdiven := {}                 # Vector2i -> 0 merdiven, 1 ip
var sandiklar: Array[Vector2] = []
var titrek := {}                   # Vector2i -> true (yanıp sönen platform hücreleri)


func kod(cx: int, cy: int) -> int:
	if cx < 0 or cy < 0 or cx >= gw or cy >= gh:
		return 0
	return izgara[cy * gw + cx]


func kod_px(p: Vector2) -> int:
	return kod(floori(p.x) >> 4, floori(p.y) >> 4)


func kati_mi(cx: int, cy: int) -> bool:
	var k := kod(cx, cy)
	return k == 2 or k == 3


## Izgarayı karo katmanından okur.
func oku(karolar: TileMapLayer, lav_katmani: TileMapLayer, tirmanma: Array) -> void:
	sandiklar.clear()
	var used := karolar.get_used_rect()
	gw = maxi(used.end.x, 1)
	gh = maxi(used.end.y, 1)
	izgara.resize(gw * gh)
	izgara.fill(0)
	buz.resize(gw * gh)
	buz.fill(0)
	lav.resize(gw * gh)
	lav.fill(0)
	for c in karolar.get_used_cells():
		if c.x < 0 or c.y < 0 or c.x >= gw or c.y >= gh:
			continue
		var td := karolar.get_cell_tile_data(c)
		if td == null:
			continue
		izgara[c.y * gw + c.x] = int(td.get_custom_data("col"))
		var ad := str(td.get_custom_data("ad"))
		if ad.begins_with("buz"):
			buz[c.y * gw + c.x] = 1
		elif ad == "sandik_us":
			sandiklar.append(Vector2(c) * H + Vector2(H, 2*H + YUZEY))
		elif ad == "titrek":
			titrek[c] = true
	if lav_katmani:
		for c in lav_katmani.get_used_cells():
			if c.x >= 0 and c.y >= 0 and c.x < gw and c.y < gh:
				lav[c.y * gw + c.x] = 1
	for t in tirmanma:
		merdiven[Vector2i(t.x, t.y)] = t.z


## Bütün fizik düğümlerini `ebeveyn`e ekler.
func kur(ebeveyn: Node, asit := false) -> void:
	var zemin := _govde("Zemin", Katman.ZEMIN)
	for r in _birlestir(func(x, y): return kati_mi(x, y)):
		_dikdortgen(zemin, Rect2(Vector2(r.position) * H + Vector2(0, YUZEY), Vector2(r.size) * H))
	for y in gh:
		for x in gw:
			var k := kod(x, y)
			if k >= 6 and k <= 11:
				_egim(zemin, x, y, k - 6)
	ebeveyn.add_child(zemin)
	var plat := _govde("Platformlar", Katman.PLATFORM)
	for r in _birlestir(func(x, y): return kod(x, y) == 1 and not titrek.has(Vector2i(x, y)), false):
		var cs := _dikdortgen(plat, Rect2(Vector2(r.position) * H + Vector2(0, YUZEY), Vector2(r.size.x * H, 6.0)))
		cs.one_way_collision = true
		cs.one_way_collision_margin = 4.0
	ebeveyn.add_child(plat)
	var su_kosul := func(x, y): return kod(x, y) == 4
	if not asit:
		var taban := _govde("SuTabani", Katman.SU_ZEMIN)
		for r in _birlestir(su_kosul):
			_dikdortgen(taban, Rect2(Vector2(r.position) * H + Vector2(0, YUZEY + SU_DERINLIK), Vector2(r.size) * H))
		ebeveyn.add_child(taban)
		var su := _alan("Su", Katman.SU)
		for r in _birlestir(su_kosul):
			_dikdortgen(su, Rect2(Vector2(r.position) * H + Vector2(0, YUZEY + 2), Vector2(r.size) * H))
		ebeveyn.add_child(su)
	# lav (ve asitli bölümlerin suyu): değen ölür
	var lav_alan := _alan("Lav", Katman.DUSMAN_VURUS)
	lav_alan.set_meta("sebep", "asit" if asit else "lav")
	lav_alan.set_meta("oldurur", true)
	for r in _birlestir(func(x, y): return lav[y * gw + x] == 1 or (asit and kod(x, y) == 4)):
		_dikdortgen(lav_alan, Rect2(Vector2(r.position) * H + Vector2(0, YUZEY + 4), Vector2(r.size) * H))
	ebeveyn.add_child(lav_alan)
	var md := _alan("Merdivenler", Katman.MERDIVEN)
	for c in merdiven:
		var cs := _dikdortgen(md, Rect2(Vector2(c.x * H + 4, c.y * H), Vector2(8, H)))
		cs.set_meta("ip", merdiven[c] == 1)
	ebeveyn.add_child(md)


## Titrek hücreleri yan yana sıralara böler.
func titrek_siralari() -> Array:
	var out := []
	var gorulen := {}
	for c in titrek:
		if gorulen.has(c):
			continue
		var bas: Vector2i = c
		while titrek.has(bas - Vector2i(1, 0)):
			bas -= Vector2i(1, 0)
		var sira := []
		var h := bas
		while titrek.has(h):
			sira.append(h)
			gorulen[h] = true
			h += Vector2i(1, 0)
		out.append(sira)
	return out


## Hücreleri satır satır, sonra aynı genişlikteki alt alta satırları
## birleştirir (hücre biriminde dikdörtgenler).
func _birlestir(kosul: Callable, dikey := true) -> Array:
	var acik := {}             # Vector2i(x0, x1) -> Rect2i (açık, aşağı uzayabilir)
	var out: Array = []
	for y in gh:
		var yeni := {}
		var x := 0
		while x < gw:
			if not kosul.call(x, y):
				x += 1
				continue
			var x0 := x
			while x < gw and kosul.call(x, y):
				x += 1
			var anahtar := Vector2i(x0, x)
			if dikey and acik.has(anahtar):
				var r: Rect2i = acik[anahtar]
				r.size.y += 1
				yeni[anahtar] = r
				acik.erase(anahtar)
			else:
				yeni[anahtar] = Rect2i(x0, y, x - x0, 1)
		for k in acik:
			out.append(acik[k])
		acik = yeni
	for k in acik:
		out.append(acik[k])
	return out


func _govde(ad: String, katman: int) -> StaticBody2D:
	var g := StaticBody2D.new()
	g.name = ad
	g.collision_layer = Katman.bit(katman)
	g.collision_mask = 0
	return g


func _alan(ad: String, katman: int) -> Area2D:
	var a := Area2D.new()
	a.name = ad
	a.collision_layer = Katman.bit(katman)
	a.collision_mask = 0
	a.monitoring = false
	return a


func _dikdortgen(ebeveyn: Node, r: Rect2) -> CollisionShape2D:
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = r.size
	cs.shape = sh
	cs.position = r.get_center()
	ebeveyn.add_child(cs)
	return cs


## Eğim hücresi: üstü yüzey çizgisi, altı hücrenin dibi (altındaki katı
## zeminle birleşir). Yükselen eğimde (0-2) sağa gidildikçe yüzey yükselir.
func _egim(ebeveyn: Node, cx: int, cy: int, e: int) -> void:
	var x0 := float(cx * H)
	var top := float(cy * H)
	var sol: float = EGIM_SOL[e]
	var sag: float = sol - 8.0 if e < 3 else sol + 8.0
	var dip := top + H + YUZEY
	var cp := CollisionPolygon2D.new()
	cp.polygon = PackedVector2Array([Vector2(x0, top + sol), Vector2(x0 + H, top + sag),
		Vector2(x0 + H, maxf(dip, top + sag + 2)), Vector2(x0, maxf(dip, top + sol + 2))])
	ebeveyn.add_child(cp)


## Bu noktanın altında (ekran içinde) basılacak bir şey var mı?
func zemin_var(p: Vector2, dip: float) -> bool:
	var cx := floori(p.x) >> 4
	var cy := floori(p.y) >> 4
	while cy * H < dip:
		var k := kod(cx, cy)
		if k != 0:
			return true
		cy += 1
	return false


## Bir sütunda verilen y'den aşağı ilk görünen zemin çizgisi (yoksa INF).
func zemin_y(x: float, y: float) -> float:
	var cx := floori(x) >> 4
	var cy := floori(y) >> 4
	while cy < gh:
		var k := kod(cx, cy)
		if k == 1 or k == 2 or k == 3:
			return cy * H + YUZEY
		if k == 4:
			return cy * H + YUZEY + SU_DERINLIK
		if k >= 6 and k <= 11:
			var e := k - 6
			var lx := fposmod(x, H)
			return cy * H + EGIM_SOL[e] + (-lx / 2.0 if e < 3 else lx / 2.0)
		cy += 1
	return INF
