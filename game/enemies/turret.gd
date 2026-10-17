## Ground turret: a hatch that opens when it comes on screen; the dome rises
## and its barrel turns toward the player (5 directions) and fires shells.
## attrs bit 0: never fires (decoy).
extends Enemy

const DIRS := [Vector2(-1, 0), Vector2(-0.7071, -0.7071), Vector2(0, -1),
	Vector2(0.7071, -0.7071), Vector2(1, 0)]
const PIVOT := Vector2(0, 3)

var aim := 0
var turn_delay := 0
var explosions_left := 0


func init() -> void:
	hp = 10
	score = 1500
	bullets_pass = true
	no_player_hit = true
	box = Rect2(-9, 0, 18, 15)
	snap_to_ground()
	sprite_code = 0x40
	routine = 1


func _target_aim() -> int:
	var p = closest_player()
	if p == null:
		return aim
	var d: Vector2 = (p.pos + Vector2(0, -2)) - (pos + PIVOT)
	var ang := rad_to_deg(atan2(-d.y, d.x))
	if ang < 0:
		ang = 0.0 if d.x > 0 else 180.0
	return clampi(roundi((180.0 - ang) / 45.0), 0, 4)


func routine_step() -> void:
	match routine:
		1:
			if screen().x < Level.VIEW.x - 0x20:
				delay = 16
				routine = 2
				level.sound("door")
		2:
			delay -= 1
			if delay > 0:
				return
			frame += 1
			sprite_code = 0x40 + frame
			delay = 8
			if frame >= 3:
				aim = _target_aim()
				sprite_code = 0x43 + aim
				bullets_pass = false
				delay = level.ilk_ates(0x30)
				routine = 3
		3:
			turn_delay -= 1
			var want := _target_aim()
			if want != aim and turn_delay <= 0:
				aim += signi(want - aim)
				turn_delay = 10
			sprite_code = 0x43 + aim
			delay -= 1
			if delay > 0 or attrs & 1 or screen().x < 0x20:
				return
			if want != aim:
				delay = 4
				return
			var d: Vector2 = DIRS[aim]
			var b = level.spawn_enemy_bullet(pos + PIVOT + d * 14, d * 2.0)
			if b:
				b.source = "turret"
				b.bullet_sprite = 0x32
				level.sound("turret")
			delay = level.ates_arasi(0x58)
		4:
			delay -= 1
			if delay > 0:
				return
			level.spawn_explosion(pos + Vector2(randi_range(-8, 8), randi_range(-4, 10)))
			explosions_left -= 1
			delay = 7
			if explosions_left <= 0:
				sprite_code = 0x40
				tint = Color(0.45, 0.45, 0.5)
				routine = 5


func on_destroyed() -> void:
	explosions_left = 4
	delay = 1
	routine = 4
	level.sound("explosion")
