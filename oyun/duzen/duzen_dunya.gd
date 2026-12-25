## 12.52: düzenleyicinin durağan dünyası. Dunya'nın karolarını, çarpışma ızgarasını ve HD çevresini oyundakiyle aynı kurucularla
## yapar ama oyunu çalıştırmaz. Haritanın görünümü (`gorunur`) ve yol denetimi (`fizikli`) bunu kullanır.
class_name DuzenDunya
extends Dunya

var veri: DuzenVeri
var yap: BolumYapici
var cevre: Cevre
var gor_en := 426.0          # görünen genişlik (dünya birimi); uzaklaşınca büyür
var _arka: TileMapLayer
var _lav: TileMapLayer
var _dekor: TileMapLayer
var _merdiven: Merdivenler
var _direk: Destek
var _direk_bekle := 0


## Oyunun HD çevresi, 16 sütunluk dilimler ayrı ayrı yenilenebilir.
class Cevre extends "res://oyun/dunya/cevre64.gd":
	var dilim := {}             # dilim no -> düğümleri

	func _physics_process(_dt: float) -> void:
		pass

	func _process(_dt: float) -> void:
		var yeni := 0
		for i in range(maxi(0, floori(d.cam.x / 256.0)), mini(ceili(d.gw / 16.0), floori((d.cam.x + d.gor_en) / 256.0) + 1)):
			if not dilim.has(i) and yeni < 2:
				yeni += 1
				_dilim_yap(i)
		if yeni:
			gorsel.update(alan)
		var an: float = 0.0 if Erisim.sakin() else d.frame / 60.0
		for m in [maske, lav_malzeme, bitki, yaprak]:
			m.set_shader_parameter("an", an)

	func birak(i: int) -> void:
		for n in dilim.get(i, []):
			n.queue_free()
		dilim.erase(i)

	func _dilim_yap(i: int) -> void:
		alan.fill_rect(Rect2i(i * 16, 0, 16, d.gh), Color.BLACK)
		var eski := {}
		for n in get_children():
			eski[n] = true
		_bol(i)
		for x in range(i * 16, mini(i * 16 + 16, d.gw)):
			for y in d.gh:
				_sus_koy(x, y, d.yap._z(x, y))
		dilim[i] = get_children().filter(func(n: Node) -> bool: return not eski.has(n))

	func _sus_koy(x: int, y: int, c: String) -> void:
		if c == "&":
			var sol := 0
			while d.yap._z(x - sol - 1, y) == "&":
				sol += 1
			if sol % 2 == 0 and d.yap._crate_row(x, y) == 0:
				var kasa := Sandik14.new()
				kasa.position = Vector2(x * 16, y * 16 + 6)
				kasa.buz = d.tema == "buzul"
				add_child(kasa)
		elif d.yap._suslar().has(c):
			var kok := Node2D.new()
			d.yap._sus(kok, kok, x, y, c)
			var s: Sprite2D = kok.get_child(0)
			var ad := String(s.name)
			var b: Vector2 = s.region_rect.size / Vector2(s.hframes, s.vframes)
			var ayak := s.position + Vector2(b.x * 0.5, b.y - 2.0)
			if ad.begins_with("buz_kaya") or ad.begins_with("kaya"):
				_kaya(ayak, b, ad.begins_with("buz"))
			elif Dekor09.bitki(ad) and not ad.begins_with("kaktus"):
				_bitki(ad, ayak, b)
			else:
				var n := Dekor09.new()
				n.tur = ad
				n.boy = b
				n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				n.position = ayak + Vector2(0, 2)
				add_child(n)
			kok.free()
		elif BolumYapici.DEKOR.has(c) and _dekor_var(BolumYapici.DEKOR[c][0]):
			_dekor_koy(BolumYapici.DEKOR[c][0], Vector2(x * 16 + 8, y * 16 + 22))

	func duvar_tazele(arka_kati: TileMapLayer) -> void:
		var buyuk: Array = DUZ_DUVAR.get(d.tema, [])
		var im := Image.create(d.gw, d.gh, false, Image.FORMAT_R8)
		for c in arka_kati.get_used_cells():
			var kapi := str(arka_kati.get_cell_tile_data(c).get_custom_data("ad")).begins_with("kapi")
			im.set_pixelv(c, Color(0.5, 0, 0) if arka_kati.get_cell_atlas_coords(c) in buyuk else (Color(0.85, 0, 0) if kapi else Color.WHITE))
		arka_kati.material.set_shader_parameter("hucreler", ImageTexture.create_from_image(im))


func _ready() -> void:
	pass


func _exit_tree() -> void:
	pass


func _physics_process(_delta: float) -> void:
	frame += 1
	if _direk_bekle > 0:
		_direk_bekle -= 1
		if _direk_bekle == 0 and _direk:
			_direk.direkler.clear()
			_direk.kur(self)
			_direk.queue_redraw()


## `v`yi kurar. Görünür değilse yalnız çarpışma ve tırmanma verisi yapılır.
func ac(v: DuzenVeri, gorunur := true) -> void:
	veri = v
	yap = v.yapici()
	tema = v.ayar.tema
	bolum_no = DuzenListe.TEMA[tema][1]
	asit = v.ayar.asit
	yercekimi = "0.6" if v.ayar.hafif else ""
	_g_k = 0.6 if v.ayar.hafif else 1.0
	gw = v.en
	gh = v.boy
	level_size = Vector2(gw, gh) * 16.0
	fizik.gw = gw
	fizik.gh = gh
	for k in [fizik.izgara, fizik.buz, fizik.lav]:
		k.resize(gw * gh)
	_arka = _kat("Arka", 6)
	tiles = _kat("Tiles", 0)
	_lav = _kat("Lav", 6)
	_dekor = _kat("Dekor", 6)
	_arka.modulate = Color(0.72, 0.7, 0.78)
	aktorler = Node2D.new()
	add_child(aktorler)
	if gorunur:
		_zemin_v554_uygula()
		cevre = Cevre.new()
		cevre.kur(self)
		_merdiven = Merdivenler.new()
		add_child(_merdiven)
		_merdiven.kur(self)
		_direk = Destek.new()
		add_child(_direk)
		move_child(_direk, tiles.get_index())
		_direk.kur(self)
	tazele(0, gw)


func _kat(ad: String, y: float) -> TileMapLayer:
	var k := yap._layer(ad)
	k.position.y = y
	k.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	k.collision_enabled = false
	add_child(k)
	return k


## [x0, x1) sütunlarında harita değişti: karoları, çarpışma ızgarasını ve o dilimlerin çizimini yeniler.
func tazele(x0: int, x1: int) -> void:
	x0 = maxi(0, x0 - 3)
	x1 = mini(gw, x1 + 3)
	for y in gh:
		yap.zemin[y] = veri.zemin[y].replace(DuzenVeri.DURAK, ".")
		yap.arka[y] = veri.arka[y]
	var hucreler := []
	var adlar := {}
	for x in range(x0, x1):
		for y in gh:
			var c := Vector2i(x, y)
			for k in [_arka, tiles, _lav, _dekor]:
				k.erase_cell(c)
			tirmanma.erase(c)
			fizik.merdiven.erase(c)
			fizik.titrek.erase(c)
			_hucre(x, y)
			var i := y * gw + x
			var td := tiles.get_cell_tile_data(c)
			var ad := str(td.get_custom_data("ad")) if td else ""
			fizik.izgara[i] = int(td.get_custom_data("col")) if td else 0
			fizik.buz[i] = int(ad.begins_with("buz"))
			fizik.lav[i] = int(_lav.get_cell_source_id(c) != -1)
			if ad == "titrek":
				fizik.titrek[c] = true
			if td:
				hucreler.append(c)
				adlar[c] = ad
	if not _banka.is_empty():
		_banka_doldur(hucreler, adlar)
	if cevre:
		for i in range(floori(x0 / 16.0), floori((x1 - 1) / 16.0) + 1):
			cevre.birak(i)
		cevre.duvar_tazele(_arka)
		_merdiven.queue_redraw()
		_direk_bekle = 10


## BolumYapici._make_scene'in bir hücresi (düşman ve büyük süs dışında).
func _hucre(x: int, y: int) -> void:
	var ch := yap._z(x, y)
	if ch in ["^", ";"]:
		yap._put(_lav, x, y, "lav_ust" if ch == "^" else "lav")
	elif ch == "+":
		yap._put(tiles, x, y, "titrek")
	elif ch in ["|", ":"]:
		tirmanma[Vector2i(x, y)] = int(ch == ":")
		fizik.merdiven[Vector2i(x, y)] = int(ch == ":")
	elif ch in ["<", ">"]:
		yap._put(tiles, x, y, "metal_ust")
	elif yap._solid(ch) or ch in ["=", "-", "~"]:
		yap._place_ground(tiles, x, y, ch)
	elif BolumYapici.DEKOR.has(ch) and not (cevre and cevre._dekor_var(BolumYapici.DEKOR[ch][0])):
		var d: Array = BolumYapici.DEKOR[ch]
		yap._put(_dekor, x, y, d[0])
		if d[1] != "":
			yap._put(_dekor, x, y - 1, d[1])
	elif yap.info.dusman.has(ch) and yap._z(x - 1, y) == "~" and yap._z(x + 1, y) == "~":
		yap._place_ground(tiles, x, y, "~")
	if ch == ".":
		var alt := yap._slope_code(x, y + 1)
		if alt in [6, 9]:
			yap._put(tiles, x, y, "rampa_yukari_ust" if alt == 6 else "rampa_asagi_ust")
	yap._place_back(_arka, x, y)


## Çarpışma gövdeleri (yol denetimi). Asansör ve kayan platform, gittiği yolun her yerinde duran basamaklar sayılır.
func fizik_kur() -> void:
	var fiz := Node2D.new()
	add_child(fiz)
	fizik.kur(fiz, asit)
	for sira in fizik.titrek_siralari():
		var tp := TitrekPlatform.new()
		tp.process_mode = Node.PROCESS_MODE_DISABLED
		tp.kur(self, sira)
		fiz.add_child(tp)
	var plat := fizik._govde("Basamak", Katman.PLATFORM)
	fiz.add_child(plat)
	for y in gh:
		for x in gw:
			var t: Array = DuzenListe.EK_TUR.get(veri.zemin[y][x], ["", 0])
			var ust := Vector2(x * 16.0, y * 16.0 + FizikKurucu.YUZEY)
			if t[0] == "yatay_platform":
				_basamak(plat, Rect2(ust, Vector2(48.0 + t[1] * 16.0, 6.0)))
			elif t[0] == "asansor":
				for k in range(0, t[1] + 1):
					_basamak(plat, Rect2(ust - Vector2(0, k * 16.0), Vector2(48.0, 6.0)))


func _basamak(ust: Node, r: Rect2) -> void:
	var cs := fizik._dikdortgen(ust, r)
	cs.one_way_collision = true
	cs.one_way_collision_margin = 4.0
