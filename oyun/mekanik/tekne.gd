## v5.3 NEHİR GEÇİDİ: oyuncuların bindiği devriye teknesi.
##
## Bölüm başlığındaki "tekne: 42 120:54 dur:262" ile kurulur: bölüm başlayınca
## kısa bir süre bekler, sonra akıntıyla kendi kendine sağa gider (42 px/s;
## 120. sütundan sonra 54), "dur" sütununda iskeleye yanaşıp durur.
##
## Teknenin yeri kare sayısının bir fonksiyonudur (konum(kare)): baştan bir
## kez hesaplanır, böylece her kare aynı yerde olur ve test botu ileriyi
## görebilir. StaticBody2D'dir; Godot kendi başına kimseyi taşımaz - güverte
## üstündeki oyuncu, teknenin o karedeki hızını kendi hızına ekler
## (Oyuncu._oyun_fizik, Hayalet.adim). Güverte tek yönlü bir platformdur.
## Kökü güvertenin sol ucunda, yürünen yüzeyin hizasında.
class_name Tekne
extends StaticBody2D

const GENIS := 132.0                # yürünen güverte (px)
const BEKLE := 90                   # kalkıştan önce (kare)
const IVME := 30.0                  # px/s²
const RESIM_KAYMA := Vector2(-11, -10)

var dunya
var hiz_taban := 42.0
var bolgeler: Array = []            # [x (px), hız] sırayla
var dur_x := INF                    # pruva bu x'e gelince durur
var konumlar := PackedFloat32Array()
var bas_x := 0.0
var _sekil: CollisionShape2D
var _resim: Sprite2D
var _resim_kayma := Vector2.ZERO
var _kopuk: Node2D
var _motor_ses := false
var _evren := -1

func _gorunum_sec() -> void:
	_evren = Ayar.evren
	_resim.material = null
	_resim.region_enabled = false
	_resim.region_filter_clip_enabled = false
	_resim.region_rect = Rect2()
	_resim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_resim.scale = Vector2.ONE
	_resim_kayma = RESIM_KAYMA
	# v5.6: Blender'da render edilmiş tekne (araclar/grafik/blender/tekne_3d.py);
	# tekne.json resimdeki güverte çizgisinin yerini söyler
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://assets/v56/tekne.json")) \
			if FileAccess.file_exists("res://assets/v56/tekne.json") else null
	if Ayar.evren==64:
		# Fiziksel güverte atlasın 178. satırında, yatayda 132 px.
		_resim.texture = _atlas06()
		_resim.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_resim.region_enabled = true
		_resim.region_filter_clip_enabled = true
		_resim.region_rect = Rect2(12,148,575,116)
		_resim.scale = Vector2(0.275,0.275)
		_resim_kayma = Vector2(-12,-8.25)
	elif j is Dictionary and ResourceLoader.exists("res://assets/v56/tekne.png"):
		_resim.texture = load("res://assets/v56/tekne.png")
		_resim_kayma = -Vector2(roundf(j.capa[0]), roundf(j.capa[1]))
	else:
		_resim.texture = load("res://assets/v53/tekne.png")
	if _evren in [8,32]:
		var m := ShaderMaterial.new()
		m.shader = preload("res://game/evren_figuru.gdshader")
		m.set_shader_parameter("arsiv",_evren==8)
		_resim.material = m
	_resim.position = _resim_kayma
	if _resim.is_inside_tree():
		_resim.reset_physics_interpolation()



func kur(d, tanim: String, x: float, y: float) -> void:
	dunya = d
	for p in tanim.split(" ", false):
		if p.begins_with("dur:"):
			dur_x = float(p.get_slice(":", 1)) * 16.0
		elif p.contains(":") and p.get_slice(":", 0).is_valid_float():
			bolgeler.append([float(p.get_slice(":", 0)) * 16.0, float(p.get_slice(":", 1))])
		elif p.is_valid_float():
			hiz_taban = float(p)
	bas_x = x
	global_position = Vector2(x, y)
	collision_layer = Katman.bit(Katman.PLATFORM)
	collision_mask = 0
	_sekil = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(GENIS, 6)
	_sekil.shape = r
	_sekil.position = Vector2(GENIS / 2.0, 3)
	_sekil.one_way_collision = true
	_sekil.one_way_collision_margin = 6.0
	add_child(_sekil)
	_resim = Sprite2D.new()
	_resim.centered = false
	_gorunum_sec()
	add_child(_resim)
	_kopuk = Kopuk.new()
	_kopuk.tekne = self
	add_child(_kopuk)
	_yolu_hesapla()


## Kalkıştan iskeleye kadar her karenin x'i.
func _yolu_hesapla() -> void:
	konumlar.clear()
	var x := bas_x
	# Maraton doğrudan iskelede başlar. Burada kalkış beklemesi oyuncuyu
	# kıyı yerine ekran dışında kalan güverteye ışınlamasın.
	if is_finite(dur_x) and is_equal_approx(x+GENIS,dur_x):
		konumlar.append(x)
		return
	var v := 0.0
	var dt := 1.0 / 60.0
	for k in BEKLE:
		konumlar.append(x)
	var guvenlik := 0
	while guvenlik < 60 * 60 * 20:
		guvenlik += 1
		var pruva := x + GENIS
		var hedef := _bolge_hizi(pruva)
		var kalan := dur_x - pruva
		# iskeleye yaklaşınca yavaşla (v² = 2 a s)
		if kalan < INF:
			hedef = minf(hedef, sqrt(maxf(0.0, 2.0 * IVME * 0.8 * kalan)))
		v = move_toward(v, hedef, IVME * dt)
		x += v * dt
		if x + GENIS >= dur_x:
			x = dur_x - GENIS
			konumlar.append(x)
			break
		if v <= 0.05 and kalan < 2.0:
			konumlar.append(x)
			break
		konumlar.append(x)


func _bolge_hizi(px: float) -> float:
	var h := hiz_taban
	for b in bolgeler:
		if px >= b[0]:
			h = b[1]
	return h


## O karede güvertenin sol ucu.
func konum(kare: int) -> float:
	if konumlar.is_empty():
		return bas_x
	return konumlar[clampi(kare, 0, konumlar.size() - 1)]


## O karedeki hız (px/s).
func hiz(kare: int) -> float:
	return (konum(kare) - konum(kare - 1)) * 60.0


## Hâlâ yolda mı (iskeleye varmadı)?
func gidiyor(kare: int) -> bool:
	return kare < konumlar.size() - 1


func yanasti(kare: int) -> bool:
	return not gidiyor(kare)


## Dünya her karenin başında çağırır (oyuncular yürümeden önce).
func adim(kare: int) -> void:
	if _evren!=Ayar.evren:
		_gorunum_sec()
	_yerlestir(kare)
	var g := gidiyor(kare) and kare >= BEKLE
	if g and not _motor_ses:
		_motor_ses = true
		Ses.ortam("motor", -8.0)
	elif not g and _motor_ses:
		_motor_ses = false
		Ses.ortam_dur("motor")
	if _motor_ses:
		Ses.ortam_duzey("motor", -8.0 if not dunya.duraklatildi else -30.0)
	# hafif sallantı (yalnız resim; güverte düz kalır ki ayaklar oynamasın)
	if _resim.region_enabled:
		_resim.position.y = _resim_kayma.y + (sin(kare*TAU/48.0)*0.33 if g and not Erisim.sakin() else 0.0)
	else:
		_resim.position.y = _resim_kayma.y + (1.0 if (kare / 24) % 2 == 0 and g else 0.0)


## Hayalet ileriyi denerken teknenin o karedeki yerine koyar.
func _yerlestir(kare: int) -> void:
	global_position.x = konum(kare)
	force_update_transform()


func gercege_don() -> void:
	_yerlestir(dunya.frame)


func _exit_tree() -> void:
	if _motor_ses:
		Ses.ortam_dur("motor")


## Bu nokta (ayak) güvertenin üstünde mi?
func ustunde(ayak: Vector2) -> bool:
	var x0 := global_position.x
	return ayak.x >= x0 - 4.0 and ayak.x <= x0 + GENIS + 4.0 and absf(ayak.y - global_position.y) <= 3.0


## Güvertenin ortası (doğuş için).
func orta() -> float:
	return global_position.x + GENIS * 0.55


## Pruvanın x'i (mayın / bot çarpması için).
func pruva() -> float:
	return global_position.x + GENIS + 12.0


## Kıç tarafında motor köpüğü, pruvada su sıçraması.
class Kopuk extends Node2D:
	var tekne: Tekne
	var _p: Array = []      # [x, y, vx, vy, ömür] (teknenin yerine göre)

	# 60 Hz fizik adımı başına en fazla bir damla. Görsel rastgelelik oyunu etkilemez.
	var _rng := RandomNumberGenerator.new()

	func _physics_process(delta: float) -> void:
		var d = tekne.dunya
		if d == null or d.duraklatildi:
			return
		var v: float = tekne.hiz(d.frame)
		if v > 1.0 and _p.size() < 60:
			var r := _rng.randf()
			if r < 0.6:
				_p.append([-8.0 + _rng.randf() * 4.0, 13.0, -v * 0.6 - _rng.randf() * 20.0, -_rng.randf() * 30.0, 0.5])
			else:
				_p.append([GENIS + 10.0 + _rng.randf() * 6.0, 10.0, _rng.randf() * 20.0, -20.0 - _rng.randf() * 30.0, 0.35])
		for p in _p:
			p[0] += p[2] * delta - v * delta
			p[1] += p[3] * delta
			p[3] += 120.0 * delta
			p[4] -= delta
		_p = _p.filter(func(p): return p[4] > 0.0)
		queue_redraw()

	func _draw() -> void:
		for p in _p:
			var a: float = clampf(p[4] * 2.0, 0.0, 1.0)
			draw_rect(Rect2(floorf(p[0]), floorf(p[1]), 2, 1), Color(0.9, 0.97, 1.0, 0.8 * a))

static var _doku06: Texture2D

static func _atlas06() -> Texture2D:
	if not _doku06:
		_doku06 = load("res://assets/hd/arac06.png")
	return _doku06
