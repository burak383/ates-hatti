## 12.52: düzenleyicinin resimleri: palet nesnesi (temanın kendi karosu ya da oyundan çekilmiş simge), küçük harita, düğme simgeleri.
## assets/hd/duzen: testler/duzen_simge.tscn çeker, araclar/grafik/hd_oto/duzen_simge.py paketler.
class_name DuzenSimge

const KOK := "res://assets/hd/duzen/"
const PX := 8.0
const PATRON_PX := 5.0
const KARO := {"#": ["ot_a", "z0_m0"], "%": ["metal_ust", "k0_m0"], "=": ["kopru"], "-": ["kaya"], "+": ["kopru"], "_": ["buz_ust", "metal_ust"],
	">": ["metal_ust"], "<": ["metal_ust"], "aD": ["kapi_ml"]}
const TEMA_SUTUN := 5
static var _yer := {}
static var _atlas: Texture2D
static var _tut := {}             # çizilen doku bırakılırsa ekranda beyaz kalır


static func _doku(yol: String) -> Texture2D:
	if not _tut.has(yol):
		_tut[yol] = load(yol)
	return _tut[yol]


static func _kayit(ad: String) -> Array:
	if _yer.is_empty():
		_yer = JSON.parse_string(FileAccess.get_file_as_string(KOK + "simge.json"))
		_atlas = _doku(KOK + "simge.webp")
	return _yer.get("(" if ad == "Ş" else ad, [])


static func _sigdir(r: Rect2, b: Vector2) -> Rect2:
	var k := minf(r.size.x / b.x, r.size.y / b.y)
	return Rect2(r.get_center() - b * k * 0.5, b * k)


## Nesneyi `r` içine sığdırarak çizer.
static func ciz(c: CanvasItem, o: String, d: DuzenDunya, r: Rect2) -> void:
	var m := r.get_center()
	var k := _kayit(o)
	var t: Array = DuzenListe.tur(o)
	if not t.is_empty() and t[0] == "flying_capsule":      # sandıkların hepsi aynı: içindeki
		var s: Array = SilahIkon.KUTU[t[1]]
		SilahIkon.ciz(c, s[0], m - Vector2(8, 8), s[1], 16.0 / 9.0)
	elif not k.is_empty():
		c.draw_texture_rect_region(_atlas, _sigdir(r, Vector2(k[2], k[3])), Rect2(k[0], k[1], k[2], k[3]))
		if o in ["Ü", "Ö", "Ş"]:      # uzun asansör, uzun platform, ikinci sıradaki alev
			ikon(c, "arti", r.end - Vector2(4, 4), Color("ffe27a"))
	elif o in ["@", "Q"]:
		preload("res://game/ikon13.gd").ciz(c, "kafatasi", m - Vector2(4.5, 4.5), Color("ff7a5a") if o == "@" else Color("ffb45a"))
	elif o == "&":
		c.draw_texture_rect(_doku("res://assets/hd/dekor/sandik.png"), _sigdir(r, Vector2(32, 32)), false)
	elif o in ["|", ":"]:
		c.draw_texture_rect(Sprites.mekanik("merdiven" if o == "|" else "ip"), _sigdir(r, Vector2(16, 16)), false)
	elif o in ["~", "^"]:
		var ton := Color("3f9fd8") if o == "~" else Color("ff7a2a")
		CizHD.levha(c, Rect2(r.position + Vector2(0, r.size.y * 0.3), r.size * Vector2(1, 0.7)), ton.lightened(0.3), ton.darkened(0.45), 1.0, ton.lightened(0.5), 0.8)
	elif o in ["/", "\\"]:
		var s := 1.0 if o == "/" else -1.0
		CizHD.cokgen(c, PackedVector2Array([m + Vector2(-8 * s, 6), m + Vector2(8 * s, -4), m + Vector2(8 * s, 6)]), Color("8fb06a"), Color("5a4632"))
	elif o in ["*", "!", "İ", "H", "D"]:
		isaret(c, o, m, 1.0)
	else:
		var karo: Array = KARO.get(o, [BolumYapici.ARKA[o[1]]] if o.length() == 2 else [])
		if BolumYapici.DEKOR.has(o):
			var tur: String = BolumYapici.DEKOR[o][0]
			if d.cevre._dekor_var(tur):
				var dt: Texture2D = _doku("res://assets/hd/dekor/%s.png" % d.cevre._dekor_adi(tur))
				c.draw_texture_rect(dt, _sigdir(r, dt.get_size()), false)
				return
			karo = [tur]
		for ad in karo:
			ad = ad if d.yap.tiles.has(ad) else ad + "_00"
			if d.yap.tiles.has(ad):
				var sayfa: Texture2D = d.cevre._karo_sayfa(d.tiles)
				var kaynak := d.tiles.tile_set.get_source(d.tiles.tile_set.get_source_id(0)) as TileSetAtlasSource
				var h := sayfa.get_width() / floorf(kaynak.texture.get_width() / 18.0)
				c.draw_texture_rect_region(sayfa, _sigdir(r, Vector2.ONE), Rect2(Vector2(d.yap.tiles[ad].x, d.yap.tiles[ad].y) * h, Vector2(h, h)), Color(1, 1, 1, 0.5 if o == "+" else 1.0))
				break
		if o in ["<", ">"]:
			_ok(c, m, 1.0 if o == ">" else -1.0)
		elif d.yap._suslar().has(o) and o.length() == 1:
			_sus(c, o, d, r)


static func _sus(c: CanvasItem, o: String, d: DuzenDunya, r: Rect2) -> void:
	var s: Array = d.yap._suslar()[o]
	var t: Texture2D = null
	for ad in preload("res://oyun/dunya/cevre64.gd").BITKI_HD:
		if t == null and s[0].begins_with(ad):
			t = _doku("res://assets/hd/dekor/%s.png" % ad)
	if s.size() > 2 and s[0] != "kaya" or s[0] in ["depo", "depo_2", "blok"]:      # neon tabela
		var g := _sigdir(r.grow(-1), s[1].size)
		CizHD.levha(c, g, Color("3a3570"), Color("16162e"), 1.0, Color("79eef9"), 0.7)
		if not s[0] in ["depo", "depo_2", "blok"]:
			for i in 3:
				CizHD.isik(c, g.position + g.size * Vector2(0.25 + i * 0.25, 0.3), g.position + g.size * Vector2(0.25 + i * 0.25, 0.7), Color("fb73cd"), 0.8)
		return
	if t == null:
		t = preload("res://assets/hd/dekor/buz_kaya_b.png") if s[0] == "buz_kaya" else _doku("res://assets/hd/dekor/kaya.png")
	c.draw_texture_rect(t, _sigdir(r, t.get_size()), false)


static func _ok(c: CanvasItem, m: Vector2, yon: float) -> void:
	for i in 2:
		var p := m + Vector2((i * 5 - 3) * yon, 0)
		c.draw_polyline(PackedVector2Array([p + Vector2(-2 * yon, -3), p + Vector2(1.5 * yon, 0), p + Vector2(-2 * yon, 3)]), Color("ffe27a"), 1.4, true)


## Oyunda resmi olmayan nesnelerin haritadaki işareti.
static func isaret(c: CanvasItem, o: String, m: Vector2, k: float) -> void:
	var renk := Color({"*": "7dff8a", "!": "ffd34a", "İ": "7fd8ff"}.get(o, "ff8a6a"))
	CizHD.levha(c, Rect2(m - Vector2(7, 7) * k, Vector2(14, 14) * k), Color(0.12, 0.16, 0.28, 0.92), Color(0.05, 0.07, 0.14, 0.92), 3.0 * k, renk, 0.9)
	match o:
		"*":
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-3, -4) * k, m + Vector2(4, 0) * k, m + Vector2(-3, 4) * k]), renk)
		"!":
			c.draw_line(m + Vector2(-2.5, 4.5) * k, m + Vector2(-2.5, -4.5) * k, Color("e8e4f4"), 1.0 * k, true)
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-2, -4.5) * k, m + Vector2(4.5, -2) * k, m + Vector2(-2, 0.5) * k]), renk)
		"İ":
			c.draw_rect(Rect2(m + Vector2(-4.5, -3) * k, Vector2(6, 6) * k), renk)
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(2, 0) * k, m + Vector2(5, -2.5) * k, m + Vector2(5, 2.5) * k]), renk)
		"H":
			c.draw_circle(m + Vector2(0, 1) * k, 3.2 * k, renk, true, -1.0, true)
			c.draw_line(m + Vector2(1.5, -1.5) * k, m + Vector2(3.5, -4.5) * k, renk, 1.2 * k, true)
		"D":
			c.draw_rect(Rect2(m + Vector2(-3, -4.5) * k, Vector2(6, 9) * k), renk, false, 1.2 * k)
			c.draw_circle(m + Vector2(1.2, 0) * k, 0.8 * k, renk, true, -1.0, true)


## Haritada, gerçek boyunda. `p` hücrenin sol üstü (dünya).
static func yerinde(c: CanvasItem, o: String, p: Vector2, v: DuzenVeri) -> void:
	var ad: String = {"@": v.ayar.patron, "Q": v.ayar.ara}.get(o, o)
	var k := _kayit(ad)
	if k.is_empty():
		if o in ["<", ">"]:
			_ok(c, p + Vector2(8, 10), 1.0 if o == ">" else -1.0)
		elif DuzenListe.tur(o) != [] or o in ["*", "!", "İ"]:
			isaret(c, o, p + Vector2(8, 8), 1.0)
		return
	var patron := o in ["@", "Q"]
	var px := PATRON_PX if patron else PX
	c.draw_texture_rect_region(_doku(KOK + "patron/%s.webp" % ad) if patron else _atlas, Rect2(p + Vector2(8 + k[4], 8 + k[5]), Vector2(k[2], k[3]) / px),
		Rect2(k[0], k[1], k[2], k[3]))
	if DuzenListe.tur(o)[0] == "flying_capsule":      # sandığın hologramında içindeki silah
		var icindeki: Array = SilahIkon.KUTU[DuzenListe.tur(o)[1]]
		var m := p + Vector2(8.4, -6.1)
		c.draw_circle(m, 7.9, icindeki[1], true, -1.0, true)
		c.draw_circle(m, 7.0, Color("0b0a16"), true, -1.0, true)
		SilahIkon.ciz(c, icindeki[0], m - Vector2(5, 5), icindeki[1], 10.0 / 9.0)


static func tema_resmi(tema: String) -> Array:
	var i := DuzenListe.TEMA.keys().find(tema)
	var t: Texture2D = _doku(KOK + "tema.webp")
	var b := Vector2(t.get_width() / float(TEMA_SUTUN), t.get_width() / float(TEMA_SUTUN) * 0.5)
	return [t, Rect2(Vector2(i % TEMA_SUTUN, i / TEMA_SUTUN) * b, b)]


## Bölümün hücre başına bir noktalık resmi.
static func kucuk(v: DuzenVeri) -> ImageTexture:
	var im := Image.create(v.en, v.boy, false, Image.FORMAT_RGBA8)
	var ton: Array = preload("res://oyun/dunya/cevre64.gd").TON.get(v.ayar.tema, ["", "8a7a68"])
	var kati := Color(ton[1]).lightened(0.25)
	for y in v.boy:
		for x in v.en:
			var c: String = v.zemin[y][x]
			if c == ".":
				if v.arka[y][x] != ".":
					im.set_pixel(x, y, Color(0.3, 0.34, 0.46, 0.6))
			elif DuzenVeri.KATI.contains(c):
				im.set_pixel(x, y, kati)
			elif c in ["=", "-", "+", "|", ":"]:
				im.set_pixel(x, y, Color("c9b48a"))
			elif "~w^;".contains(c):
				im.set_pixel(x, y, Color("4aa8e0") if "~w".contains(c) else Color("ff7a2a"))
			elif DuzenListe.dusman_mi(c):
				im.set_pixel(x, y, Color("ff5a4a"))
			elif c in DuzenListe.PALET[3] or c in DuzenListe.PALET[2]:
				im.set_pixel(x, y, Color("ffe27a") if c != "*" else Color("7dff8a"))
	return ImageTexture.create_from_image(im)


## Düğme simgesi; `m` orta nokta, 12 birimlik.
static func ikon(c: CanvasItem, ad: String, m: Vector2, renk: Color) -> void:
	var yol := func(n: Array, w := 1.5) -> void:
		HudHD.cizgi(c, PackedVector2Array(n.map(func(p: Vector2) -> Vector2: return m + p)), renk, w)
	var V := func(x: float, y: float) -> Vector2: return Vector2(x, y)
	match ad:
		"ciz":
			yol.call([V.call(-3, 3), V.call(4, -4)], 3.0)
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-5.5, 5.5), m + Vector2(-4.4, 1.8), m + Vector2(-1.8, 4.4)]), renk)
		"sil":
			CizHD.cokgen(c, PackedVector2Array([m + Vector2(-5, 1), m + Vector2(1, -5), m + Vector2(5, -1), m + Vector2(-1, 5)]), renk, renk.darkened(0.3))
			yol.call([V.call(-1, 5.4), V.call(5.5, 5.4)], 1.2)
		"doldur":
			c.draw_rect(Rect2(m - Vector2(3, 2.5), Vector2(6, 5)), renk)
			yol.call([V.call(-5.5, -5), V.call(5.5, -5), V.call(5.5, 5), V.call(-5.5, 5), V.call(-5.5, -5)], 1.1)
		"sec":
			for a in 4:
				var d := Vector2(5.5, 5).rotated(a * PI / 2.0)
				var u := d.normalized()
				yol.call([d - Vector2(signf(d.x) * 3.2, 0), d, d - Vector2(0, signf(d.y) * 3.2)], 1.3)
				yol.call([Vector2.ZERO, u * 2.2], 1.0)
		"damla":
			yol.call([V.call(-4.5, 4.5), V.call(1.5, -1.5)], 2.0)
			HudHD.daire(c, m + Vector2(3, -3), 2.6, renk)
			yol.call([V.call(-1, -3), V.call(3, 1)], 1.5)
		"geri", "yinele":
			var s := 1.0 if ad == "geri" else -1.0
			HudHD.yay(c, m + Vector2(0, 1), 4.0, -PI * 0.95 if s > 0 else -PI * 0.05, PI * 0.4 if s > 0 else -PI * 1.4, renk, 1.6)
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-6.6 * s, 0.5), m + Vector2(-1.4 * s, 0.5), m + Vector2(-4 * s, 4.5)]), renk)
		"arti", "eksi":
			yol.call([V.call(-4.5, 0), V.call(4.5, 0)], 2.0)
			if ad == "arti":
				yol.call([V.call(0, -4.5), V.call(0, 4.5)], 2.0)
		"sol", "sag", "ust", "alt":
			var a: float = {"sol": PI, "sag": 0.0, "ust": -PI / 2, "alt": PI / 2}[ad]
			yol.call([Vector2(-2, -4.5).rotated(a), Vector2(2.5, 0).rotated(a), Vector2(-2, 4.5).rotated(a)], 2.0)
		"oynat", "bastan":
			var x := 1.0 if ad == "bastan" else 0.0
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-3 + x, -5), m + Vector2(5 + x, 0), m + Vector2(-3 + x, 5)]), renk)
			if x > 0.0:
				yol.call([V.call(-5, -5), V.call(-5, 5)], 1.8)
		"uyari":
			yol.call([V.call(0, -5.5), V.call(5.5, 4.5), V.call(-5.5, 4.5), V.call(0, -5.5)], 1.3)
			yol.call([V.call(0, -2), V.call(0, 1.6)], 1.4)
			HudHD.daire(c, m + Vector2(0, 3.1), 0.8, renk)
		"tamam":
			yol.call([V.call(-4.5, 0), V.call(-1, 3.8), V.call(5, -4)], 2.0)
		"paylas":
			yol.call([V.call(-3, -1), V.call(-5, -1), V.call(-5, 5), V.call(5, 5), V.call(5, -1), V.call(3, -1)], 1.3)
			yol.call([V.call(0, 2), V.call(0, -5)], 1.5)
			yol.call([V.call(-2.6, -2.8), V.call(0, -5.4), V.call(2.6, -2.8)], 1.5)
		"kopya":
			yol.call([V.call(-5, -5), V.call(2, -5), V.call(2, 2), V.call(-5, 2), V.call(-5, -5)], 1.2)
			c.draw_rect(Rect2(m + Vector2(-1.5, -1.5), Vector2(6.5, 6.5)), renk)
		_:
			preload("res://game/ikon13.gd").ciz(c, ad, m - Vector2(4.5, 4.5), renk)


## Düzenleyicinin düğmesi. `cizer` verilirse levhanın üstüne kendi resmini çizer.
class Dugme extends Node2D:
	var id := ""
	var boy := Vector2.ZERO
	var simge := ""
	var ad: Yazi
	var cizer := Callable()
	var kirmizi := false
	var secili := false:
		set(v):
			if secili != v:
				secili = v
				queue_redraw()
	var odak := false:
		set(v):
			if odak != v:
				odak = v
				queue_redraw()
	var pasif := false:
		set(v):
			pasif = v
			modulate.a = 0.45 if v else 1.0

	func kur(kim: String, r: Rect2, yazi := "", ik := "") -> Dugme:
		id = kim
		position = r.position
		boy = r.size
		simge = ik
		if yazi != "":
			ad = Yazi.new()
			ad.text = yazi
			ad.cerceve = false
			ad.golge = true
			ad.color = BaslikEkrani.CELIK_YAZI
			ad.hiza = Yazi.Hiza.ORTA
			var sol := 14.0 if ik != "" else 0.0
			var k := minf(1.0, (boy.x - sol - 8.0) / maxf(1.0, Yazi.width_of(yazi)))
			ad.scale = Vector2(k, k)
			ad.position = Vector2(sol + (boy.x - sol) * 0.5, boy.y * 0.5 - 5.0 * k)
			add_child(ad)
		return self

	func alan() -> Rect2:
		return Rect2(position, boy)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, boy)
		var sicak := secili or kirmizi
		CizHD.levha(self, r.grow(-0.5), Color("b9522c") if sicak else Color("3b4c6b"), Color("6b2412") if sicak else Color("1c2537"), 3.0,
			Color("fff2a0") if odak else (Color("ffc868") if secili else Color("6a819b")), 1.6 if odak else 0.8)
		if cizer.is_valid():
			cizer.call(self, r)
		if simge != "":
			DuzenSimge.ikon(self, simge, Vector2(11.0 if ad else boy.x * 0.5, boy.y * 0.5), Color("fff3d0") if sicak else BaslikEkrani.CELIK_YAZI)
