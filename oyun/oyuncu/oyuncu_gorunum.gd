## v5 motoru: oyuncunun görüntüsü. Oyuncunun durumundan (yerde, koşuyor,
## nişan, ateş, su, merdiven, ölüm) bir kare seçer; kareler eski
## oyununkiyle aynı (KLASİK "p_XX", KOMANDO "pg_*"). Atılırken arkada
## hayaletler bırakır, 2. oyuncuyu yeşile boyar, korumada yanıp söner.
## Ayrıca oyuncunun hasar kutusunu poza göre boyutlar.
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
const HAVA_NISAN := ["y", "u", "f", "d", "f", "f", "a", "f", "f", "d", "f", "u", "y"]
const AYAK := 18.0                  # karelerin kökü ayağın bu kadar üstünde

var oyuncu
var sprite: Sprite2D
var kod := 0
var _kare := 0
var _kare_t := 0
var _kos := 0
var _olum_kare := 0
var _olum_t := 0
var _hayaletler: Array = []         # [Sprite2D, kalan kare]


static var _ikinci: ShaderMaterial


## 2. oyuncunun renkleri: maviler yeşile, kırmızılar sarıya döner.
static func ikinci_renk() -> ShaderMaterial:
	if _ikinci == null:
		var sh := Shader.new()
		sh.code = """
shader_type canvas_item;
vec3 hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}
vec3 rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}
varying vec4 renk;
void vertex() {
	renk = COLOR;
}
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec3 h = hsv(t.rgb);
	if (h.y > 0.22) {
		if (h.x > 0.5 && h.x < 0.8) h.x -= 0.27;          // blue -> green
		else if (h.x < 0.06 || h.x > 0.93) h.x = 0.12;     // red -> yellow
	}
	COLOR = vec4(rgb(h), t.a) * renk;
}
"""
		_ikinci = ShaderMaterial.new()
		_ikinci.shader = sh
	return _ikinci


func _ready() -> void:
	for i in 5:
		var g := Sprites.make_sprite()
		g.top_level = true
		g.z_index = -1
		add_child(g)
		_hayaletler.append([g, 0])
	sprite = Sprites.make_sprite()
	sprite.position = Vector2(0, -AYAK)
	add_child(sprite)
	if oyuncu.no == 2:
		sprite.material = OyuncuGorunum.ikinci_renk()
		for g in _hayaletler:
			g[0].material = sprite.material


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
	Kutular.boyutla(o.hasar_kutusu, Rect2(-5, 3.0 - h, 10, h))
	if kod == 0 or (o.koruma > 0.0 and o.canli() and o.dunya.frame & 1):
		sprite.visible = false
		return
	Sprites.show(sprite, _anahtar(), o.sola)
	# kalkan: eski oyundaki gibi renk yanıp söner
	sprite.modulate = Color(1.6, 1.3, 0.6) if o.kalkan > 0.0 and (o.dunya.frame >> 2) & 1 else Color.WHITE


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
		kod = KOS_ATES[_kare] if hareket else 0x0b
	else:
		kod = KOS[_kare] if hareket else 0x08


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
		return "%s_%s_%s_%d_%d" % [pre, "kosa" if ates else "kos", satir, (_kos / 5) % 8, pal]
	return "%s_%02x_%d" % [pre, kod, pal]


func hayalet() -> void:
	for g in _hayaletler:
		if g[1] <= 0:
			var s: Sprite2D = g[0]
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
