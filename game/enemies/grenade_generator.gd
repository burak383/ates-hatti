## Grenade generator: lobs grenades from behind the scenery.
## attrs bits 0-1: grenades per volley - 1; bit 5: grenades fall to the left.
extends Enemy

var per_volley := 0
var left := 0


func init() -> void:
	hp = 0xf0
	bullets_pass = true
	no_player_hit = true
	per_volley = attrs & 3
	left = per_volley
	routine = 1


func routine_step() -> void:
	if routine == 1:
		if screen().x >= Level.VIEW.x - 0x20:
			return
		delay = level.ilk_ates(1)
		routine = 2
		return
	if screen().x < 0x20:
		remove()
		return
	delay -= 1
	if delay > 0:
		return
	level.spawn_enemy("grenade", pos, ((attrs << 2) & 0x80) | 0x02)
	delay = 0x18
	left -= 1
	if left < 0:
		left = per_volley
		delay = level.ates_arasi(0x63)
