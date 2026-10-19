## Spider robot ("Y" in level files, v1.7; art: "Spidbot" by Emcee Flesher,
## OGA-BY 3.0). Crawls on the back wall of the shaft: follows the player up
## and down a little, stops now and then and fires a pair of shots at the
## player. 4 hits. It is on the wall behind you, so touching it is harmless.
extends Enemy

var home := Vector2.ZERO
var t := 0
var hedef_y := 0.0
var duruyor := 0


func init() -> void:
	hp = 4
	score = 600
	box = Rect2(-16, -16, 32, 32)
	no_player_hit = true
	home = pos
	hedef_y = pos.y
	t = randi() % 40
	firing_delay = level.ilk_ates(90)


func _check_offscreen() -> void:
	var s := screen()
	if s.x < -40 or s.y > Level.VIEW.y + 120 or s.y < -160:
		remove()


func routine_step() -> void:
	t += 1
	var p = closest_player()
	if duruyor > 0:
		duruyor -= 1
		if duruyor == 14 and p:
			for off in [-6.0, 6.0]:
				fire_at_player(pos + Vector2(off, 8), 1)
		return
	if p and t % 50 == 0:
		hedef_y = clampf(p.pos.y - 40, home.y - 90, home.y + 60)
	var dy := hedef_y - pos.y
	pos.y += clampf(dy, -0.7, 0.7)
	pos.x = home.x + sin(t * 0.05) * 6.0
	firing_delay -= 1
	if firing_delay <= 0 and p and absf(screen().y - Level.VIEW.y / 2) < 110:
		duruyor = 30
		firing_delay = level.ates_arasi(200)


func on_destroyed() -> void:
	circular_explosion = true
	start_explosion()


func draw_sprite() -> void:
	if dying:
		super.draw_sprite()
		return
	var f := 0 if duruyor > 0 else (t >> 3) % 5
	Sprites.show(sprite, "orumcek_%d" % f)
	sprite.z_index = -1
