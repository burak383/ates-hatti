## Level 2 boss "Çelik Dev": a two-legged walker. Place its marker on the
## ground where it should land. When the camera gets close the screen locks
## and the walker drops in from above. It walks around the right part of the
## arena and attacks in turns:
##   cannon  - two (later three) aimed shots from the arm cannon
##   rockets - lobs two rockets from the pod on its shoulder
##   plasma  - the reactor core glows white, then sprays a fan of fire balls
##   stomp   - raises a foot, stamps: two shockwaves run along the floor (jump!)
## below half health it also
##   leaps   - crouches and jumps to another spot, shockwaves where it lands
##
## v1.6: its three WEAPONS are what you destroy - the arm cannon (TOP), the
## rocket pod (ROKET) and the reactor core (REAKTÖR). Each has its own bar
## in the HUD; shots on the rest of the body bounce off. A destroyed weapon
## blows up, keeps smoking and its attack is gone. When all three are
## destroyed the walker dies. Touching the body kills.
extends Enemy

const LOCK_SCREEN_X := Level.VIEW.x - 72.0
## weapon hit points (times the difficulty's patron_can)
const TOP_HP := 14
const ROKET_HP := 9
const REAKTOR_HP := 15
## torso bottom y and arm cannon offset of each pose (araclar/grafik/boss2.py)
const POZ := {"yuru_0": [-44, 0], "yuru_1": [-46, -1], "yuru_2": [-44, 0], "yuru_3": [-46, -1],
	"ezme": [-48, -3], "comel": [-34, 2], "zipla": [-52, -2], "x": [-26, 6]}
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
var parcalar: Array = []
var p_top: PatronParca
var p_roket: PatronParca
var p_reaktor: PatronParca
var key := "mech_yuru_0"


func init() -> void:
	is_boss = true
	var k := float(Ayar.d("patron_can"))
	p_top = PatronParca.new("TOP", maxi(4, roundi(TOP_HP * k)))
	p_roket = PatronParca.new("ROKET", maxi(4, roundi(ROKET_HP * k)))
	p_reaktor = PatronParca.new("REAKTÖR", maxi(4, roundi(REAKTOR_HP * k)))
	parcalar = [p_top, p_roket, p_reaktor]
	max_hp = 0
	for pp in parcalar:
		max_hp += pp.max_hp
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
	for pp in parcalar:
		pp.kur(self)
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
		11: _plasma()
	_parcalari_isle()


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
	while not queue.is_empty() and not _var_mi(queue[0]):
		queue.pop_front()
	if queue.is_empty():
		queue = ["walk", "cannon", "stomp", "walk", "rockets", "plasma"]
		if phase2():
			queue = ["walk", "cannon", "leap", "rockets", "walk", "stomp", "plasma"]
		queue = queue.filter(_var_mi)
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
			shots_left = 2 if not phase2() else 3
			delay = _uyar(26)
			routine = 7
		"plasma":
			shots_left = 1
			delay = _uyar(40)
			routine = 11


## Is the weapon this attack needs still there?
func _var_mi(a: String) -> bool:
	match a:
		"cannon": return p_top.canli()
		"rockets": return p_roket.canli()
		"plasma": return p_reaktor.canli()
	return true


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
	var from := pos + Vector2(-24, _top() - 18)
	var g = level.spawn_enemy("grenade", from, 0x02)
	if g:
		var dx: float = (p.pos.x if p else pos.x - 100) - from.x
		var t := 2.0 * 4.2 / (0x14 / 256.0)
		g.vel = Vector2(dx / t + (shots_left - 2.0) * 0.4, -4.2)
	level.sound("fire_4")
	shots_left -= 1
	delay = 26
	if shots_left <= 0:
		delay = level.ates_arasi(40)
		routine = 1


func _plasma() -> void:
	pose = "yuru_0"
	delay -= 1
	if delay > 0:
		return
	var from := pos + _core_pos()
	var p = closest_player()
	var target: Vector2 = p.pos if p else from + Vector2(-100, 30)
	var base := EnemyBullet.aimed_velocity(from, target, 1)
	var n := 5 if phase2() else 3
	for i in n:
		var v := base.rotated(deg_to_rad((i - (n - 1) / 2.0) * 16.0))
		var b = level.spawn_enemy_bullet(from, v)
		if b:
			b.source = "reaktor"
	level.sound("enemy_fire")
	level.shake = 3
	delay = level.ates_arasi(46)
	routine = 1


# ----------------------------------------------------------------- hits --

## Fighting (not falling in, not dying).
func _savasta() -> bool:
	return routine >= 1 and (routine < 8 or routine == 11)


func _top() -> float:
	return float(POZ.get(pose, POZ.yuru_0)[0]) - 40.0


func _top_kutu() -> Rect2:
	var gy: float = _top() + 14 + float(POZ.get(pose, POZ.yuru_0)[1])
	return Rect2(-67, gy - 6, 39, 13)


func _roket_kutu() -> Rect2:
	return Rect2(-37, _top() - 19, 25, 20)


func _core_pos() -> Vector2:
	var by: float = {"yuru_1": -46, "yuru_3": -46, "ezme": -48, "comel": -34, "zipla": -52}.get(pose, -44)
	return Vector2(-1, by - 40 + 21)


func hit_by_bullet(b) -> bool:
	if dying or not _savasta():
		return false
	var rel: Vector2 = b.pos - pos
	var h: PatronParca = null
	if p_top.canli() and _top_kutu().has_point(rel):
		h = p_top
	elif p_roket.canli() and _roket_kutu().has_point(rel):
		h = p_roket
	elif p_reaktor.canli() and CORE_BOX.has_point(rel - _core_pos()):
		h = p_reaktor
	elif not BODY_BOX.has_point(rel) and not _roket_kutu().has_point(rel) and not _top_kutu().has_point(rel):
		return false
	if h == null:
		level.sound("hit")       # bounces off the armour
		return true
	level.sound("part_hit")
	if h.vur(1):
		_parca_patladi(h)
	hp = 0
	for pp in parcalar:
		hp += pp.hp
	return true


## A weapon was shot to pieces.
func _parca_patladi(pp: PatronParca) -> void:
	level.add_score(2500)
	level.shake = 10
	level.sound("big_explosion")
	var left := 0
	for q in parcalar:
		left += q.hp
	if left <= 0:
		hp = 0
		_start_death()
		return
	level.hud.show_note("%s PATLADI!" % pp.ad)
	# the attack that used it stops
	if (pp == p_top and routine == 3) or (pp == p_roket and routine == 7) or (pp == p_reaktor and routine == 11):
		warn_t = 0
		delay = 40
		routine = 1


## Test pilot: jump and shoot level (cannon, reactor); the pod needs
## diagonal shots from close by.
func hedef_zipla() -> bool:
	return p_top.canli() or p_reaktor.canli()


## Test pilot: the weapon worth shooting at now (world position).
func hedef_nokta() -> Vector2:
	if p_top.canli():
		var k := _top_kutu()
		return pos + Vector2(-56, k.position.y + 6)
	if p_reaktor.canli():
		return pos + _core_pos() + Vector2(-8, 0)
	return pos + Vector2(-24, _top() - 12)


## Smoke points follow the pose; the parts tick every frame.
func _parcalari_isle() -> void:
	var tk := _top_kutu()
	p_top.position = Vector2(-42, tk.position.y + 6)
	var rk := _roket_kutu()
	p_roket.position = Vector2(-24, rk.position.y + 8)
	p_reaktor.position = _core_pos()
	for pp in parcalar:
		pp.tick(level, pos)


func touches_player(p) -> bool:
	if not _savasta() or no_player_hit:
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
	warn.visible = warn_t > 0 and (warn_t >> 2) & 1 == 0 and _savasta()
	var suf := ""
	if not p_top.canli():
		suf += "t"
	if not p_roket.canli():
		suf += "r"
	key = "mech_x" if wrecked else "mech_" + pose + ("_" + suf if suf != "" else "")
	Sprites.show(sprite, key)
	if wrecked:
		Sprites.show(core_sprite, "mech_core_2")
		core_sprite.position = Vector2(-1, -26 - 40 + 21)
		for pp in parcalar:
			pp.gizle_parlama()
		return
	var stage := 0
	if not p_reaktor.canli():
		stage = 2
	elif p_reaktor.flash > 0 or (routine == 11 and (delay >> 1) & 1 == 1):
		stage = 1
	Sprites.show(core_sprite, "mech_core_%d" % stage)
	core_sprite.position = _core_pos()
	p_top.parlat_atlas(key, _top_kutu())
	p_roket.parlat_atlas(key, _roket_kutu())


func step() -> void:
	super.step()
	modulate = Color.WHITE   # only the core flashes
