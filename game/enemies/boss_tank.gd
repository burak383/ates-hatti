## Level 1 boss "Zehir Tankı": a poison-gas tank (art: CraftPix factory boss
## pack, assets/craftpix/tank, drawn at 2x). Place its marker where the tank
## should stop (the middle of its tracks, on the ground). When the camera gets
## close the screen locks and the tank rolls in from the right.
##
## It attacks ONE AT A TIME. Every attack is announced first - a blinking "!"
## over the tank, a charging sound and a sign of what is coming - and there is
## a pause after each one:
##   shells - the cannon rises (its angle shows how far it will shoot), the
##            muzzle glows, then 3 shells land where you stood: keep moving
##   gas    - the gas tanks glow green, then a poison cloud pours out and sinks
##            over the floor in front of the tank: lie down (hold down) under
##            it, or stay at the far left
##   ram    - the engine revs and the tank shakes, then it charges forward
##            about 100 px: get to the left third of the screen
##   pilot  - the hatch opens, the pilot climbs out and throws grenades; shots
##            that hit the pilot do triple damage
## Below half health the pauses are shorter, there is one more shot / grenade
## and the order is mixed. The whole tank can be shot. The dash (C / LB)
## passes through everything.
extends Enemy

const KAT := 2.0
const CAPA := Vector2(45, 96)           # tank centre on the floor (right-facing frame)
const CORE_HP := 110                    # times the difficulty's patron_can
const LOCK_SCREEN_X := Level.VIEW.x - 96.0
const MUZZLE := [Vector2(-88, -76), Vector2(-82, -96), Vector2(-74, -106)]
const IDLE := ["Idle", "Idle2", "Idle3"]
const PILOT_BOX := Rect2(-18, -134, 36, 36)
const RAM_DIST := 100.0
const SHELL_G := 0.14

var boss_adi := "ZEHİR TANKI"
var serit: Serit
var mask := PackedByteArray()
var max_hp := 1
var home_x := 0.0
var queue: Array = []
var act := ""
var last_act := ""
var act_no := 0
var adim := 0
var t := 0
var aim_time := 0
var elev := 0
var anim := "Drive"
var anim_i := 0
var anim_t := 0
var anim_speed := 6
var anim_loop := true
var shots_left := 0
var pilot_out := false
var gas = null
var warn: Yazi
var warn_t := 0
var flash: Sprite2D
var explosions_left := 0
var angry := false


func init() -> void:
	is_boss = true
	max_hp = maxi(12, roundi(CORE_HP * float(Ayar.d("patron_can"))))
	hp = max_hp
	score = 15000
	no_player_hit = true
	snap_to_ground(0)
	level.boss_appears(self)
	var lock: float = level.lock_arena(pos.x - LOCK_SCREEN_X)
	home_x = lock + LOCK_SCREEN_X
	pos.x = lock + Level.VIEW.x + 110
	routine = 0
	serit = Serit.new("tank", 96, KAT, CAPA)
	add_child(serit)
	mask = Serit.maske("tank", "Idle", 0)
	flash = Sprites.make_sprite()
	flash.scale = Vector2(2, 2)
	add_child(flash)
	warn = Yazi.new()
	warn.text = "!"
	warn.boyut = Yazi.BUYUK
	warn.hiza = Yazi.Hiza.ORTA
	warn.color = Color("ffe040")
	warn.position = Vector2(-8, -150)
	warn.visible = false
	add_child(warn)


func _check_offscreen() -> void:
	pass


func phase2() -> bool:
	return hp * 2 <= max_hp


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
	anim_t += 1
	if anim_t >= anim_speed:
		anim_t = 0
		anim_i += 1


func _play(name: String, speed := 6, loop := true) -> void:
	anim_speed = speed
	anim_loop = loop
	if anim != name:
		anim = name
		anim_i = 0
		anim_t = 0


## Frames the warning before an attack lasts (a bit longer on easy).
func _warn(frames: int) -> int:
	var n := roundi(frames * lerpf(1.0, float(Ayar.d("ates_arasi")), 0.5))
	warn_t = n
	level.sound("charge")
	return n


func _roll_in() -> void:
	pos.x -= 1.0
	_play("Drive", 3)
	if Engine.get_physics_frames() % 8 == 0:
		level.shake = 2
	if pos.x <= home_x:
		pos.x = home_x
		routine = 1
		no_player_hit = false
		act = "rest"
		t = 50


# ---------------------------------------------------------------- attacks --

func _fight() -> void:
	if warn_t > 0:
		warn_t -= 1
	if not angry and phase2():
		angry = true
		level.shake = 12
		level.sound("big_explosion")
		level.hud.show_note("TANK ÖFKELENDİ!")
	match act:
		"rest":
			_play(IDLE[0])
			t -= 1
			if t <= 0:
				_next_act()
		"shells": _shells()
		"gas": _gas()
		"ram": _ram()
		"pilot": _pilot()


func _next_act() -> void:
	if queue.is_empty():
		if phase2():
			queue = ["shells", "gas", "ram", "pilot"]
			queue.shuffle()
			if queue[0] == last_act:
				queue.push_back(queue.pop_front())
		else:
			queue = ["shells", "gas", "pilot", "ram"]
	act = queue.pop_front()
	last_act = act
	act_no += 1
	adim = 0
	t = 0


func _end_act() -> void:
	act = "rest"
	t = level.ates_arasi(42 if phase2() else 75)
	tint = Color.WHITE
	serit.position = Vector2.ZERO


func _shells() -> void:
	match adim:
		0:
			shots_left = (4 if phase2() else 3) - (1 if Ayar.zorluk == Ayar.KOLAY else 0)
			aim_time = 50
			adim = 1
		1:
			var p = closest_player()
			var px: float = p.pos.x if p else pos.x - 160.0
			var dx: float = pos.x + MUZZLE[0].x - px
			elev = 0 if dx < 110 else (1 if dx < 210 else 2)
			t = _warn(aim_time)
			aim_time = 28
			adim = 2
		2:
			_play(IDLE[elev])
			t -= 1
			if t <= 0:
				_fire_shell()
				shots_left -= 1
				t = 16
				adim = 3
		3:
			t -= 1
			if t <= 0:
				adim = 1 if shots_left > 0 else 4
		4:
			_end_act()


func _fire_shell() -> void:
	var from: Vector2 = pos + MUZZLE[elev]
	var p = closest_player()
	var target: Vector2 = (p.pos + Vector2(0, 0x15)) if p else from + Vector2(-160, 76)
	var tt: float = [38.0, 50.0, 62.0][elev]
	var s = level.spawn_enemy("tank_mermisi", from, 0)
	if s:
		s.vel = Vector2((target.x - from.x) / tt, (target.y - from.y) / tt - 0.5 * SHELL_G * tt)
	level.spawn_explosion(from)
	level.sound("cannon")
	level.shake = 3


func _gas() -> void:
	match adim:
		0:
			elev = 0
			t = _warn(60)
			adim = 1
		1:
			_play(IDLE[0])
			tint = Color(0.75, 1.5, 0.75) if (t >> 3) & 1 else Color.WHITE
			t -= 1
			if t <= 0:
				tint = Color.WHITE
				gas = level.spawn_enemy("zehir_gazi", pos + MUZZLE[0], int(pos.y))
				level.sound("gas")
				adim = 2
		2:
			if gas == null or not is_instance_valid(gas) or gas.removed:
				gas = null
				_end_act()


func _ram() -> void:
	match adim:
		0:
			t = _warn(62)
			adim = 1
		1:
			_play("Drive", 2)
			serit.position.x = 1.0 if (t >> 1) & 1 else -1.0
			if t % 12 == 0:
				level.shake = 2
			t -= 1
			if t <= 0:
				serit.position = Vector2.ZERO
				level.sound("cannon")
				adim = 2
		2:
			_play("Drive", 1)
			pos.x -= 3.6 if phase2() else 3.0
			if pos.x <= home_x - RAM_DIST:
				pos.x = home_x - RAM_DIST
				level.shake = 8
				level.sound("punch")
				t = 30
				adim = 3
		3:
			_play(IDLE[0])
			t -= 1
			if t <= 0:
				adim = 4
		4:
			_play("Drive", 4)
			pos.x += 1.25
			if pos.x >= home_x:
				pos.x = home_x
				_end_act()


func _pilot() -> void:
	match adim:
		0:
			t = _warn(30)
			adim = 1
		1:
			_play(IDLE[0])
			t -= 1
			if t <= 0:
				_play("MoveOut", 6, false)
				level.sound("door")
				adim = 2
		2:
			if anim_i >= 3:
				pilot_out = true
				shots_left = 3 if phase2() else 2
				t = 16
				adim = 3
		3:
			_play("Special", 5)
			t -= 1
			if t <= 0:
				_throw()
				shots_left -= 1
				t = 26 if phase2() else 34
				if shots_left <= 0:
					t = 40
					adim = 4
		4:
			_play("Special", 5)
			t -= 1
			if t <= 0:
				_play("MoveIn", 6, false)
				adim = 5
		5:
			if anim_i >= 2:
				pilot_out = false
			if anim_i >= 4:
				_end_act()


func _throw() -> void:
	var from := pos + Vector2(-8, -126)
	var p = closest_player()
	var target: Vector2 = (p.pos + Vector2(randf_range(-16, 16), 0x15)) if p else from + Vector2(-140, 120)
	var g = level.spawn_enemy("grenade", from, 0x02)
	if g:
		var gr := 0x14 / 256.0
		var tt := 56.0
		g.vel = Vector2((target.x - from.x) / tt, (target.y - from.y) / tt - 0.5 * gr * tt)
	level.sound("fire_4")


# ------------------------------------------------------------------ hits --

## Is there tank at this point (relative to pos)?
func _solid(rel: Vector2) -> bool:
	var fx := CAPA.x - rel.x / KAT
	var fy := rel.y / KAT + CAPA.y
	if fx < 0 or fy < 0 or fx >= 96 or fy >= 96 or mask.is_empty():
		return false
	return mask[int(fy) / 4 * 24 + int(fx) / 4] == 1


func hit_by_bullet(b) -> bool:
	if dying or routine >= 2:
		return false
	var rel: Vector2 = b.pos - pos
	var dmg := 0
	if routine == 1 and pilot_out and PILOT_BOX.has_point(rel):
		dmg = 3
	elif _solid(rel):
		dmg = 1 if routine == 1 else 0
	else:
		return false
	level.sound("hit")
	if dmg > 0:
		hp -= dmg
		hit_flash = 3
		if hp <= 0:
			hp = 0
			_start_death()
	return true


func touches_player(p) -> bool:
	if routine >= 2:
		return false
	var rel: Vector2 = p.pos - pos
	for off in [Vector2(0, 0x13), Vector2(0, 0), Vector2(0, -10), Vector2(-5, 8), Vector2(5, 8)]:
		if _solid(rel + off):
			return true
	return false


func cause_name() -> String:
	return "zehir_tanki"


# ----------------------------------------------------------------- death --

func _start_death() -> void:
	routine = 2
	explosions_left = 28
	delay = 1
	pilot_out = false
	warn_t = 0
	tint = Color.WHITE
	serit.position = Vector2.ZERO
	no_player_hit = true
	level.add_score(score)
	_play("Death", 12, false)
	for e in level.enemies:
		if e is EnemyBullet or e.kind() in ["zehir_gazi", "tank_mermisi", "grenade"]:
			e.remove()


func _die() -> void:
	delay -= 1
	if delay > 0:
		return
	delay = 5
	level.spawn_explosion(pos + Vector2(randi_range(-84, 84), randi_range(-120, -8)), randi() & 1 == 0)
	level.shake = 6
	if explosions_left % 4 == 0:
		level.sound("big_explosion")
	explosions_left -= 1
	if explosions_left <= 0:
		routine = 3
		delay = 90


func draw_sprite() -> void:
	sprite.visible = false
	var i := anim_i
	if not anim_loop:
		i = mini(i, serit.uzunluk(anim) - 1)
	serit.goster(anim, i)
	warn.visible = warn_t > 0 and (warn_t >> 2) & 1 == 0
	if act == "shells" and adim == 2 and routine == 1 and (t >> 1) & 1:
		Sprites.show(flash, "e_02_2")
		flash.position = MUZZLE[elev]
	else:
		flash.visible = false
