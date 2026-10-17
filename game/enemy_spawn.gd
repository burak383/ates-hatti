## A spawn point for one enemy. Drag these around (or duplicate them) in the
## level scene to place enemies; the level creates the enemy when the camera
## reaches the point, exactly once.
@tool
extends Marker2D

## soldier, sniper, flying_capsule, soldier_generator, grenade_generator,
## grenade_thrower, sandbag_sniper, turret, drone, boss_tank, boss_mech,
## ara_kaya, ara_tirpan (mid-bosses)
@export var enemy_type := "soldier":
	set(v):
		enemy_type = v
		queue_redraw()
## Behaviour bits (meaning depends on the enemy, see its script):
## soldier 1 = enters from the left, 2 = turns toward the player;
## sniper 0-3 shots per volley - 1; flying_capsule 0-6 = item
## (H, Y, L, A, T, K, bomb) + 16/32/48 for other flight paths.
@export_range(0, 63) var attrs := 0:
	set(v):
		attrs = v
		queue_redraw()

const PREVIEW := {
	"soldier": "e_1c_3", "sniper": "e_24_1", "flying_capsule": "e_07_1",
	"soldier_generator": "e_1c_1", "grenade_generator": "e_2a_2", "grenade_thrower": "e_27_1",
	"sandbag_sniper": "e_26_1", "turret": "e_45_0", "boss_tank": "boss_hull_0",
	"kontrol": "bayrak_1", "drone": "e_50_0", "boss_mech": "mech_yuru_0",
}
static var _atlas: Texture2D
static var _index := {}


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	if _atlas == null and ResourceLoader.exists("res://assets/sprites.png"):
		_atlas = load("res://assets/sprites.png")
		_index = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites.json"))
	var key: String = PREVIEW.get(enemy_type, "")
	if enemy_type == "flying_capsule":
		key = "e_%02x_1" % (0x08 + (attrs & 0x0f))
	var o = _index.get(key) if _atlas else null
	if o:
		var col := Color(1, 1, 1, 0.5) if enemy_type.ends_with("generator") else Color.WHITE
		draw_texture_rect_region(_atlas, Rect2(-o[4], -o[5], o[2], o[3]), Rect2(o[0], o[1], o[2], o[3]), col)
	else:
		draw_rect(Rect2(-8, -8, 16, 16), Color(1, 0, 1, 0.6))
	draw_string(ThemeDB.fallback_font, Vector2(-24, -22), enemy_type, HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
