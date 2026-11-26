## v3.0 HD-2D lighting of a level (only with AYARLAR > GRAFİK: HD-2D).
##   * ortam (ambient): a CanvasModulate dims the playfield a little, by
##     theme and part of the level (the shaft is darker than the canyon...),
##   * derinlik (depth): a layer between the background and the playfield
##     softens the background (depth of field) and lays the theme's haze over
##     it, so the playfield stands out (retro review G4),
##   * real 2D lights: lamps, lava, neon signs and fire light up the soldiers
##     and walls around them; explosions, muzzle flashes and impacts flash.
## Other code calls the static helpers (parla, isik_ekle); they do nothing
## in KLASİK mode.
class_name HDIsik
extends Node2D

static var aktif: HDIsik

## theme -> part -> [ambient colour, haze colour, haze amount]
const ORTAM := {
	"gunbatimi": {"": [Color(0.94, 0.88, 0.92), Color(0.55, 0.3, 0.45), 0.16]},
	"fabrika": {"": [Color(0.8, 0.76, 0.82), Color(0.2, 0.12, 0.16), 0.28]},
	"demir": {"": [Color(0.86, 0.84, 0.96), Color(0.22, 0.12, 0.3), 0.22]},
	"magma": {"kanyon": [Color(0.96, 0.86, 0.82), Color(0.6, 0.25, 0.25), 0.14],
		"saft": [Color(0.66, 0.64, 0.76), Color(0.06, 0.05, 0.1), 0.3],
		"reaktor": [Color(0.82, 0.62, 0.62), Color(0.25, 0.02, 0.04), 0.42]},
	"neon": {"cati": [Color(0.78, 0.72, 0.9), Color(0.3, 0.1, 0.35), 0.18],
		"kule": [Color(0.74, 0.7, 0.88), Color(0.08, 0.04, 0.16), 0.4],
		"zirve": [Color(0.78, 0.74, 0.9), Color(0.16, 0.08, 0.24), 0.22]},
	"buzul": {"kar": [Color(0.86, 0.9, 1.0), Color(0.3, 0.4, 0.6), 0.16],
		"us": [Color(0.72, 0.76, 0.88), Color(0.1, 0.12, 0.18), 0.3],
		"pist": [Color(0.84, 0.88, 1.0), Color(0.25, 0.3, 0.5), 0.16]},
	"col": {"col": [Color(1.0, 0.93, 0.86), Color(0.6, 0.35, 0.4), 0.14],
		"rafineri": [Color(0.86, 0.78, 0.74), Color(0.3, 0.12, 0.1), 0.24],
		"depo": [Color(0.88, 0.82, 0.78), Color(0.3, 0.16, 0.12), 0.22],
		"avlu": [Color(1.0, 0.93, 0.86), Color(0.6, 0.35, 0.4), 0.14]},
	"orman": {"orman": [Color(0.84, 0.94, 0.86), Color(0.25, 0.42, 0.38), 0.2],
		"bataklik": [Color(0.74, 0.84, 0.76), Color(0.2, 0.32, 0.26), 0.3],
		"lab": [Color(0.66, 0.78, 0.76), Color(0.04, 0.1, 0.1), 0.34]},
	"tren": {"": [Color(0.96, 0.86, 0.9), Color(0.55, 0.25, 0.35), 0.18]},
	"uzay": {"ic": [Color(0.66, 0.7, 0.82), Color(0.05, 0.06, 0.1), 0.32],
		"dis": [Color(0.74, 0.78, 0.98), Color(0.04, 0.06, 0.2), 0.2],
		"cekirdek": [Color(0.68, 0.82, 0.8), Color(0.02, 0.12, 0.12), 0.3]},
	"cekirdek": {"inis": [Color(0.9, 0.72, 0.72), Color(0.3, 0.05, 0.08), 0.24],
		"koridor": [Color(0.66, 0.6, 0.68), Color(0.06, 0.03, 0.06), 0.34],
		"cekirdek": [Color(0.78, 0.6, 0.64), Color(0.2, 0.02, 0.05), 0.3]},
	# v3.5, 2. aşama
	"dusus": {"": [Color(0.72, 0.66, 0.78), Color(0.25, 0.06, 0.06), 0.24]},
	"karantina": {"": [Color(0.7, 0.7, 0.82), Color(0.08, 0.08, 0.16), 0.3]},
	"kanal": {"": [Color(0.8, 0.86, 0.76), Color(0.04, 0.08, 0.03), 0.26]},
	"batik": {"": [Color(0.66, 0.82, 0.92), Color(0.02, 0.12, 0.2), 0.32]},
	"magara": {"": [Color(0.74, 0.64, 0.86), Color(0.12, 0.04, 0.2), 0.28]},
	"yaban": {"": [Color(0.8, 0.9, 0.82), Color(0.08, 0.2, 0.14), 0.24]},
	"kalinti": {"": [Color(1.0, 0.94, 0.88), Color(0.4, 0.5, 0.6), 0.16]},
	"asansor": {"": [Color(0.8, 0.84, 0.98), Color(0.02, 0.03, 0.1), 0.2]},
	"anagemi": {"": [Color(0.84, 0.78, 0.92), Color(0.1, 0.02, 0.14), 0.24]},
	"kalp": {"": [Color(0.9, 0.72, 0.74), Color(0.2, 0.0, 0.04), 0.26]},
}
const VARSAYILAN := [Color(0.88, 0.86, 0.92), Color(0.2, 0.15, 0.25), 0.2]
const HAVUZ := 24           # flashing lights at the same time

static var _doku: Texture2D
static var _hale: Texture2D
static var _toplama: CanvasItemMaterial

var level
var ortam: CanvasModulate
var derinlik: ShaderMaterial
var _havuz: Array[PointLight2D] = []
var _anlik := []           # [light, frames left, frames, energy]
var _sabit: Array[PointLight2D] = []
var _tema := {}


static func hd() -> bool:
	return Ayar.hd_etkin()


## A radial light picture (white in the middle, fading to nothing).
static func doku() -> Texture2D:
	if _doku == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.55))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 128
		t.height = 128
		_doku = t
	return _doku


## A soft additive halo for glowing things (bullets, sparks).
static func hale() -> Texture2D:
	if _hale == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.9))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.25, Color(1, 1, 1, 0.45))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		_hale = t
	return _hale


static func toplama() -> CanvasItemMaterial:
	if _toplama == null:
		_toplama = CanvasItemMaterial.new()
		_toplama.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _toplama


## An additive halo sprite of `cap` game pixels (child of a bullet etc.).
static func hale_sprite(renk: Color, cap: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = hale()
	s.material = toplama()
	s.modulate = renk
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.scale = Vector2.ONE * cap / 64.0
	s.z_index = -1
	return s


## A short flash of light at p (explosions, muzzle flashes, impacts).
static func parla(p: Vector2, renk: Color, boy := 1.0, sure := 12, guc := 1.2) -> void:
	# v5.32: EKRAN FLAŞLARI açıkken büyük ışık patlamaları (roket, patron) yumuşar
	if boy >= 1.0 and GeriBildirim.flas_azalt():
		guc *= GeriBildirim.flas_olcek()
		boy *= 0.8
	# v5.32: PARLAK IŞIKLAR: KISIK; namlu / isabet / patlama ışıkları yarı güçte, daha küçük
	if Erisim.isik_kisik():
		guc *= 0.5
		boy *= 0.85
	if aktif != null and is_instance_valid(aktif):
		aktif._parla(p, renk, boy, sure, guc)


## A light that stays on `n` (moves and goes with it). Returns it (or null).
static func isik_ekle(n: Node2D, renk: Color, boy := 1.0, guc := 0.8, ofset := Vector2.ZERO) -> PointLight2D:
	if not hd() or n == null:
		return null
	var l := _yeni_isik(renk, boy, guc)
	l.position = ofset
	n.add_child(l)
	return l


static func _yeni_isik(renk: Color, boy: float, guc: float) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = doku()
	l.color = renk
	l.energy = guc * (0.6 if Erisim.isik_kisik() else 1.0)    # v5.32: PARLAK IŞIKLAR: KISIK
	l.texture_scale = boy
	l.blend_mode = Light2D.BLEND_MODE_ADD
	return l


func kur(lv) -> void:
	level = lv
	aktif = self

	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	name = "HDIsik"
	_tema = ORTAM.get(str(level.tema), {})
	ortam = CanvasModulate.new()
	ortam.color = Color.WHITE
	level.add_child(ortam)
	# the depth layer between the background (-10) and the playfield
	var kat := CanvasLayer.new()
	kat.layer = -9
	kat.name = "Derinlik"
	var r := ColorRect.new()
	r.size = Level.VIEW
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	derinlik = ShaderMaterial.new()
	derinlik.shader = preload("res://game/derinlik.gdshader")
	r.material = derinlik
	kat.add_child(r)
	level.add_child(kat)
	for i in HAVUZ:
		var l := _yeni_isik(Color.WHITE, 1.0, 0.0)
		l.enabled = false
		add_child(l)
		_havuz.append(l)
	_sabitleri_bul()
	_ortam_isle()


## Lamps, lava, neon signs: the level's own lights.
func _sabitleri_bul() -> void:
	var tiles: TileMapLayer = level.tiles
	var lav_say := 0
	for c in tiles.get_used_cells():
		var td := tiles.get_cell_tile_data(c)
		if td == null:
			continue
		var ad := str(td.get_custom_data("ad"))
		var p := Vector2(c) * 16.0 + Vector2(8, 8)
		if ad == "lamba_ust":
			_sabit_ekle(p + Vector2(0, -2), Color(1.0, 0.85, 0.6), 1.1, 0.9)
		elif ad.begins_with("lav_ust"):
			lav_say += 1
			if lav_say % 3 == 0:
				_sabit_ekle(p + Vector2(0, -6), Color(1.0, 0.45, 0.15), 1.0, 0.55)
	var lav_layer := level.get_node_or_null("Lav") as TileMapLayer
	if lav_layer:
		var n := 0
		for c in lav_layer.get_used_cells():
			var td := lav_layer.get_cell_tile_data(c)
			var ust := c - Vector2i(0, 1)
			# only the open surface of a pool glows (not lava under floors)
			if td and lav_layer.get_cell_tile_data(ust) == null and tiles.get_cell_tile_data(ust) == null:
				n += 1
				if n % 3 == 0:
					_sabit_ekle(Vector2(c) * 16.0 + Vector2(8, 0), Color(1.0, 0.45, 0.15), 1.1, 0.6)
	# neon signs and other animated decorations
	for s in level.find_children("*", "Sprite2D", true, false):
		if s.get_script() == preload("res://game/sus_anim.gd"):
			var rr: Rect2 = s.region_rect
			var w: float = rr.size.x / maxf(1.0, float(s.hframes))
			var renk := Color(1.0, 0.4, 0.8) if (int(s.position.x) / 16) % 2 == 0 else Color(0.3, 0.9, 1.0)
			_sabit_ekle(s.position + Vector2(w / 2.0, rr.size.y / 2.0), renk, 1.2, 0.7)


func _sabit_ekle(p: Vector2, renk: Color, boy: float, guc: float) -> void:
	var l := _yeni_isik(renk, boy, guc)
	l.position = p
	l.set_meta("guc", guc)
	add_child(l)
	_sabit.append(l)


func _parla(p: Vector2, renk: Color, boy: float, sure: int, guc: float) -> void:
	var l: PointLight2D = null
	for h in _havuz:
		if not h.enabled:
			l = h
			break
	if l == null:
		# all busy: take the one closest to going out
		var en := 0
		for i in _anlik.size():
			if _anlik[i][1] < _anlik[en][1]:
				en = i
		if _anlik.is_empty():
			return
		l = _anlik[en][0]
		_anlik.remove_at(en)
	l.enabled = true
	l.position = p
	l.color = renk
	l.texture_scale = boy
	l.energy = guc
	_anlik.append([l, sure, sure, guc])


func _physics_process(_delta: float) -> void:
	if level == null or not is_instance_valid(level):
		return
	var i := 0
	while i < _anlik.size():
		var a: Array = _anlik[i]
		a[1] -= 1
		if a[1] <= 0:
			a[0].enabled = false
			_anlik.remove_at(i)
			continue
		var t: float = float(a[1]) / float(a[2])
		a[0].energy = a[3] * t * t
		i += 1
	# static lights only near the screen; they flicker a little
	var cam: Vector2 = level.cam
	var ekran := Rect2(cam - Vector2(80, 80), Level.VIEW + Vector2(160, 160))
	var f: int = level.frame
	for l in _sabit:
		var acik := ekran.has_point(l.position)
		l.enabled = acik
		if acik:
			l.energy = float(l.get_meta("guc")) * (0.92 + 0.08 * sin(f * 0.13 + l.position.x * 0.07)) \
				* (0.6 if Erisim.isik_kisik() else 1.0)
	_ortam_isle()


func _ortam_isle() -> void:
	var renk := Color(0, 0, 0)
	var sis := Color(0, 0, 0)
	var miktar := 0.0
	var top := 0.0
	var bg = level.get_node_or_null("ArkaPlan")
	var zones: Array = bg.get_meta("bolgeler", []) if bg else []
	var x: float = level.cam.x + Level.VIEW.x / 2.0
	for bolge in _tema:
		var w := 1.0
		if bolge != "" and not zones.is_empty() and bg.has_method("_zone_alpha"):
			w = bg._zone_alpha(zones, bolge, x)
		elif bolge != "" and _tema.size() > 1:
			w = 1.0 if bolge == _tema.keys()[0] else 0.0
		if w <= 0.0:
			continue
		var d: Array = _tema[bolge]
		renk += d[0] * w
		sis += d[1] * w
		miktar += float(d[2]) * w
		top += w
	if top <= 0.0:
		renk = VARSAYILAN[0]
		sis = VARSAYILAN[1]
		miktar = VARSAYILAN[2]
	else:
		renk /= top
		sis /= top
		miktar /= top
	renk.a = 1.0
	ortam.color = renk
	derinlik.set_shader_parameter("sis_renk", sis)
	derinlik.set_shader_parameter("sis", miktar)
