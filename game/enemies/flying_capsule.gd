## Flying weapon capsule. Swoops across the screen; shooting
## it releases a weapon item. attrs bits 0-3: weapon item type, bits 4-5: path.
extends Enemy

## v4.0: flight paths: [velocity, where it enters ("sag" right edge, "sol"
## left edge, "" where it was placed), height on screen (0 = as placed)]
const YOLLAR := [
	[Vector2(-1.8, -1.8), "sag", 76.0],
	[Vector2(1.8, -1.8), "sol", 0.0],
	[Vector2(1.8, -1.8), "", 204.0],
	[Vector2(1.8, -1.8), "sol", 52.0],
]
const SALINIM := 0.12        # how hard it swings back to its height
const EN_HIZ := 1.8

var base := Vector2()


func init() -> void:
	coll = 0
	no_player_hit = true
	circular_explosion = false
	sprite_attr = 0x01
	score = 0
	var path := (attrs >> 4) & 3
	var yol: Array = YOLLAR[path]
	vel = yol[0]
	if yol[2] > 0.0:
		pos.y = level.cam.y + yol[2]
	if yol[1] == "sol":
		pos.x = level.cam.x + 8.0
	elif yol[1] == "sag":
		pos.x = level.cam.x + Level.VIEW.x - 8.0
	base = pos
	sprite_code = 0x07
	apply_velocity()


## fly across, bobbing around the start height
func routine_step() -> void:
	var d := pos.y - base.y
	vel.y -= signf(d) * SALINIM if d != 0 else 0.0
	vel.y = clampf(vel.y, -EN_HIZ, EN_HIZ)
	sprite_code = 0x07
	apply_velocity()


func _check_offscreen() -> void:
	var s := screen()
	if s.x < -16 or s.x > Level.VIEW.x + 16 or s.y < -32 or s.y > 256:
		remove()


func on_destroyed() -> void:
	level.spawn_enemy("weapon_item", pos, attrs & 0x0f)
	start_explosion()
