## Parallax background of a level. Put it in the level scene with Sprite2D
## children (one per layer). Each child's metadata "hiz" (Vector2) is how fast
## it follows the camera (0 = fixed on screen, 1 = moves with the level);
## its position is where it sits on screen when the camera is at the level's
## bottom-left. Textures repeat horizontally.
@tool
class_name ArkaPlan
extends CanvasLayer

var level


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
	for c in get_children():
		if not (c is Sprite2D) or c.texture == null:
			continue
		var hiz: Vector2 = c.get_meta("hiz", Vector2.ZERO)
		var base: Vector2 = c.get_meta("base", c.position)
		c.region_rect.position.x = floorf(cam.x * hiz.x)
		c.position.y = floorf(base.y + (bottom - cam.y) * hiz.y)
