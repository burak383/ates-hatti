## Flying weapon capsule. Swoops across the screen; shooting
## it releases a weapon item. attrs bits 0-3: weapon item type, bits 4-5: path.
extends Enemy

const VEL := [Vector2(-2, -2), Vector2(2, -2), Vector2(2, -2), Vector2(2, -2)]
const START := [Vector2(-8, 0x50), Vector2(8, 0), Vector2(0, 0xd0), Vector2(8, 0x30)]

var base := Vector2()


func init() -> void:
	coll = 0
	no_player_hit = true
	circular_explosion = false
	sprite_attr = 0x01
	score = 0
	var path := (attrs >> 4) & 3
	vel = VEL[path]
	var start: Vector2 = START[path]
	# start position on screen by flight path (0 keeps the spawn value)
	if start.y != 0:
		pos.y = level.cam.y + start.y
	if start.x != 0:
		pos.x = level.cam.x + (start.x if start.x > 0 else Level.VIEW.x + start.x)
	base = pos
	sprite_code = 0x07
	apply_velocity()


## fly across, bobbing around the start height
func routine_step() -> void:
	var d := pos.y - base.y
	vel.y -= signf(d) * (2.0 / 16.0) if d != 0 else 0.0
	vel.y = clampf(vel.y, -2.0, 2.0)
	sprite_code = 0x07
	apply_velocity()


func _check_offscreen() -> void:
	var s := screen()
	if s.x < -16 or s.x > Level.VIEW.x + 16 or s.y < -32 or s.y > 256:
		remove()


func on_destroyed() -> void:
	level.spawn_enemy("weapon_item", pos, attrs & 0x0f)
	start_explosion()
