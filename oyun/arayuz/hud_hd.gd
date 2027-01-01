## v12.27: HD savaş göstergesi (yalnız 2.5D HD görünüm; 8, 16 ve 32 bit klasik göstergede kalır).
## Durağan levhalar yalnız değerleri değişince, ısı göstergesi ise hareket ederken yeniden çizilir.
class_name HudHD
extends Node2D

const F: Font = Gosterge.HUD_FONT
const W := Dunya.VIEW.x
const METAL := [Color("4c5d74"), Color("151d2b")]
const KENAR := Color("9db4cc")
const KOYU := Color("05080f")
const CUKUR := Color("0b111c")
const GENIS := 144.0            # kümenin sağ ucu: patron çubuğu bunun ötesinde başlar

var u: Gosterge.Ust
var yuz := Polygon2D.new()
var isi := Isi.new()
var skor := Puan.new()
var kombo := Kombo.new()
var _anahtar := []
var _kim := ""


# ------------------------------------------------------- ortak çizimler ----

## Kenarı tam bir ekran pikseli yumuşatılmış çizgi. draw_polyline'ın kendi yumuşatması oyun biriminde kalır, 4K'da bulanır.
static func cizgi(ci: CanvasItem, p: PackedVector2Array, c: Color, w: float) -> void:
	var k := float(maxi(1, Ekran.ic))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / k)
	ci.draw_polyline(Transform2D(0.0, Vector2(k, k), 0.0, Vector2.ZERO) * p, c, w * k, true)
	ci.draw_set_transform(Vector2.ZERO)


static func yay(ci: CanvasItem, m: Vector2, r: float, a: float, b: float, c: Color, w: float) -> void:
	if absf(b - a) < 0.02:
		return
	var p := PackedVector2Array()
	for i in 49:
		p.append(m + Vector2.from_angle(lerpf(a, b, i / 48.0)) * r)
	cizgi(ci, p, c, w)


static func daire(ci: CanvasItem, m: Vector2, r: float, c: Color) -> void:
	var k := float(maxi(1, Ekran.ic))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / k)
	ci.draw_circle(m * k, r * k, c, true, -1.0, true)
	ci.draw_set_transform(Vector2.ZERO)


## Renk geçişli çokgen ve keskin kenarı.
static func cokgen(ci: CanvasItem, p: PackedVector2Array, ust: Color, alt: Color, kenar := KOYU, kal := 0.0) -> void:
	CizHD.cokgen(ci, p, ust, alt, kenar, 0.0)
	if kal > 0.0:
		var h := p.duplicate()
		h.append(p[0])
		h.append(p[1])
		cizgi(ci, h, kenar, kal)


## Kenarı ışıklı, üstten aydınlanan metal levha.
static func plaka(ci: CanvasItem, p: PackedVector2Array, kenar := KENAR) -> void:
	ci.draw_colored_polygon(Transform2D(0.0, Vector2(0, 1.2)) * p, Color(0, 0, 0, 0.35))
	cokgen(ci, p, METAL[0], METAL[1], KOYU, 1.6)
	var ic := p.duplicate()
	ic.append(p[0])
	ic.append(p[1])
	cizgi(ci, ic, Color(kenar, 0.9), 0.6)


## Bit görünümlerinde küçük yazı 5 piksellik Tiny5 ile çizilir: vektör harfler o boyda okunmaz.
const F_PIKSEL: Font = preload("res://assets/yazi/Tiny5.ttf")

static func _pikselli(boy: int) -> bool:
	return Ayar.evren_modu < 64 and boy < 12


static func yaz(ci: CanvasItem, s: String, p: Vector2, boy: int, renk: Color, dis := 2) -> void:
	if _pikselli(boy):
		p = p.round()
		for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			ci.draw_string(F_PIKSEL, p + d, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(KOYU, renk.a))
		ci.draw_string(F_PIKSEL, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, renk)
		return
	ci.draw_string_outline(F, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, dis, Color(KOYU, renk.a))
	ci.draw_string(F, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)


static func en(s: String, boy: int) -> float:
	if _pikselli(boy):
		return F_PIKSEL.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	return F.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x


static func kesik(r: Rect2, k: float) -> PackedVector2Array:
	var a := r.position
	var b := r.end
	return PackedVector2Array([Vector2(a.x + k, a.y), Vector2(b.x - k, a.y), Vector2(b.x, a.y + k), Vector2(b.x, b.y - k),
		Vector2(b.x - k, b.y), Vector2(a.x + k, b.y), Vector2(a.x, b.y - k), Vector2(a.x, a.y + k)])


## Dolu göze: üstü açık, altı koyu, tepesinde ince ışık.
static func goz(ci: CanvasItem, p: PackedVector2Array, c: Color) -> void:
	cokgen(ci, p, c.lightened(0.16), c.darkened(0.28))
	cizgi(ci, PackedVector2Array([p[0] + Vector2(0.4, 0.5), p[1] + Vector2(-0.4, 0.5)]), Color(1, 1, 1, 0.45), 0.5)


# ----------------------------------------------------- oyuncunun kümesi ----

func _init(ust: Gosterge.Ust) -> void:
	u = ust


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var m := ShaderMaterial.new()
	m.shader = preload("res://oyun/oyuncu/hd_komando.gdshader")
	yuz.material = m
	yuz.polygon = _ayna(kesik(YUZ, 5.0))
	_yuz_sec("")
	add_child(yuz)
	for c in [isi, skor, kombo]:
		c.u = u
		add_child(c)
	isi.h = self


const YUZ := Rect2(6, 4.5, 22, 21)

## Kahramanın kendi portresi yoksa komandonun ayaktaki karesindeki yüz, kahramanın renginde.
func _yuz_sec(kim: String) -> void:
	var ozel := Kahraman.portre(kim)
	yuz.texture = ozel if ozel else load("res://assets/hd/komando.png")
	var yer := Rect2(Vector2.ZERO, ozel.get_size()) if ozel else Rect2(218, 1260, 198, 190)
	var uv := PackedVector2Array()
	for q in kesik(YUZ, 5.0):
		uv.append(yer.position + (q - YUZ.position) / YUZ.size * yer.size)
	yuz.uv = uv
	Gorunum.giydir(yuz.material, "cizim" if ozel else kim)


func _ayna(p: PackedVector2Array) -> PackedVector2Array:
	return Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(W, 0)) * p if u.sag else p


func _yer(x: float, y: float, w := 0.0) -> Vector2:
	return Vector2(W - x - w if u.sag else x, y)


func _yazi(s: String, x: float, y: float, boy: int, renk: Color) -> void:
	yaz(self, s, _yer(x, y, en(s, boy)), boy, renk)


## Eğik göze: üst kenarı x..x+w, altı `egim` kadar geride.
func _egik(x: float, w: float, ust: float, alt: float) -> PackedVector2Array:
	var e := (alt - ust) * 0.48
	return _ayna(PackedVector2Array([Vector2(x, ust), Vector2(x + w, ust), Vector2(x + w - e, alt), Vector2(x - e, alt)]))


func yenile() -> void:
	var nabiz := int(u.nabiz() * 5.0) if u.hp == 1 and u.hp_max > 1 and not Erisim.sakin() else 0
	var kim := Gorunum.gorunen(u.no)
	if kim != _kim:
		_kim = kim
		_yuz_sec(kim)
	var yeni := [u.gorunur, u.disarida, (u.kare >> 4) & 1 if u.disarida else 0, u.can, u.can_yanip, u.hp, u.hp_max, u.vurma, nabiz, kim,
		u.silah, u.seviye, u.degisim, u.yedek, u.hizli, u.dron, u.isi_acik, u.ustalik]
	if yeni != _anahtar:
		_anahtar = yeni
		queue_redraw()
	yuz.visible = u.gorunur or u.disarida
	yuz.modulate.a = 0.4 if u.disarida else 1.0
	isi.yenile()
	skor.yenile()
	kombo.yenile()


func _draw() -> void:
	if u.golge:
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(W, 0), Vector2(W, 34), Vector2(0, 34)]),
			PackedColorArray([Color(KOYU, 0.6), Color(KOYU, 0.6), Color(KOYU, 0), Color(KOYU, 0)]))
	if not (u.gorunur or u.disarida):
		return
	var vurgu := Gorunum.isik_rengi(u.no)
	var sk := u.vurma_sars()
	if u.disarida:
		if (u.kare >> 4) & 1 == 0:
			_yazi("START", 36, 15, 12, Color("ffe060"))
	else:
		_can(sk)
		_silah()
	plaka(self, _ayna(kesik(Rect2(3, 1.5, 28, 27), 7.5)))
	draw_colored_polygon(_ayna(kesik(Rect2(5, 3.5, 24, 23), 6.0)), CUKUR)
	var cerceve := _ayna(kesik(Rect2(5, 3.5, 24, 23), 6.0))
	cerceve.append(cerceve[0])
	cerceve.append(cerceve[1])
	cizgi(self, cerceve, vurgu, 0.9)
	plaka(self, _ayna(kesik(Rect2(1.5, 21.5, 12, 9), 2.5)), vurgu)
	_yazi("%dP" % u.no, 3.6, 29, 8, vurgu.lightened(0.35))


func _can(sk: Vector2) -> void:
	var kay := Transform2D(0.0, sk)
	plaka(self, kay * _ayna(PackedVector2Array([Vector2(27, 3), Vector2(104, 3), Vector2(98.7, 14), Vector2(27, 14)])))
	var n := maxi(1, u.hp_max)
	var gen := 64.0 / n
	for i in n:
		var g := kay * _egik(37.5 + i * gen, gen - 1.2, 5.0, 12.0)
		draw_colored_polygon(g, CUKUR)
		var c := Color("ff3b46").lerp(Color("ffa63c"), (i + 0.5) / n)
		if i < u.hp:
			if u.hp == 1 and n > 1:
				c = Color("ff3b46").lerp(Color("ffd0b0"), u.nabiz() * (0.25 if GeriBildirim.flas_azalt() else 0.6) if not Erisim.sakin() else 0.0)
			goz(self, g, c)
		elif i < u.eski_hp and u.vurma > 0:
			draw_colored_polygon(g, Color(Color("ffe6d8") if not GeriBildirim.flas_azalt() else c, float(u.vurma) / u.VURMA_SURE))
	# alt sıra: kalan can, silah seviyesi
	plaka(self, _ayna(PackedVector2Array([Vector2(27, 15.2), Vector2(97.4, 15.2), Vector2(93, 24.2), Vector2(27, 24.2)])))
	if not u.can_yanip:
		_kalp(_yer(34.0, 16.6, 7.0))
		_yazi("×%d" % u.can, 43, 23, 9, Color.WHITE)
	var renk: Color = u.renkler[u.silah]
	for i in 3:
		var g := _egik(62.0 + i * 11.0, 9.8, 17.0, 22.4)
		draw_colored_polygon(g, CUKUR)
		if i < u.seviye:
			goz(self, g, renk.lightened(0.1))


func _kalp(p: Vector2) -> void:
	var k := PackedVector2Array()
	for i in 24:
		var a := i * TAU / 24.0
		k.append(p + Vector2(3.5 + 3.5 * pow(sin(a), 3.0), 3.2 - 0.215 * (13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))))
	cokgen(self, k, Color("ff8a98"), Color("c81f3c"), KOYU, 1.0)


func _silah() -> void:
	var renk: Color = u.renkler[u.silah]
	var kenar := [KENAR, Color("e4ecf6"), Color("ffd050")][clampi(u.seviye - 1, 0, 2)] as Color
	plaka(self, _ayna(PackedVector2Array([Vector2(107.5, 3), Vector2(143, 3), Vector2(143, 20), Vector2(139, 24.2), Vector2(97.3, 24.2)])), kenar)
	var ic := _ayna(PackedVector2Array([Vector2(109, 5), Vector2(141, 5), Vector2(141, 19.2), Vector2(138.2, 22.2), Vector2(100.7, 22.2)]))
	cokgen(self, ic, Color("1b2c42").lerp(renk, 0.3), CUKUR.lerp(renk, 0.08), Color(renk, 0.8), 0.5)
	var ozel := "ikon_" + _kim
	if u.silah == Silahlar.NORMAL and KahramanParca.YER.has(ozel):
		KahramanParca.ciz(self, ozel, Transform2D(0.0, _yer(105, 5.4, 33)))
	else:
		SilahIkon.hd_ciz(self, SilahIkon.SILAH[u.silah], Rect2(_yer(106, 5, 33), Vector2(33, 17)))
	if u.degisim > 0:
		var k := 1.0 - u.degisim / 40.0
		draw_colored_polygon(ic, Color(1, 1, 1, (0.55 if not GeriBildirim.flas_azalt() else 0.2) * (1.0 - k)))
	if u.isi_acik:
		var tam := 3 if u.ustalik > 0 and u.ustalik % 3 == 0 else u.ustalik % 3
		for i in 3:
			var p := _yer(111.0 + i * 6.0, 29.5)
			var r := PackedVector2Array([p + Vector2(0, -2.8), p + Vector2(2.4, 0), p + Vector2(0, 2.8), p + Vector2(-2.4, 0)])
			cokgen(self, r, Color("b8fff0") if i < tam else Color("36445a"), Color("28c8a8") if i < tam else CUKUR, KOYU, 0.7)
	var x := 111.0
	for e in ["hizli_ates", "dron"]:
		if u.hizli if e == "hizli_ates" else u.dron:
			SilahIkon.hd_ciz(self, e, Rect2(_yer(x, 33, 8), Vector2(8, 8)))
			x += 8.0
	if u.yedek >= 0 and u.yedek < u.renkler.size():
		plaka(self, _ayna(kesik(Rect2(127.5, 26, 15.5, 11), 2.5)), u.renkler[u.yedek])
		SilahIkon.hd_ciz(self, SilahIkon.SILAH[u.yedek], Rect2(_yer(128.5, 27, 13.5), Vector2(13.5, 9)))


# ---------------------------------------------------- ısı ve soğutma ----

class Isi extends Node2D:
	const SOL := 22.0
	const EN := 77.0
	const GOZ := 16
	var u: Gosterge.Ust
	var h: HudHD
	var _once := []

	func yenile() -> void:
		visible = u.isi_acik and u.gorunur and not u.disarida
		var canli := u.isi_kilit or u.isi > 0.7
		var yeni := [visible, roundi(u.isi * 100.0), u.kare if canli else 0, Ayar.dil]
		if yeni != _once:
			_once = yeni
			queue_redraw()

	static func renk(t: float) -> Color:
		return Color("5cc8ff").lerp(Color("ffd257"), t / 0.65) if t < 0.65 else Color("ffab3c").lerp(Color("ff3426"), (t - 0.65) / 0.35)

	func _yazi(s: String, x: float, y: float, boy: int, c: Color, sagdan := false) -> void:
		var w := HudHD.en(s, boy)
		HudHD.yaz(self, s, h._yer(x - w if sagdan else x, y, w), boy, c)

	func _draw() -> void:
		var kizgin := Tabanca.ISI_KIZGIN / 100.0
		var f := clampf(u.isi, 0.0, 1.0)
		var sicak := f >= kizgin or u.isi_kilit
		var c := HudHD.Isi.renk(f)
		HudHD.plaka(self, h._ayna(PackedVector2Array([Vector2(14, 33), Vector2(102, 33), Vector2(106.5, 37.5), Vector2(102, 42), Vector2(14, 42)])),
			c if sicak else HudHD.KENAR)
		draw_rect(Rect2(h._yer(SOL - 1.0, 34.6, EN + 2.0), Vector2(EN + 2.0, 5.8)), HudHD.CUKUR)
		var w := EN / GOZ
		for i in GOZ:
			var t := (i + 0.5) / GOZ
			var r := Rect2(h._yer(SOL + i * w, 35.2, w - 0.8), Vector2(w - 0.8, 4.6))
			if u.isi_kilit:
				draw_rect(r, Color("6e1712") if Erisim.bit(u.kare, 2) == 0 else Color("4a100e"))
			elif t <= f + 0.5 / GOZ and f > 0.01:
				var g := renk(t)
				draw_rect(r, g.darkened(0.12))
				draw_rect(Rect2(r.position, Vector2(r.size.x, 1.7)), g.lightened(0.4))
		if u.isi_kilit:
			var a := u.isi_pencere.x * EN
			var b := (u.isi_pencere.y - u.isi_pencere.x) * EN
			draw_rect(Rect2(h._yer(SOL + a, 34.8, b), Vector2(b, 5.4)), Color("46e07a"))
			draw_rect(Rect2(h._yer(SOL + a, 34.8, b), Vector2(b, 1.6)), Color("c6ffd2"))
			draw_rect(Rect2(h._yer(SOL + u.isi_isaret * EN - 0.9, 33.2, 1.8), Vector2(1.8, 8.6)), Color.WHITE)
			_yazi(Dil.cevir("SOĞUT!"), 34, 31.6, 8, Color("8aefff"))
		else:
			HudHD.cizgi(self, PackedVector2Array([h._yer(SOL + EN * kizgin, 33.8), h._yer(SOL + EN * kizgin, 41.2)]), Color(1, 0.92, 0.75, 0.9), 0.7)
			_yazi(Dil.cevir("KIZGIN" if sicak else "ISI"), 34, 31.6, 8, c.lightened(0.25) if sicak else Color("c4d2e4"))
		_yazi(Dil.cevir("%%%d") % roundi(f * 100.0), 102, 31.6, 8, c.lightened(0.25), true)
		# termometre
		var m := h._yer(12.5, 37.5)
		HudHD.daire(self, m + Vector2(0, 1), 8.0, Color(0, 0, 0, 0.35))
		HudHD.daire(self, m, 7.8, HudHD.KOYU)
		HudHD.daire(self, m, 7.1, HudHD.METAL[0])
		HudHD.yay(self, m, 6.7, 0, TAU, c if sicak else HudHD.KENAR, 0.7)
		HudHD.daire(self, m, 5.6, HudHD.CUKUR)
		HudHD.cizgi(self, PackedVector2Array([m + Vector2(0, -3.6), m + Vector2(0, 1.6)]), Color("dfe9f5"), 2.6)
		HudHD.cizgi(self, PackedVector2Array([m + Vector2(0, 1.6 - 4.9 * f), m + Vector2(0, 2.0)]), Color("ff4a3a"), 1.4)
		HudHD.daire(self, m + Vector2(0, 2.6), 2.1, Color("dfe9f5"))
		HudHD.daire(self, m + Vector2(0, 2.6), 1.5, Color("ff4a3a"))
		if (u.isi_kilit or f > 0.75) and not Erisim.sakin():
			for i in 4:
				var z := fposmod(u.kare / 46.0 + i * 0.25, 1.0)
				CizHD.bulut(self, h._yer(SOL + EN * minf(f, 0.94) + sin(z * 5.0 + i * 2.0) * 2.2, 34.0 - z * 13.0), 2.2 + z * 3.4,
					Color(0.86, 0.9, 0.96, 0.42 * (1.0 - z)))


## Oyuncunun çevresindeki soğutma halkası: çubuktaki yeşil pencere ve işaret göz hizasında da görünür.
class Halka extends Node2D:
	const R := 25.0
	var p
	var not_ := Yazi.new()

	func _init(oyuncu) -> void:
		p = oyuncu

	func _ready() -> void:
		position = Vector2(0, -17)
		z_index = 60
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = m
		not_.hiza = Yazi.Hiza.ORTA
		not_.position = Vector2(0, -R - 13.0)
		not_.scale = Vector2.ONE * 0.8
		not_.color = Color("9af2ff")
		not_.text = "SOĞUT!" if Dil.dokunmatik else "SOĞUT! {fire}"
		add_child(not_)

	func _process(_delta: float) -> void:
		var t: Tabanca = p.tabanca
		visible = Ayar.isi_sistemi and p.canli() and (t.kilit > 0.0 or t.isi >= Tabanca.ISI_KIZGIN)
		not_.visible = t.kilit > 0.0
		if visible:
			queue_redraw()

	func _draw() -> void:
		var t: Tabanca = p.tabanca
		if t.kilit <= 0.0:
			var k := (t.isi - Tabanca.ISI_KIZGIN) / (100.0 - Tabanca.ISI_KIZGIN)
			HudHD.yay(self, Vector2.ZERO, R, PI * 0.72, PI * 1.28, Color(0, 0, 0, 0.25), 2.2)
			HudHD.yay(self, Vector2.ZERO, R, PI * 0.72, PI * (0.72 + 0.56 * k), Color(HudHD.Isi.renk(t.isi / 100.0), 0.75), 1.4)
			return
		var ust := -PI / 2.0
		var m := t.isaret()
		HudHD.yay(self, Vector2.ZERO, R, 0, TAU, Color(0.02, 0.05, 0.1, 0.45), 4.2)
		HudHD.yay(self, Vector2.ZERO, R, 0, TAU, Color("5cc8ff", 0.55), 1.0)
		HudHD.yay(self, Vector2.ZERO, R, ust, ust + TAU * m, Color("ff7a3a"), 1.8)
		HudHD.yay(self, Vector2.ZERO, R, ust + TAU * t.pencere.x, ust + TAU * t.pencere.y, Color("46e07a"), 3.8)
		var y := Vector2.from_angle(ust + TAU * m)
		CizHD.isik(self, y * (R - 4.0), y * (R + 4.0), Color.WHITE, 1.4)


# ------------------------------------------------------------- skor ----

class Puan extends Node2D:
	var u: Gosterge.Ust
	var _once := []

	func yenile() -> void:
		visible = u.puan_yeri == "sag" or (u.puan_yeri == "orta" and not u.boss_var)
		var yeni := [visible, u.puan, roundi(u.sonraki * 100.0)]
		if yeni != _once:
			_once = yeni
			queue_redraw()

	func _draw() -> void:
		var s := "%07d" % u.puan
		var sw := HudHD.en(s, 13)
		var x := W - 8.0 - sw if u.puan_yeri == "sag" else floorf((W - sw) / 2.0) + 8.0
		HudHD.plaka(self, PackedVector2Array([Vector2(x - 27, 3), Vector2(x + sw + 5, 3), Vector2(x + sw + 5, 19), Vector2(x + sw, 24.2),
			Vector2(x - 17, 24.2)]), Color("ffd27a"))
		HudHD.yaz(self, "1UP", Vector2(x - 18.5, 14.5), 9, Color("ffd27a"))
		var bos := s.length() - str(u.puan).length()
		HudHD.yaz(self, s.left(bos), Vector2(x, 15.5), 13, Color("6f8099"))
		HudHD.yaz(self, s.substr(bos), Vector2(x + HudHD.en(s.left(bos), 13), 15.5), 13, Color("fff3c4"))
		draw_rect(Rect2(x - 12, 18.6, sw + 11, 2.8), HudHD.CUKUR)
		draw_rect(Rect2(x - 12, 18.6, (sw + 11) * clampf(u.sonraki, 0.0, 1.0), 2.8), Color("f2a63c"))
		draw_rect(Rect2(x - 12, 18.6, (sw + 11) * clampf(u.sonraki, 0.0, 1.0), 1.0), Color("ffe6a8"))


# ------------------------------------------------- kombo ve aşırı güç ----

class Kombo extends Node2D:
	const SURE := 60               # Oyuncu.zincir_artir ile aynı pencere
	var u: Gosterge.Ust
	var _bos := true

	func yenile() -> void:
		var var_ := u.gorunur and (u.guc > 0.0 or (u.kombo >= 3 and u.kare - u.kombo_an <= SURE))
		if var_ or not _bos:
			queue_redraw()
		_bos = not var_

	func _draw() -> void:
		if _bos:
			return
		var yas := u.kare - u.kombo_an
		var acik := u.kombo >= 3 and yas <= SURE
		var on := Dil.cevir("KOMBO")
		var say := "×%d" % u.kombo
		var a := HudHD.en(on, 12)
		var gen := a + 4.0 + HudHD.en(say, 20)
		var pop := 0.0 if Erisim.sakin() else 0.35 * maxf(0.0, 1.0 - yas / 8.0)
		draw_set_transform(Vector2(W - u.kombo_yer.x - gen if u.sag else u.kombo_yer.x, u.kombo_yer.y), -0.07, Vector2.ONE * (1.0 + pop))
		if acik:
			var al := clampf((SURE - yas) / 14.0, 0.0, 1.0)
			CizHD.bulut(self, Vector2(gen - 6.0, -7.0), 19.0, Color(1.0, 0.5, 0.14, 0.4 * al))
			for i in 9:
				var y := Vector2.from_angle(-1.9 + i * 0.36)
				draw_line(Vector2(gen - 6, -7) + y * 13.0, Vector2(gen - 6, -7) + y * (17.0 + i * 5 % 7), Color(1.0, 0.72, 0.3, 0.85 * al), 1.1, true)
			CizHD.isik(self, Vector2(-8, 3), Vector2(gen + 6, 3), Color(1.0, 0.55, 0.18, 0.8 * al), 0.9)
			HudHD.yaz(self, on, Vector2(0, 0), 12, Color(1.0, 0.74, 0.38, al), 4)
			HudHD.yaz(self, say, Vector2(a + 4, 0), 20, Color(1.0, 0.93, 0.74, al), 5)
		if u.guc > 0.0:
			HudHD.yaz(self, Dil.cevir("AŞIRI GÜÇ!"), Vector2(1, 12), 9, Color("8ffcf0"), 3)
			draw_rect(Rect2(1, 14.5, 44, 1.6), Color(HudHD.KOYU, 0.7))
			draw_rect(Rect2(1, 14.5, 44 * minf(1.0, u.guc / 2.5), 1.6), Color("4ff0dc"))
		draw_set_transform(Vector2.ZERO)


# ----------------------------------------------------------- patron ----

## Bölmeli patron çubuğu: uçları patronun özünün rengiyle parlar, %50 ve %30 çentikleri evre sınırıdır.
class Patron extends Node2D:
	var liste: Array = []          # [x, y, w, doluluk, iz, parlama, kırık, tek] (Gosterge._boss_bar)
	var oz := []                   # Oz.bul satırı
	var evre := 1
	var ad := ""
	var orta := 0.0
	var en_cok := 150.0
	var adlar: Array[String] = []

	func _draw() -> void:
		if liste.is_empty():
			return
		# adın solunda mermisinin özü, sağında kırılacak evre kalkanları
		var yari := _orta_yazi(ad, orta, 9.6, 10, Color("ffe9df"), en_cok) / 2.0
		Hamle.goster(self, oz[0], Vector2(orta - yari - 8.0, 6.0), 11.0)
		for i in 2:
			var k := Vector2(orta + yari + 7.0 + i * 8.0, 6.0)
			var dolu := i < 3 - evre
			HudHD.cokgen(self, PackedVector2Array([k + Vector2(0, -4.2), k + Vector2(3.2, -3), k + Vector2(2.9, 1), k + Vector2(0, 4.2), k + Vector2(-2.9, 1),
				k + Vector2(-3.2, -3)]), Color("b4e2ff") if dolu else Color("3a4557"), Color("2f7fd0") if dolu else HudHD.CUKUR, HudHD.KOYU, 0.9)
		for i in liste.size():
			var b: Array = liste[i]
			var tek: bool = b.size() > 7 and b[7]
			_cubuk(b, tek)
			if not tek:
				_orta_yazi(Dil.cevir(adlar[i]), b[0] + b[2] / 2.0, 30.0, 8, Color("ffd8c8") if not b[6] else Color("8f86a0"), b[2] + 8.0)

	## Çevrilmiş uzun ad kendi yerine sığana kadar küçülür.
	func _orta_yazi(s: String, x: float, y: float, boy: int, c: Color, sinir: float) -> float:
		while boy > 5 and HudHD.en(s, boy) > sinir:
			boy -= 1
		HudHD.yaz(self, s, Vector2(x - HudHD.en(s, boy) / 2.0, y), boy, c, 3)
		return HudHD.en(s, boy)

	func _cubuk(b: Array, tek: bool) -> void:
		var renk: Color = Oz.RENK[oz[2]] if oz[2] != Oz.YOK else Color("ff5648")
		var x: float = b[0]
		var w: float = b[2]
		var y := 11.5 if tek else 13.0
		var h := 11.0 if tek else 8.5
		var u := h * 0.5
		var my := y + u
		if tek:
			for t in [-1.0, 1.0]:
				var uc := Vector2(x - u - 2.0 if t < 0.0 else x + w + u + 2.0, my)
				CizHD.bulut(self, uc, 11.0, Color(renk, 0.3))
				CizHD.isik(self, uc + Vector2(t * 1.0, 0), uc + Vector2(t * 9.0, 0), Color(renk, 0.9), 0.8)
				for s in [-1.0, 1.0]:
					CizHD.isik(self, uc + Vector2(t * 1.5, s * 2.5), uc + Vector2(-t * 2.5, s * 7.5), Color(renk, 0.9), 0.8)
		HudHD.plaka(self, PackedVector2Array([Vector2(x - u, my), Vector2(x - 1, y), Vector2(x + w + 1, y), Vector2(x + w + u, my),
			Vector2(x + w + 1, y + h), Vector2(x - 1, y + h)]), renk.lightened(0.3) if not b[6] else Color("5a6478"))
		var ic := Rect2(x + 1, y + 2.0, w - 2, h - 4.0)
		draw_rect(ic, HudHD.CUKUR)
		var f: float = b[3]
		if b[4] > f:
			draw_rect(Rect2(ic.position.x + ic.size.x * f, ic.position.y, ic.size.x * (b[4] - f), ic.size.y), Color(1.0, 0.95, 0.85, 0.9))
		if f > 0.0:
			var c := Color("fff6e0") if b[5] else renk
			var d := ic.position + Vector2(ic.size.x * f, ic.size.y)
			HudHD.cokgen(self, PackedVector2Array([ic.position, Vector2(d.x, ic.position.y), d, Vector2(ic.position.x, d.y)]), c.lightened(0.35), c.darkened(0.35), c, 0.0)
			draw_rect(Rect2(ic.position, Vector2(ic.size.x * f, 1.1)), Color(1, 1, 1, 0.45))
		var n := 10 if tek else 4
		for i in range(1, n):
			draw_rect(Rect2(ic.position.x + ic.size.x * i / n - 0.5, ic.position.y, 1.0, ic.size.y), Color(HudHD.KOYU, 0.85))
		if not tek:
			return
		for e in [0.5, 0.3]:
			var p := Vector2(ic.position.x + ic.size.x * e, y + 0.3)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-2.2, -1.6), p + Vector2(2.2, -1.6), p + Vector2(0, 2.0)]),
				Color.WHITE if f > e else Color("6d7a90"))
