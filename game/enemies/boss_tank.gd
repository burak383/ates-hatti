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
##   pilot  - the hatch opens, the pilot climbs out and throws grenades
## Below half health the pauses are shorter, there is one more shot / grenade
## and the order is mixed. The dash (C / LB) passes through everything.
##
## v1.6: its three WEAPONS are what you destroy - the cannon (TOP), the two
## gas tanks on its back (GAZ) and the pilot (PİLOT, only while he is out).
## Each has its own bar in the HUD; shots on the hull just bounce off. A
## destroyed weapon blows up, keeps smoking and its attack is gone (pictures:
## araclar/grafik/tank_hasar.py). When all three are destroyed the tank dies;
## until then it still rams.
extends Enemy

const KAT := 2.0
const CAPA := Vector2(45, 96)           # tank centre on the floor (right-facing frame)
const LOCK_SCREEN_X := Level.VIEW.x - 96.0
const MUZZLE := [Vector2(-88, -76), Vector2(-82, -96), Vector2(-74, -106)]
const IDLE := ["Idle", "Idle2", "Idle3"]
const PILOT_BOX := Rect2(-18, -134, 36, 36)
const RAM_DIST := 100.0
const SHELL_G := 0.14
## weapon hit points (times the difficulty's patron_can)
const TOP_HP := 12
const GAZ_HP := 12
const PILOT_HP := 4
## weapon boxes in the frame (original right-facing picture, 96x96)
const TOP_KUTU := [Rect2(57, 52, 36, 16), Rect2(57, 44, 32, 24), Rect2(57, 39, 28, 29)]
const GAZ_KUTU := Rect2(4, 28, 46, 25)
const PILOT_KUTU := Rect2(34, 24, 26, 28)    # the pilot and the open hatch
## where a wrecked weapon smokes (relative to the tank)
const TOP_DUMAN := Vector2(-56, -72)
const GAZ_DUMAN := Vector2(40, -112)
const PILOT_DUMAN := Vector2(-8, -96)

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
var parcalar: Array = []
var p_top: PatronParca
var p_gaz: PatronParca
var p_pilot: PatronParca
var kirik := ""          # broken weapons: letters of t, g, p


func init() -> void:
	is_boss = true
	var k := float(Ayar.d("patron_can"))
	p_top = PatronParca.new("TOP", maxi(4, roundi(TOP_HP * k)))
	p_gaz = PatronParca.new("GAZ", maxi(4, roundi(GAZ_HP * k)))
	p_pilot = PatronParca.new("PİLOT", maxi(3, roundi(PILOT_HP * k)))
	parcalar = [p_top, p_gaz, p_pilot]
	max_hp = 0
	for pp in parcalar:
		max_hp += pp.max_hp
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
	for pp in parcalar:
		pp.kur(self)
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
	p_top.position = TOP_DUMAN
	p_gaz.position = GAZ_DUMAN
	p_pilot.position = PILOT_DUMAN
	for pp in parcalar:
		pp.tick(level, pos)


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


## Is the weapon this attack needs still there?
func _var_mi(a: String) -> bool:
	match a:
		"shells": return p_top.canli()
		"gas": return p_gaz.canli()
		"pilot": return p_pilot.canli()
	return true


func _next_act() -> void:
	while not queue.is_empty() and not _var_mi(queue[0]):
		queue.pop_front()
	if queue.is_empty():
		if phase2():
			queue = ["shells", "gas", "ram", "pilot"]
			queue.shuffle()
			if queue[0] == last_act:
				queue.push_back(queue.pop_front())
		else:
			queue = ["shells", "pilot", "gas", "ram"]
		queue = queue.filter(_var_mi)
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
				var from: Vector2 = pos + (MUZZLE[0] if p_top.canli() else TOP_DUMAN)
				gas = level.spawn_enemy("zehir_gazi", from, int(pos.y))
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
				# the pilot is the last weapon left: he stays out longer
				if not p_top.canli() and not p_gaz.canli():
					shots_left += 2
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


## Point relative to the tank -> pixel of the (right-facing) frame.
func _kare(rel: Vector2) -> Vector2:
	return Vector2(CAPA.x - rel.x / KAT, rel.y / KAT + CAPA.y)


## Which weapon a shot at `rel` hits: a PatronParca, true for the armoured
## hull (deck and tracks), or null when it flies on. Shots pass through the
## turret and the frame between the weapons, so the gas tanks on its back
## can be reached with level shots from a jump.
func _hedef(rel: Vector2):
	var f := _kare(rel)
	if p_pilot.canli() and pilot_out and PILOT_KUTU.has_point(f):
		return p_pilot
	if p_top.canli() and TOP_KUTU[elev if act == "shells" else 0].has_point(f) and (elev > 0 or _solid(rel)):
		return p_top
	if not _solid(rel):
		return null
	if p_gaz.canli() and (f.y < 53 or (f.x < 27 and f.y < 62)) and not (f.x >= 38 and f.x <= 60 and f.y >= 43):
		return p_gaz
	return true if f.y >= 66 else null


func hit_by_bullet(b) -> bool:
	if dying or routine >= 2:
		return false
	var h = _hedef(b.pos - pos)
	if h == null:
		return false
	if not (h is PatronParca) or routine != 1:
		level.sound("hit")          # bounces off the hull
		return true
	level.sound("part_hit")
	if h.vur(1):
		_parca_patladi(h)
	_hp_guncelle()
	return true


func _hp_guncelle() -> void:
	hp = 0
	for pp in parcalar:
		hp += pp.hp


## A weapon was shot to pieces.
func _parca_patladi(pp: PatronParca) -> void:
	level.add_score(2500)
	level.shake = 10
	level.sound("big_explosion")
	_hp_guncelle()
	kirik = ("t" if not p_top.canli() else "") + ("g" if not p_gaz.canli() else "") \
		+ ("p" if not p_pilot.canli() else "")
	serit.klasor = "tank/hasar_" + kirik
	serit.anim = ""
	mask = Serit.maske(serit.klasor, "Idle", 0)
	if hp <= 0:
		_start_death()
		return
	level.hud.show_note("%s PATLADI!" % pp.ad)
	# the attack that used it stops
	var stop: bool = (pp == p_top and act == "shells") or (pp == p_gaz and act == "gas" and adim < 2) \
		or (pp == p_pilot and act == "pilot")
	if pp == p_pilot:
		pilot_out = false
		level.spawn_explosion(pos + Vector2(0, -116), true)
	if stop:
		warn_t = 0
		elev = 0
		_play(IDLE[0])
		_end_act()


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


## Test pilot: jump and shoot level (cannon, gas tanks), not diagonally.
func hedef_zipla() -> bool:
	return not (p_pilot.canli() and pilot_out)


## Test pilot: the weapon worth shooting at now (world position).
func hedef_nokta() -> Vector2:
	if p_pilot.canli() and pilot_out:
		return pos + Vector2(-10, -112)
	if p_top.canli():
		return pos + Vector2(-66, -74)
	if p_gaz.canli():
		return pos + Vector2(30, -108)
	return pos + Vector2(0, -60)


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
	elev = 0
	_play(IDLE[0], 12)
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
	var k := 1.0 - 0.6 * (1.0 - explosions_left / 28.0)
	serit.modulate = Color(k, k * 0.9, k * 0.85)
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
	p_top.parlat_serit(serit, TOP_KUTU[elev])
	p_gaz.parlat_serit(serit, GAZ_KUTU)
	if pilot_out:
		p_pilot.parlat_serit(serit, PILOT_KUTU)
	else:
		p_pilot.gizle_parlama()
