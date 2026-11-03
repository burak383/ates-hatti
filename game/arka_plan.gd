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
@tool
class_name ArkaPlan
extends CanvasLayer

var level
const GECIS := 96.0      # pixels over which one part's layers fade into the next


func _ready() -> void:
	layer = -10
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
	var cam: Vector2 = level.cam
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
			c.region_rect = Rect2(floorf(cam.x * hiz.x), floorf(cam.y * hiz.y), Level.VIEW.x, Level.VIEW.y)
			c.position = Vector2.ZERO
			continue
		var kay: float = c.get_meta("kayma", 0.0) * float(level.frame)
		c.region_rect.position.x = floorf(cam.x * hiz.x + kay)
		c.position.y = floorf(base.y + (bottom - cam.y) * hiz.y)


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
