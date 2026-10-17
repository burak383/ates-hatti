## Sandbag sniper: hides behind sandbags, pops up to fire.
extends Enemy

var shot := 0


func init() -> void:
	coll = 4
	hp = 5
	no_player_hit = true   # the barricade is cover, touching it does not hurt
	score = 800
	sprite_code = 0x26
	delay = level.ilk_ates(0x67)
	snap_to_ground()


func routine_step() -> void:
	sprite_attr = 0x01 | (0x40 if player_on_left() else 0)
	delay -= 1
	if delay > 0:
		return
	var left := sprite_attr & 0x40 != 0
	fire_at_player(pos + Vector2(-13 if left else 13, 1), 2)
	shot += 1
	delay = 0x10 if shot & 1 else level.ates_arasi(0x80)


func on_destroyed() -> void:
	start_death_fall(0x26)
