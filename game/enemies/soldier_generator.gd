## Soldier generator: an invisible door that sends out two
## soldiers at a time toward the player once it is on screen.
extends Enemy

var left_in_round := 1


func init() -> void:
	hp = 0xf0
	bullets_pass = true
	no_player_hit = true
	pos.x -= 4
	routine = 1


func routine_step() -> void:
	if routine == 1:
		if screen().x >= Level.VIEW.x - 0x18:
			return
		delay = 1
		routine = 2
		return
	delay -= 1
	if delay > 0:
		return
	var p = closest_player()
	var walk_right: bool = p != null and p.pos.x > pos.x
	if p == null or absf(p.pos.x - pos.x) >= 0x18:
		level.spawn_enemy("soldier", pos, 0x81 if walk_right else 0x00)
	delay = 0x20
	left_in_round -= 1
	if left_in_round < 0:
		left_in_round = 1
		delay = level.ates_arasi(0x80)
