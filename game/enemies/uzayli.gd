## Swamp alien (v2.0, level 7 "C"; art: "Sideview Sci-Fi" by ansimuz, CC0):
## crawls toward you and leaps when you are a few steps away. 4 hits.
extends Enemy

const G := 0.2

var t := 0
var sola := true
var hava := false


func init() -> void:
	hp = 4
	score = 500
	box = Rect2(-16, -12, 32, 27)
	snap_to_ground()
	t = 40 + randi() % 40
	routine = 1


func routine_step() -> void:
	t += 1
	var p = closest_player()
	if hava:
		vel.y += G
		apply_velocity()
		var code: int = level.bg_collision_code(pos.x, pos.y + 0x10)
		if vel.y > 0 and code != 0 and code != 4:
			snap_to_bg(0x10, code)
			hava = false
			vel = Vector2.ZERO
			t = 0
		return
	if p:
		sola = p.pos.x < pos.x
	var dir := -1.0 if sola else 1.0
	# turn back at the edge of the ground or at a wall
	var ahead := pos.x + dir * 14
	var zemin: int = level.bg_collision_code(ahead, pos.y + 0x14)
	if zemin == 0 or level.is_wall(ahead, pos.y):
		vel.x = 0
	else:
		vel.x = dir * 0.75
	apply_velocity()
	var code: int = level.bg_collision_code(pos.x, pos.y + 0x10)
	if code != 0 and code != 4:
		snap_to_bg(0x10, code)
	if p and t > 70 and absf(p.pos.x - pos.x) < 110 and absf(p.pos.x - pos.x) > 30:
		hava = true
		vel = Vector2(dir * 2.0, -3.6)
		level.sound("creature_jump")


func cause_name() -> String:
	return "uzayli"


func on_destroyed() -> void:
	circular_explosion = false
	start_explosion()


func draw_sprite() -> void:
	if dying:
		super.draw_sprite()
		return
	var key := "uzayli_zipla" if hava else "uzayli_yuru_%d" % ((t >> 3) % 6)
	Sprites.show(sprite, key, sola)
