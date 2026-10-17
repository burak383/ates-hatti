## Level 1 boss "Demir Kale": a siege tank. Place its marker where the tank
## should stop (the middle of its tracks, on the ground). When the camera gets
## close the screen locks, the tank rolls in from the right, and fights with
## two roof guns (boss_gun), a mortar and the core on its front, which opens
## to fire a spread and is the only place it can be hurt.
extends Enemy

const CORE := Vector2(-66, -17)
const CORE_BOX := Rect2(-80, -28, 22, 24)   # the whole face of the ram
const HULL_BOX := Rect2(-62, -48, 120, 48)
const FRONT_BOX := Rect2(-76, -28, 20, 28)
const STACK := Vector2(43, -62)
const LOCK_SCREEN_X := 176.0   # where the tank stands on screen
const CORE_HP := 28              # times the difficulty's patron_can

var stop_x := 0.0
var core_state := 0
var core_timer := 0
var core_shots := 0
var spread_cd := 0
var guns: Array = []
var tread := 0
var mortar_timer := 0
var explosions_left := 0
var core_sprite: Sprite2D
var wrecked := false


func init() -> void:
	is_boss = true
	hp = maxi(8, roundi(CORE_HP * float(Ayar.d("patron_can"))))
	score = 10000
	no_player_hit = true
	bullets_pass = false
	snap_to_ground(0)
	stop_x = pos.x
	level.boss_appears(self)
	level.cam_max_x = stop_x - LOCK_SCREEN_X
	pos.x = maxf(level.cam_max_x, level.cam.x) + 256 + 72
	routine = 0
	core_sprite = Sprites.make_sprite()
	core_sprite.position = CORE
	add_child(core_sprite)


func _check_offscreen() -> void:
	pass


func routine_step() -> void:
	match routine:
		0: _roll_in()
		1: _fight()
		2: _die()
		3:
			delay -= 1
			if delay <= 0:
				level.level_clear()
				routine = 4


func _roll_in() -> void:
	pos.x -= 0.75
	tread += 1
	if Engine.get_physics_frames() % 6 == 0:
		level.shake = 2
	if pos.x <= stop_x:
		pos.x = stop_x
		routine = 1
		no_player_hit = false
		core_timer = 90
		mortar_timer = level.ilk_ates(180)
		for i in 2:
			var g = level.spawn_enemy("boss_gun", pos + [Vector2(-22, -52), Vector2(18, -52)][i], i)
			if g:
				g.boss = self
				guns.append(g)


func _guns_left() -> int:
	var n := 0
	for g in guns:
		if is_instance_valid(g) and not g.broken:
			n += 1
	return n


func _fight() -> void:
	var angry := _guns_left() == 0
	core_timer -= 1
	match core_state:
		0:
			if core_timer <= 0:
				core_state = 1
				core_timer = 8
				level.sound("door")
		1:
			if core_timer <= 0:
				core_state = 2
				core_timer = 150 if not angry else 200
				core_shots = 0
				spread_cd = 24
		2:
			spread_cd -= 1
			if spread_cd <= 0:
				_fire_spread(angry)
				spread_cd = level.ates_arasi(64 if not angry else 44)
			if core_timer <= 0:
				core_state = 3
				core_timer = 8
		3:
			if core_timer <= 0:
				core_state = 0
				core_timer = 110 if not angry else 70
	mortar_timer -= 1
	if mortar_timer <= 0:
		_mortar()
		mortar_timer = level.ates_arasi(260 if not angry else 170)


func _fire_spread(angry: bool) -> void:
	var p = closest_player()
	if p == null:
		return
	var from := pos + CORE + Vector2(-6, 0)
	var base: Vector2 = (p.pos - from).normalized()
	var spread := [-0.3, 0.0, 0.3] if not angry else [-0.45, -0.15, 0.15, 0.45]
	for a in spread:
		var b = level.spawn_enemy_bullet(from, base.rotated(a) * 1.25)
		if b:
			b.source = "boss_tank"
			b.bullet_sprite = 0x31
	level.sound("turret")


func _mortar() -> void:
	var p = closest_player()
	for i in 2:
		var g = level.spawn_enemy("grenade", pos + STACK, 0x02)
		if g == null:
			break
		var dx: float = (p.pos.x if p else pos.x - 120) - (pos.x + STACK.x)
		# flight time ~ 2 * 3.6 / gravity(0x14/256) frames
		var t := 2.0 * 3.6 / (0x14 / 256.0)
		g.vel = Vector2(dx / t + (i - 0.5) * 0.35, -3.6 - i * 0.4)
	level.sound("fire_4")


func hit_by_bullet(b) -> bool:
	if dying or routine >= 2:
		return false
	var rel: Vector2 = b.pos - pos
	if CORE_BOX.has_point(rel):
		if routine == 1 and core_state == 2:
			hp -= 1
			hit_flash = 3
			level.sound("hit")
			if hp <= 0:
				_start_death()
		else:
			level.sound("hit")
		return true
	if HULL_BOX.has_point(rel) or FRONT_BOX.has_point(rel):
		level.sound("hit")
		return true
	return false


func touches_player(p) -> bool:
	if routine >= 2 or no_player_hit:
		return false
	var rel: Vector2 = p.pos - pos
	return HULL_BOX.grow_individual(4, 14, 4, 16).has_point(rel) or \
		FRONT_BOX.grow_individual(4, 14, 4, 16).has_point(rel)


func _start_death() -> void:
	routine = 2
	explosions_left = 24
	delay = 1
	core_state = 0
	level.add_score(score)
	for g in guns:
		if is_instance_valid(g) and not g.broken:
			g.on_destroyed()
	for e in level.enemies:
		if e is EnemyBullet:
			e.remove()


func _die() -> void:
	delay -= 1
	if delay > 0:
		return
	delay = 5
	level.spawn_explosion(pos + Vector2(randi_range(-60, 56), randi_range(-56, -6)), randi() & 1 == 0)
	level.shake = 6
	if explosions_left % 4 == 0:
		level.sound("big_explosion")
	explosions_left -= 1
	if explosions_left == 8:
		wrecked = true
	if explosions_left <= 0:
		routine = 3
		delay = 90


func draw_sprite() -> void:
	var key := "boss_hull_x" if wrecked else "boss_hull_%d" % ((tread >> 2) % 3)
	Sprites.show(sprite, key)
	if wrecked:
		core_sprite.visible = false
		return
	var stage: int = [0, 1, 2, 1][core_state]
	if hit_flash > 0 and core_state == 2:
		stage = 3
	Sprites.show(core_sprite, "boss_core_%d" % stage)


func step() -> void:
	super.step()
	modulate = Color.WHITE   # only the core flashes
