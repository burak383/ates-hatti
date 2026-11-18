## v5 motoru: oyuncunun görüntüsü. Oyuncunun durumundan (yerde, koşuyor,
## nişan, ateş, su, merdiven, ölüm) bir kare seçer; kareler eski
## oyununkiyle aynı (KLASİK "p_XX", KOMANDO "pg_*"). Atılırken arkada
## hayaletler bırakır, 2. oyuncuyu yeşile boyar, korumada yanıp söner.
## Ayrıca oyuncunun hasar kutusunu poza göre boyutlar.
## v5.19: suda yüzerken göğsüne kadar suya gömülür (dalınca yalnız miğfer
## görünür); elindeki silahın renginde boyanır (silah_boya.gdshader, 2.
## oyuncu rengi de aynı gölgelendiricide); yeni silahta kısa parlama.
## v5.20: doğuşta gökten ışık sütunu (DogusIsini) iner, karakter ışının
## içinde incecik belirip yerine oturur; ölü karakter yok olmadan önce
## yanıp söner.
class_name OyuncuGorunum
extends Node2D

const KOS := [0x01, 0x02, 0x03, 0x04, 0x02, 0x05]
const KOS_ATES := [0x06, 0x07, 0x08, 0x09, 0x07, 0x0a]
const KOS_YUKARI := [0x0c, 0x0d, 0x0e, 0x0f, 0x0d, 0x10]
const KOS_ASAGI := [0x11, 0x12, 0x13, 0x14, 0x12, 0x15]
const SU := [0x25, 0x26, 0x27, 0x28, 0x29, 0x2a, 0x2b]
const OLUM := [0x1e, 0x1f, 0x20, 0x21, 0x1e, 0x22]
const KOS_SATIR := {0x01: "n", 0x02: "n", 0x03: "n", 0x04: "n", 0x05: "n",
	0x06: "f", 0x07: "f", 0x08: "f", 0x09: "f", 0x0a: "f",
	0x0c: "u", 0x0d: "u", 0x0e: "u", 0x0f: "u", 0x10: "u",
	0x11: "d", 0x12: "d", 0x13: "d", 0x14: "d", 0x15: "d"}
const KOS_KARE := 24                # v5.31: KOMANDO koşu döngüsündeki kare sayısı
const HAVA_NISAN := ["y", "u", "f", "d", "f", "f", "a", "f", "f", "d", "f", "u", "y"]
const AYAK := 18.0                  # karelerin kökü ayağın bu kadar üstünde

# Suda yüzme (v5.19): çizim SU_BATMA px aşağı kayar; dalınca (dalgin) yalnız
# DALIS_GORUNUR px'i su yüzeyinin (SU_YUZEY) üstünde kalır. Yüzeyin altı
# region_rect ile kesilir.
const SU_BATMA := 20.0
const DALIS_GORUNUR := 5.0
const SU_YUZEY := -FizikKurucu.YUZEY

var oyuncu
var sprite: Sprite2D
var kod := 0
var _kare := 0
var _kare_t := 0
var _kos := 0
var _olum_kare := 0
var _olum_t := 0
var _hayaletler: Array = []         # [Sprite2D, kalan kare]
var _su_halka: SuHalkasi       # suyun yüzeyindeki küçük halka (yüzerken)
var _parla_t := 0              # yeni silah parlamasının kalan karesi
var _parla_renk := Color.WHITE


# Silah boyası: hem silahı rengine boyar hem 2. oyuncunun renklerini
# (maviler yeşile, kırmızılar sarıya) çevirir. Eskiden 2. oyuncu için
# kodla üretilen ayrı bir gölgelendirici vardı; ikisi tek dosyada birleşti.
const SILAH_BOYA := preload("res://oyun/oyuncu/silah_boya.gdshader")
var _boya: ShaderMaterial


func _ready() -> void:
	for i in 5:
		var g := Sprites.make_sprite()
		g.top_level = true
		g.z_index = -1
		# Hayaletler top_level olduğundan fizik ara değerlemesi onları (0,0)'dan
		# kaydırırdı; kapalı (v5.19).
		g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(g)
		_hayaletler.append([g, 0])
	sprite = Sprites.make_sprite()
	sprite.position = Vector2(0, -AYAK)
	add_child(sprite)
	_su_halka = SuHalkasi.new()
	_su_halka.position = Vector2(0, SU_YUZEY)
	_su_halka.visible = false
	add_child(_su_halka)
	_boya = ShaderMaterial.new()
	_boya.shader = SILAH_BOYA
	_boya.set_shader_parameter("ikinci", oyuncu.no == 2)
	sprite.material = _boya
	for g in _hayaletler:
		g[0].material = _boya


# Elindeki silahın rengini gölgelendiriciye verir: boyanacak bölge namlu
# çizgisidir (a: namlu ucu, b: geriye doğru `boy` px; çapraz nişanda daha uzun).
# "normal" silahta ve atılma / koşu dışı durumlarda boya kapalıdır (guc 0).
func _silah_boya(o) -> void:
	var v: SilahVerisi = o.tabanca.veri()
	var guc := 0.0 if v.kimlik == "normal" or not o.dm.ad in ["oyun", "atil"] else 0.85
	_boya.set_shader_parameter("guc", guc)
	if guc == 0.0:
		return
	var egimde: bool = v.yayilim == 0.0 and o.egimde()
	var namlu: Vector2 = o.tabanca.namlu_konum(o.nisan, egimde, o.tabanca.durum())
	var yon := Vector2.from_angle(deg_to_rad(Tabanca.aci_derece(o.nisan, egimde)))
	var uc: Vector2 = namlu - yon * 2.0 - sprite.position
	_boya.set_shader_parameter("a", uc)
	var boy := 30.0 if absf(yon.x) > 0.3 and absf(yon.y) > 0.3 else 24.0
	_boya.set_shader_parameter("b", uc - yon * boy)
	_boya.set_shader_parameter("renk", v.renk)


const BELIRME := 12     # kare: doğuşta karakterin ışının içinde incecik belirme süresi
var _belir_t := 0


# v5.20: doğuş (bölüm başı, can kaybı, çukurdan kurtulma). Gökten ışık sütunu
# iner; karakter ince başlayıp (_belir_t) yerine oturur. Sütunun rengi 1.
# oyuncuda mavi, 2.'de yeşildir.
func dogus_efekti() -> void:
	_belir_t = BELIRME
	var o = oyuncu
	var e := DogusIsini.new()
	e.position = o.global_position
	e.ust = o.dunya.cam.y - o.global_position.y - 8.0
	e.renk = Color(0.55, 0.85, 1.0) if o.no == 1 else Color(0.6, 1.0, 0.6)
	o.dunya.efektler.add_child(e)
	HDIsik.parla(o.global_position + Vector2(0, -18), e.renk, 1.4, 20, 0.5)


# Yeni silah alınca karakter silahın renginde parlar (v5.19).
func silah_parla(renk: Color) -> void:
	_parla_renk = renk
	_parla_t = 28


func guncelle(_delta: float) -> void:
	_hayaletleri_isle()
	var o = oyuncu
	var h: float = 32.0 + (Oyuncu.BAS_PAYI_PG if Ayar.karakter_onek() == "pg" else 0.0)
	match o.dm.ad:
		"oyun", "atil", "merdiven":
			_kod_hesapla()
			if o.yatiyor():
				h = 13.0
			elif not o.is_on_floor() and o.zipliyor:
				h = 22.0
		"vuruldu", "yerde_olu":
			_olum_t -= 1
			if _olum_t <= 0:
				_olum_t = 6
				_olum_kare = mini(_olum_kare + 1, 5)
			kod = OLUM[_olum_kare]
		_:
			kod = 0
	if o.dm.ad == "vuruldu" and o.dm.kare == 1:
		_olum_kare = 0
		_olum_t = 6
	# Suda yüzerken hasar kutusu aşağıda görünen kısma göre boyutlanır (aşağıda).
	var suda_yuzuyor: bool = o.suda and o.canli() and o.dm.ad == "oyun"
	if not suda_yuzuyor:
		Kutular.boyutla(o.hasar_kutusu, Rect2(-5, 3.0 - h, 10, h))
	_su_halka.visible = suda_yuzuyor
	sprite.position.y = -AYAK
	sprite.scale = Vector2.ONE
	if _belir_t > 0:
		_belir_t -= 1
	# Ölü karakter, yok olmadan önceki son anlarda (1,15 sn sonrası) yanıp söner.
	var soner: bool = o.dm.ad == "yerde_olu" and o.dm.sure > 1.15 and (o.dunya.frame >> 1) & 1
	if kod == 0 or soner or (o.koruma > 0.0 and o.canli() and _belir_t <= 0 and o.dunya.frame & 1):
		sprite.visible = false
		return
	Sprites.show(sprite, _anahtar(), o.sola)
	# Doğuş belirmesi: önce ince ve uzun, sonra normal boya iner.
	if _belir_t > 0:
		var k := float(_belir_t) / BELIRME
		sprite.scale = Vector2(1.0 - 0.7 * k, 1.0 + 0.9 * k)
	if suda_yuzuyor and sprite.region_enabled:
		# Göğse kadar suya gömül, 24 karede bir 1 px hafif sallan; dalınca
		# yalnız miğfer görünsün. Su yüzeyinin altı kesilir ve hasar kutusu
		# görünen kısma küçülür.
		sprite.position.y = -AYAK + SU_BATMA + su_sallanma(o.dunya.frame)
		if o.dalgin():
			sprite.position.y = SU_YUZEY - DALIS_GORUNUR - sprite.offset.y
		var ust: float = sprite.position.y + sprite.offset.y
		var gorunur := clampf(SU_YUZEY - ust, 0.0, sprite.region_rect.size.y)
		sprite.region_rect.size.y = gorunur
		Kutular.boyutla(o.hasar_kutusu, Rect2(-5, ust + 2.0, 10, maxf(gorunur - 2.0, 6.0)))
	_silah_boya(o)
	# kalkan: eski oyundaki gibi renk yanıp söner
	sprite.modulate = Color(1.6, 1.3, 0.6) if o.kalkan > 0.0 and (o.dunya.frame >> 2) & 1 else Color.WHITE
	# Yeni silah parlaması: 28 kare boyunca dört karede bir silah renginde göz kırpar.
	if _parla_t > 0:
		_parla_t -= 1
		if (_parla_t >> 2) & 1:
			sprite.modulate = Color(1, 1, 1).lerp(_parla_renk * 2.2, 0.55)


# Suda yüzen oyuncunun hafif aşağı yukarı sallanması: 24 karede bir 0 / 1 px.
# (Kutu ve silah ucu da aynı değeri kullanabilsin diye static.)
static func su_sallanma(kare: int) -> float:
	return 1.0 if (kare / 24) % 2 == 1 else 0.0


func _kod_hesapla() -> void:
	var o = oyuncu
	var g: Girdi = o.girdi
	var ates: bool = o.tabanca.geri_tepme > 0.0
	var hareket := g.yatay() != 0.0
	if o.dm.ad == "merdiven":
		kod = 0x18
		return
	if o.suda:
		var y := 2 if g.basili(Girdi.ASAGI) else 0
		if ates and y == 0:
			y = 4
			if g.basili(Girdi.YUKARI):
				y = 6 if hareket else 5
		kod = SU[y]
		return
	if o.dm.ad == "atil":
		kod = KOS[3]
		return
	if not o.is_on_floor():
		if o.zipliyor:
			_kare_t += 1
			if _kare_t >= 5:
				_kare_t = 0
				_kare = (_kare + 1) % 4
			kod = 0x1a + _kare
		else:
			kod = 0x01
		return
	if hareket:
		_kos += 1
		_kare_t += 1
		if _kare_t >= 6:
			_kare_t = 0
			_kare = (_kare + 1) % 6
	else:
		_kare_t = 0
		_kare = 2
	if g.basili(Girdi.ASAGI) or g.basili(Girdi.YUKARI):
		if hareket:
			kod = (KOS_ASAGI if g.basili(Girdi.ASAGI) else KOS_YUKARI)[_kare]
		else:
			var s := 0 if g.basili(Girdi.ASAGI) else 2
			if g.basili(Girdi.ASAGI) and o.egimde():
				s = 4
			if ates:
				s += 1
			kod = [0x16, 0x17, 0x18, 0x19, 0x23, 0x24][s]
	elif ates:
		kod = KOS_ATES[_kare] if hareket else 11
	else:
		kod = KOS[_kare] if hareket else 8


## Seçilen görünümde (AYARLAR > KARAKTER) karenin anahtarı.
func _anahtar() -> String:
	var o = oyuncu
	var pal := 0
	var pre: String = Ayar.karakter_onek()
	if o.dm.ad == "merdiven":
		if pre == "pg":
			if o.tabanca.geri_tepme > 0.0:
				return "pg_merdiven_ates_%d" % pal
			return "pg_merdiven_%d_%d" % [(o.merdiven_adim / 8) % 4, pal]
		return "%s_18_%d" % [pre, pal]
	if pre == "p" or not o.canli():
		return "%s_%02x_%d" % [pre, kod, pal]
	var ates: bool = o.tabanca.geri_tepme > 0.0
	if not o.is_on_floor() and o.zipliyor and not o.suda and o.dm.ad == "oyun":
		return "%s_%s_%s_%d" % [pre, "ziplaa" if ates else "zipla", HAVA_NISAN[clampi(o.nisan, 0, 12)], pal]
	if o.dm.ad == "oyun" and o.girdi.yatay() != 0.0 and o.is_on_floor() and not o.suda and KOS_SATIR.has(kod):
		var satir: String = KOS_SATIR[kod]
		if satir == "f":
			ates = true
		# v5.31: koşu 24 kare (RIFE ara kareleri, araclar/grafik/v531); döngü
		# süresi eskisiyle aynı (40 fizik karesi), kare başına 5/3 fizik karesi
		return "%s_%s_%s_%d_%d" % [pre, "kosa" if ates else "kos", satir, (_kos * 3 / 5) % KOS_KARE, pal]
	return "%s_%02x_%d" % [pre, kod, pal]


func hayalet() -> void:
	for g in _hayaletler:
		if g[1] <= 0:
			var s: Sprite2D = g[0]
			# v5.31: kare atlas yerine Sprites.ust dokusundan da gelebilir
			s.texture = sprite.texture
			s.region_enabled = sprite.region_enabled
			s.region_rect = sprite.region_rect
			s.offset = sprite.offset
			s.flip_h = sprite.flip_h
			s.global_position = sprite.global_position
			s.visible = sprite.visible
			g[1] = 12
			return


func _hayaletleri_isle() -> void:
	for g in _hayaletler:
		var s: Sprite2D = g[0]
		if g[1] > 0:
			g[1] -= 1
			s.modulate = Color(0.45, 0.95, 1.6, g[1] / 16.0)
		s.visible = g[1] > 0


# Yüzen oyuncunun su yüzeyindeki halkası: ortada ince çizgi, iki yanda
# dışa kayan köpük noktaları (v5.19).
class SuHalkasi extends Node2D:
	var _t := 0.0

	func _process(delta: float) -> void:
		if visible:
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var g := 9.0 + sin(_t * 6.0) * 1.0
		var ac := Color(0.85, 0.97, 1.0, 0.85)
		draw_line(Vector2(-g, 0), Vector2(g, 0), ac, 1.0)
		draw_line(Vector2(-g - 3.0, 1), Vector2(-g + 2.0, 1), Color(0.6, 0.85, 1.0, 0.6), 1.0)
		draw_line(Vector2(g - 2.0, 1), Vector2(g + 3.0, 1), Color(0.6, 0.85, 1.0, 0.6), 1.0)
		var k := fmod(_t * 14.0, 6.0)
		draw_rect(Rect2(-g - 1.0 - k, -1, 1, 1), Color(1, 1, 1, 0.7 - k * 0.1))
		draw_rect(Rect2(g + k, -1, 1, 1), Color(1, 1, 1, 0.7 - k * 0.1))


# v5.20: doğuş ışık sütunu. SURE saniyede daralarak söner; `ust` sütunun
# tepesinin (ekranın üstü) ayağa göre yüksekliği. Oyuncu doğuşunda ve Asker
# Kapısı ışınlanmasında (kızıl renkle) kullanılır.
class DogusIsini extends Node2D:
	const SURE := 0.42
	var ust := -140.0
	var renk := Color(0.55, 0.85, 1.0)
	var _t := 0.0

	func _ready() -> void:
		z_index = 4

	func _process(delta: float) -> void:
		_t += delta
		if _t >= SURE:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := _t / SURE
		var a := 1.0 - k
		var w := lerpf(13.0, 1.0, k * k)
		draw_rect(Rect2(-w, ust, w * 2.0, -ust), Color(renk, 0.22 * a))
		draw_rect(Rect2(-w * 0.45, ust, w * 0.9, -ust), Color(renk.lightened(0.6), 0.5 * a))

		var r := 4.0 + 22.0 * k
		draw_rect(Rect2(-r, -1.0, r * 2.0, 1.0), Color(renk.lightened(0.5), a))
		for i in 5:
			var x := (i - 2) * 5.0 + sin(i * 2.4) * 2.0
			var y := -6.0 - k * (22.0 + i * 7.0)
			draw_rect(Rect2(floorf(x), floorf(y), 1, 2), Color(1, 1, 1, a))
