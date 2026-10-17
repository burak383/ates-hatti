## Grenade: thrown in an arc, explodes on the ground.
## attrs bits 0-1: 1 thrown by a soldier, 2 launched by a generator; bit 7: falls left.
extends Enemy

const VEL := [Vector2(-1, -4), Vector2(-1.25, -1), Vector2(-0.25, -3), Vector2(-0.25, -1)]


func init() -> void:
	coll = 1
	bullets_pass = true
	circular_explosion = true
	no_player_hit = (attrs & 3) != 0
	vel = VEL[attrs & 3]
	if not (attrs & 0x80):
		vel.x = -vel.x
	routine = 1
	sprite_code = 0x29


func routine_step() -> void:
	animate(3)
	apply_velocity()
	vel.y += 0x14 / 256.0
	sprite_attr = [0x01, 0x01, 0x21, 0x01][attrs & 3]
	if vel.y >= 0:
		no_player_hit = false
		sprite_attr = 0x01
	if bg_code(0):
		start_explosion()
		no_player_hit = false   # the blast still hurts
		level.sound("explosion")


func _explode_step() -> void:
	super._explode_step()
	if frame >= 1:
		no_player_hit = true
