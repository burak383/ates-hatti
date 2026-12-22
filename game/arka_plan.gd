## Parallax background of a level. Put it in the level scene with Sprite2D
## children (one per layer). Each child's metadata "hiz" (Vector2) is how fast
## it follows the camera (0 = fixed on screen, 1 = moves with the level);
## its position is where it sits on screen when the camera is at the level's
## bottom-left. Textures repeat horizontally; layers with the metadata
## "dikey" repeat up and down too (inside the shaft of level 3).
## v1.7: a level can have parts with their own layers: the ArkaPlan's
## metadata "bolgeler" lists [name, x where it starts] and each layer's
## "bolge" names its part; the layers fade over as the camera moves on.
## v2.0: a layer's "kayma" (px per frame) slides it on by itself (the
## landscape rushing past the armoured train, drifting clouds).
## v5.19: fizik ara değerlemesiyle uyumlu: kamera konumu kareler arasında
## ara değerlenir (Kamera.cam_onceki) ve HD ölçekte (Ekran.ic > 1) katman
## konumu tam piksele yuvarlanmaz, alt piksel kayar; böylece 120/144 Hz
## ekranda paralaks pürüzsüz akar.
@tool
class_name ArkaPlan
extends CanvasLayer

var level
const GECIS := 96.0      # pixels over which one part's layers fade into the next
## v5.54: bölüm 12-21 arka planları kullanıcının çizimleri (araclar/grafik/v554/arka2.py).
## true yapılırsa "yeni_v554" katmanları atılır, "eski_v554" olanlar (eski çizim) geri gelir.
const ESKI_ARKA2_V554 := false


func _ready() -> void:
	layer = -10
	# Katmanlar kendi ara değerlemesini _process'te yapar (aşağıda); motorunki
	# ikinci kez uygulanıp titremesin.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for c in get_children():
		if Engine.is_editor_hint():
			break
		if c.has_meta("yeni_v554") and ESKI_ARKA2_V554:
			remove_child(c)
			c.free()
		elif c.has_meta("eski_v554") and not ESKI_ARKA2_V554:
			remove_child(c)
			c.free()
	for c in get_children():
		if c is Sprite2D and c.texture:
			c.centered = false
			c.region_enabled = true
			c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			c.region_rect = Rect2(0, 0, Level.VIEW.x, c.texture.get_height())
			c.set_meta("base", c.position)
	if not Engine.is_editor_hint():
		level = get_parent()


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or level == null or not ("cam" in level):
		return
	visible = not Ayar.evren in [32, 64]    # opak ufuk (evren_derinlik) her şeyi kapatır; boşuna çizilmesin
	if not visible:
		return
	var cam: Vector2 = level.cam
	# Ara değerleme açıksa kamera, önceki fizik karesi ile bugünkü arasında
	# çizim anının oranına göre yerleştirilir; kapalıysa oran 0 sayılır.
	var oran := Engine.get_physics_interpolation_fraction()
	var km = level.get("kamera")
	if km != null and is_instance_valid(km) and ProjectSettings.get_setting("physics/common/physics_interpolation", false):
		cam = km.cam_onceki.lerp(level.cam, oran)
	else:
		oran = 0.0
	# ince: iç ölçek 1'den büyükse (HD) bir oyun pikseli birkaç ekran pikseli
	# eder; kesirli kaydırma güvenli, 1'de ise tam piksele yuvarlanır.
	var ince: bool = Ekran.ic > 1
	var bottom: float = max(level.level_size.y - Level.VIEW.y, 0.0)
	var zones: Array = get_meta("bolgeler", [])
	for c in get_children():
		if not (c is Sprite2D) or c.texture == null:
			continue
		var hiz: Vector2 = c.get_meta("hiz", Vector2.ZERO)
		var base: Vector2 = c.get_meta("base", c.position)
		if not zones.is_empty() and c.has_meta("bolge"):
			var a := _zone_alpha(zones, str(c.get_meta("bolge")), cam.x + Level.VIEW.x / 2.0)
			c.visible = a > 0.0
			c.modulate.a = a
			if a <= 0.0:
				continue
		if c.get_meta("dikey", false):
			var dk := Vector2(cam.x * hiz.x, cam.y * hiz.y)
			c.region_rect = Rect2(dk if ince else dk.floor(), Level.VIEW)
			c.position = Vector2.ZERO
			continue
		var kay: float = c.get_meta("kayma", 0.0) * (float(level.frame) + oran)
		var rx: float = cam.x * hiz.x + kay
		c.region_rect.position.x = rx if ince else floorf(rx)
		var ry: float = base.y + (bottom - cam.y) * hiz.y
		c.position.y = ry if ince else floorf(ry)


## How much of part `name` shows when the middle of the screen is at x.
func _zone_alpha(zones: Array, name: String, x: float) -> float:
	for i in zones.size():
		if zones[i][0] != name:
			continue
		var start: float = zones[i][1]
		var end: float = zones[i + 1][1] if i + 1 < zones.size() else INF
		# a part fades in over the one before it (drawn on top of it); the
		# earlier part stays whole until it is covered, then hides
		var a_in := 1.0 if i == 0 else clampf((x - start) / GECIS + 0.5, 0.0, 1.0)
		var covered := end != INF and x >= end + GECIS / 2.0
		return 0.0 if covered else a_in
	return 1.0
