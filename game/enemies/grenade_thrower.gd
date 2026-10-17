## Grenade thrower: a soldier lobbing grenades at the player.
## attrs bits 2-3: grenades per volley.
extends Enemy

var per_volley := 0
var left := 0
var throw_anim := 0


func init() -> void:
	coll = 2
	score = 300
	per_volley = (attrs >> 2) & 3
	left = per_volley
	firing_delay = level.ilk_ates(1)
	sprite_code = 0x27
	snap_to_ground()


func routine_step() -> void:
	sprite_attr = 0x01 | (0x40 if player_on_left() else 0)
	sprite_code = 0x27
	if throw_anim > 0:
		throw_anim -= 1
		sprite_code = 0x28
	firing_delay -= 1
	if firing_delay > 0:
		return
	var g = level.spawn_enemy("grenade", pos + Vector2(0, -0x15), (0x80 if sprite_attr & 0x40 else 0) | 0x01)
	if g:
		throw_anim = 0x0c
	firing_delay = 0x18
	left -= 1
	if left < 0:
		left = per_volley
		firing_delay = level.ates_arasi(0x51)


func on_destroyed() -> void:
	start_death_fall(0x27)
