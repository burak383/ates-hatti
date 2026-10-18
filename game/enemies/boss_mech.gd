## Level 2 boss "Çelik Dev": a two-legged walker. Place its marker on the
## ground where it should land. When the camera gets close the screen locks
## and the walker drops in from above. It walks around the right part of the
## arena and attacks in turns:
##   cannon  - three aimed shots from the arm cannon
##   stomp   - raises a foot, stamps: two shockwaves run along the floor (jump!)
## below half health it also
##   leaps   - crouches and jumps to another spot, shockwaves where it lands
##   rockets - lobs two rockets from its back pod
## Only the reactor core in its chest can be hurt; touching the body kills.
extends Enemy

const LOCK_SCREEN_X := Level.VIEW.x - 72.0
const CORE_HP := 38              # times the difficulty's patron_can
const BODY_BOX := Rect2(-30, -96, 56, 96)
# around the core centre; reaches the front of the chest so shots at core
# height hitting the torso from the left count
const CORE_BOX := Rect2(-31, -11, 40, 22)
const GRAVITY := 0.2

var x_min := 0.0
var x_max := 0.0
var max_hp := 1
var pose := "yuru_0"
var step_t := 0
var target_x := 0.0
var queue: Array = []
var shots_left := 0
var air_vel := Vector2.ZERO
var explosions_left := 0
var core_sprite: Sprite2D
var wrecked := false
var land_y := 0.0
var boss_adi := "ÇELİK DEV"
var warn: Yazi
var warn_t := 0


func init() -> void:
	is_boss = true
	max_hp = maxi(10, roundi(CORE_HP * float(Ayar.d("patron_can"))))
	hp = max_hp
	score = 15000
	no_player_hit = true
	snap_to_ground(3)
	land_y = pos.y
	level.boss_appears(self)
	var lock: float = level.lock_arena(pos.x - LOCK_SCREEN_X)
	x_min = lock + Level.VIEW.x - 200
	x_max = lock + Level.VIEW.x - 34
	pos.x = clampf(pos.x, x_min, x_max)
	pos.y = level.cam.y - 40
	air_vel = Vector2.ZERO
	pose = "zipla"
	routine = 0
	core_sprite = Sprites.make_sprite()
	add_child(core_sprite)
	# v1.3: a blinking "!" announces every attack (like the other bosses)
	warn = Yazi.new()
	warn.text = "!"
	warn.boyut = Yazi.BUYUK
	warn.hiza = Yazi.Hiza.ORTA
	warn.color = Color("ffe040")
	warn.position = Vector2(-8, -128)
	warn.visible = false
	add_child(warn)


func _check_offscreen() -> void:
	pass


func phase2() -> bool:
	return hp * 2 <= max_hp


# ------------------------------------------------------------- routines --

func routine_step() -> void:
	match routine:
		0: _fall_in()
		1: _next_action()
		2: _walk()
		3: _cannon()
		4: _stomp()
		5: _crouch()
		6: _leap()
		7: _rockets()
		8: _die()
		9:
			delay -= 1
			if delay <= 0:
				level.level_clear()
				routine = 10


func _fall_in() -> void:
	air_vel.y += GRAVITY
	pos += air_vel
	pose = "zipla"
	if pos.y >= land_y:
		_land()
		no_player_hit = false
		delay = 50
		routine = 1


func _land() -> void:
	pos.y = land_y
	air_vel = Vector2.ZERO
	pose = "comel"
	level.shake = 12
	level.sound("big_explosion")
	_shockwaves()


func _shockwaves() -> void:
	for dir in [-1, 1]:
		var w = level.spawn_enemy("shockwave", Vector2(pos.x + dir * 22, land_y), 0 if dir < 0 else 1)
		if w:
			w.speed = 2.2 if not phase2() else 2.8


func _next_action() -> void:
	delay -= 1
	if delay > 20:
		pose = "comel"
		return
	pose = "yuru_0"
	if delay > 0:
		return
	if queue.is_empty():
		queue = ["walk", "cannon", "walk", "stomp"]
		if phase2():
			queue = ["walk", "cannon", "leap", "rockets", "walk", "stomp"]
	var a: String = queue.pop_front()
	match a:
		"walk":
			var p = closest_player()
			target_x = randf_range(x_min, x_max)
			if p and absf(target_x - p.pos.x) < 70:
				target_x = clampf(p.pos.x + 90, x_min, x_max)
			routine = 2
		"cannon":
			shots_left = 2 if not phase2() else 3
			delay = _uyar(30)
			routine = 3
		"stomp":
			delay = _uyar(36)
			routine = 4
		"leap":
			delay = _uyar(30)
			routine = 5
		"rockets":
			shots_left = 2
			delay = _uyar(26)
			routine = 7


func _uyar(n: int) -> int:
	warn_t = n
	level.sound("charge")
	return n


func _walk() -> void:
	var speed := 0.6 if not phase2() else 0.9
	var d := target_x - pos.x
	if absf(d) <= speed:
		pos.x = target_x
		delay = level.ates_arasi(24)
		routine = 1
		return
	pos.x += signf(d) * speed
	step_t += 1
	var f := (step_t / 10) % 4
	pose = "yuru_%d" % f
	if step_t % 20 == 0:
		level.shake = 2
		level.sound("land")


func _cannon() -> void:
	pose = "yuru_0"
	delay -= 1
	if delay > 0:
		return
	var muzzle := pos + Vector2(-64, -44 - 40 + 14)
	fire_at_player(muzzle, 2)
	level.sound("turret")
	shots_left -= 1
	delay = 22
	if shots_left <= 0:
		delay = level.ates_arasi(40)
		routine = 1


func _stomp() -> void:
	delay -= 1
	pose = "ezme"
	if delay > 0:
		return
	pose = "yuru_0"
	level.shake = 10
	level.sound("explosion")
	_shockwaves()
	delay = level.ates_arasi(44)
	routine = 1


func _crouch() -> void:
	pose = "comel"
	delay -= 1
	if delay > 0:
		return
	var p = closest_player()
	var tx := randf_range(x_min, x_max)
	if p and absf(tx - p.pos.x) < 60:
		tx = x_max if p.pos.x < (x_min + x_max) / 2 else x_min
	var flight := 2.0 * 5.0 / GRAVITY
	air_vel = Vector2((tx - pos.x) / flight, -5.0)
	level.sound("dive")
	routine = 6


func _leap() -> void:
	air_vel.y += GRAVITY
	pos += air_vel
	pose = "zipla"
	if air_vel.y > 0 and pos.y >= land_y:
		pos.x = clampf(pos.x, x_min, x_max)
		_land()
		delay = level.ates_arasi(46)
		routine = 1


func _rockets() -> void:
	pose = "yuru_0"
	delay -= 1
	if delay > 0:
		return
	var p = closest_player()
	var from := pos + Vector2(26, -96)
	var g = level.spawn_enemy("grenade", from, 0x02)
	if g:
		var dx: float = (p.pos.x if p else pos.x - 100) - from.x
		var t := 2.0 * 4.2 / (0x14 / 256.0)
		g.vel = Vector2(dx / t + (shots_left - 1.5) * 0.4, -4.2)
	level.sound("fire_4")
	shots_left -= 1
	delay = 26
	if shots_left <= 0:
		delay = level.ates_arasi(40)
		routine = 1


# ----------------------------------------------------------------- hits --

func _core_pos() -> Vector2:
	var by: float = {"yuru_1": -46, "yuru_3": -46, "ezme": -48, "comel": -34, "zipla": -52}.get(pose, -44)
	return Vector2(-1, by - 40 + 21)


func hit_by_bullet(b) -> bool:
	if dying or routine >= 8 or routine == 0:
		return false
	var rel: Vector2 = b.pos - pos
	if CORE_BOX.has_point(rel - _core_pos()):
		hp -= 1
		hit_flash = 3
		level.sound("hit")
		if hp <= 0:
			_start_death()
		return true
	if BODY_BOX.has_point(rel):
		level.sound("hit")
		return true
	return false


func touches_player(p) -> bool:
	if routine >= 8 or no_player_hit:
		return false
	return BODY_BOX.grow_individual(2, 8, 2, 14).has_point(p.pos - pos)


func _start_death() -> void:
	routine = 8
	explosions_left = 26
	delay = 1
	level.add_score(score)
	for e in level.enemies:
		if e is EnemyBullet or e.kind() == "shockwave" or e.kind() == "grenade":
			e.remove()


func _die() -> void:
	delay -= 1
	if delay > 0:
		return
	delay = 5
	level.spawn_explosion(pos + Vector2(randi_range(-34, 30), randi_range(-96, -6)), randi() & 1 == 0)
	level.shake = 6
	if explosions_left % 4 == 0:
		level.sound("big_explosion")
	explosions_left -= 1
	if explosions_left == 10:
		wrecked = true
	if explosions_left <= 0:
		routine = 9
		delay = 90


func draw_sprite() -> void:
	if warn_t > 0:
		warn_t -= 1
	warn.visible = warn_t > 0 and (warn_t >> 2) & 1 == 0 and routine < 8
	Sprites.show(sprite, "mech_x" if wrecked else "mech_" + pose)
	if wrecked:
		Sprites.show(core_sprite, "mech_core_2")
		core_sprite.position = Vector2(-1, -26 - 40 + 21)
		return
	var stage := 1 if hit_flash > 0 else 0
	Sprites.show(core_sprite, "mech_core_%d" % stage)
	core_sprite.position = _core_pos()


func step() -> void:
	super.step()
	modulate = Color.WHITE   # only the core flashes
