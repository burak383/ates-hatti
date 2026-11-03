## Things that fall (v2.0). attrs:
##   0  an icicle hanging under a ledge ("I" in level 5): it shakes when you
##      come near, then drops. One shot breaks it while it hangs.
##   1  a falling icicle (boss "rain")
##   2  a falling steel plate (debris)
##   3  a falling acid drop
## It breaks on the floor; touching it while it falls kills.
extends Enemy

const G := 0.16

var tur := 0
var t := 0
var titre := 0
var sallan := 0.0


func init() -> void:
	tur = attrs & 3
	bullets_pass = tur != 0
	no_player_hit = false
	hp = 1
	score = 300
	match tur:
		0, 1:
			box = Rect2(-5, 0, 10, 24)
		2:
			box = Rect2(-8, -5, 16, 10)
		3:
			box = Rect2(-4, -6, 8, 12)
	if tur == 0:
		# hang under the ceiling above the marker
		for i in 48:
			if level.col_at(pos.x, pos.y - i * 2) != 0:
				pos.y = floorf((pos.y - i * 2) / 16.0) * 16.0 + 16.0
				break
		routine = 0
	else:
		routine = 2


func _check_offscreen() -> void:
	var s := screen()
	if s.x < -40 or s.x > Level.VIEW.x + 80 or s.y > 280:
		remove()


func routine_step() -> void:
	t += 1
	match routine:
		0:   # hanging, waiting for someone below
			var p = closest_player()
			if p and absf(p.pos.x - pos.x) < 44 and p.pos.y > pos.y and screen().x < Level.VIEW.x - 8:
				routine = 1
				titre = 28
				level.sound("charge")
		1:   # shaking
			titre -= 1
			sallan = 1.0 if (titre >> 1) & 1 else -1.0
			if titre <= 0:
				sallan = 0.0
				routine = 2
				bullets_pass = true
		2:   # falling
			vel.y = minf(vel.y + G, 5.0)
			apply_velocity()
			var uc := pos.y + (24.0 if tur <= 1 else 6.0)
			if level.col_at(pos.x, uc) != 0 and level.bg_collision_code(pos.x, uc) != 4:
				_kir()


func _kir() -> void:
	level.spawn_explosion(pos + Vector2(0, 18 if tur <= 1 else 0))
	level.sound("hit")
	remove()


func on_destroyed() -> void:
	_kir()


func cause_name() -> String:
	return "dusen"


func draw_sprite() -> void:
	var key: String = ["saplit", "saplit", "dusen_1", "dusen_2"][tur]
	Sprites.show(sprite, key)
	sprite.position.x = sallan
	sprite.rotation = 0.0 if tur != 2 else t * 0.15
