## Swamp gas vent (v2.0, level 7 "Z"): it bubbles and glows, then a cloud
## of poison gas pours out to its left and sinks to the floor (the same gas
## as the tank's: lie down under it, or wait). Can't be destroyed.
## attrs: phase (x 30 frames).
extends Enemy

const ARA := 210
const UYAR := 50

var t := 0
var evre := 0


func init() -> void:
	hp = 0xff
	bullets_pass = true
	no_player_hit = true
	snap_to_ground(0)
	pos.y = floorf((pos.y + 15.0) / 16.0) * 16.0
	t = 40 + attrs * 30


func _check_offscreen() -> void:
	if screen().x < -200:
		remove()


func routine_step() -> void:
	t -= 1
	match evre:
		0:
			if t <= 0 and screen().x < Level.VIEW.x - 40 and screen().x > 40:
				evre = 1
				t = UYAR
				level.sound("gas")
		1:
			if t <= 0:
				# the cloud spreads to the left of its anchor point
				level.spawn_enemy("zehir_gazi", pos + Vector2(70, -20), int(pos.y))
				evre = 0
				t = level.ates_arasi(ARA)


func cause_name() -> String:
	return "gaz_bacasi"


func draw_sprite() -> void:
	var on := evre == 1 and (t >> 2) & 1 == 0
	Sprites.show(sprite, "baca_%d" % (1 if on else 0))
