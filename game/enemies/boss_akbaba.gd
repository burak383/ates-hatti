## Level 4 boss "Kara Akbaba" ("A" in level files, v1.9): a black attack
## helicopter over the helipad at the top of the tower (art:
## araclar/grafik/akbaba.py). Place its marker on the pad, near the right
## end of the level. It flies in and hovers over the pad, moving from place
## to place, and attacks ONE AT A TIME, each announced by a "!":
##   makineli - the chin gun fires a long burst at you
##   fuze     - red marks on the floor, then rockets dive at them: move away
##              or shoot the rockets down
##   isik     - the searchlight sweeps the pad; if it holds you long enough it
##              turns red and bombs fall where you stand: keep running
##   dalis    - it climbs out of sight and sweeps low across the pad (a red
##              line shows how low): lie down (hold down) under it or dash
## Its three weapons are destroyed one by one (v1.6 rules): the chin gun
## (TOP), the rocket pod under the stub wing (FÜZE) and the searchlight
## under the belly (PROJEKTÖR) - shoot up at them. Shots on the black hull
## bounce off. All three destroyed: it spins down and crashes.
extends Enemy

const LOCK_SCREEN_X := Level.VIEW.x - 90.0
const HOVER := -100.0           # hover height of the cabin above the pad
const SWOOP := -44.0            # cabin height while sweeping low
## weapon hit points (times the difficulty's patron_can)
const TOP_HP := 16
const FUZE_HP := 16
const ISIK_HP := 14
## boxes relative to the cabin (facing left)
const TOP_KUTU := Rect2(-56, 10, 30, 20)
const FUZE_KUTU := Rect2(-6, 7, 32, 13)
const ISIK_KUTU := Rect2(-19, 14, 16, 13)
const GOVDE := Rect2(-48, -28, 152, 46)
const NAMLU := Vector2(-53, 27)
const POD := Vector2(-5, 13)
const LAMBA := Vector2(-11, 23)

var boss_adi := "KARA AKBABA"
var max_hp := 1
var parcalar: Array = []
var p_top: PatronParca
var p_fuze: PatronParca
var p_isik: PatronParca
var govde_s: Sprite2D
var pervane: Sprite2D
var kuyruk: Sprite2D
var s_top: Sprite2D
var s_fuze: Sprite2D
var s_isik: Sprite2D
var isik: Isik
var warn: Yazi
var warn_t := 0
var cizgi: ColorRect
var floor_y := 0.0
var x_min := 0.0
var x_max := 0.0
var home_x := 0.0
var hedef_x := 0.0
var yon := -1.0                 # -1 facing left
var donus := 0
var queue: Array = []
var act := ""
var last_act := ""
var act_no := 0
var adim := 0
var t := 0
var tt := 0                     # frames since it appeared
var shots := 0
var targets: Array = []
var sweep := 0.0
var kilit := 0
var lock_x := 0.0
var swoop_dir := -1.0
var explosions_left := 0
var spin := 0.0


class Isik:
	extends Node2D
	var on := false
	var kirmizi := false
	var tepe := Vector2.ZERO
	var zemin := Vector2.ZERO    # middle of the lit spot (relative)
	var gen := 18.0

	func _draw() -> void:
		if not on:
			return
		var c := Color(1, 0.3, 0.3, 0.26) if kirmizi else Color(1, 1, 0.75, 0.18)
		draw_colored_polygon(PackedVector2Array([tepe + Vector2(-3, 0), tepe + Vector2(3, 0),
			zemin + Vector2(gen, 0), zemin + Vector2(-gen, 0)]), c)
		var spot := Color(1, 0.35, 0.35, 0.45) if kirmizi else Color(1, 1, 0.8, 0.35)
		for k in 3:
			var w := gen + 4 - k * 6
			draw_rect(Rect2(zemin + Vector2(-w, -2 + k), Vector2(w * 2, 4 - k * 2)), spot)


func init() -> void:
	is_boss = true
	var k := float(Ayar.d("patron_can"))
	p_top = PatronParca.new("TOP", maxi(4, roundi(TOP_HP * k)))
	p_fuze = PatronParca.new("FÜZE", maxi(4, roundi(FUZE_HP * k)))
	p_isik = PatronParca.new("PROJEKTÖR", maxi(4, roundi(ISIK_HP * k)))
	parcalar = [p_top, p_fuze, p_isik]
	max_hp = 0
	for pp in parcalar:
		max_hp += pp.max_hp
	hp = max_hp
	score = 15000
	no_player_hit = true
	snap_to_ground(0)
	floor_y = pos.y
	level.boss_appears(self)
	var lock: float = level.lock_arena(pos.x - LOCK_SCREEN_X)
	x_min = lock + 70
	x_max = lock + Level.VIEW.x - 70
	home_x = lock + Level.VIEW.x * 0.66
	pos = Vector2(lock + Level.VIEW.x + 150, floor_y + HOVER - 30)
	hedef_x = home_x
	routine = 0
	sprite.visible = false
	isik = Isik.new()
	add_child(isik)
	pervane = Sprites.make_sprite()
	kuyruk = Sprites.make_sprite()
	govde_s = Sprites.make_sprite()
	s_fuze = Sprites.make_sprite()
	s_isik = Sprites.make_sprite()
	s_top = Sprites.make_sprite()
	for s in [kuyruk, govde_s, s_fuze, s_isik, s_top, pervane]:
		add_child(s)
	for pp in parcalar:
		pp.kur(self)
	warn = Yazi.new()
	warn.text = "!"
	warn.boyut = Yazi.BUYUK
	warn.hiza = Yazi.Hiza.ORTA
	warn.color = Color("ffe040")
	warn.position = Vector2(-8, -64)
	warn.visible = false
	add_child(warn)
	cizgi = ColorRect.new()
	cizgi.top_level = true
	cizgi.color = Color(1, 0.25, 0.3, 0.8)
	cizgi.size = Vector2(Level.VIEW.x, 2)
	cizgi.visible = false
	add_child(cizgi)


func _check_offscreen() -> void:
	pass


func phase2() -> bool:
	return hp * 2 <= max_hp


func _warn(frames: int) -> int:
	var n := roundi(frames * lerpf(1.0, float(Ayar.d("ates_arasi")), 0.5))
	warn_t = n
	level.sound("charge")
	return n


## A box given for facing left, for the current facing, in the world.
func _dunya(r: Rect2) -> Rect2:
	if yon > 0:
		r = Rect2(-r.position.x - r.size.x, r.position.y, r.size.x, r.size.y)
	r.position += pos
	return r


func _nokta(v: Vector2) -> Vector2:
	return pos + Vector2(v.x * -yon, v.y)


# -------------------------------------------------------------- routines --

func routine_step() -> void:
	tt += 1
	match routine:
		0: _gelis()
		1: _savas()
		2: _dusus()
		3:
			delay -= 1
			if delay <= 0:
				level.level_clear()
				routine = 4
	for pp in parcalar:
		pp.tick(level, pos)


## Flies in from the right and slows down over the pad.
func _gelis() -> void:
	var d := home_x - pos.x
	pos.x += clampf(d * 0.035, -3.0, -0.6)
	pos.y = lerpf(pos.y, floor_y + HOVER, 0.03)
	if absf(d) < 2:
		pos.x = home_x
		routine = 1
		act = "rest"
		t = 50


func _savas() -> void:
	if warn_t > 0:
		warn_t -= 1
	if act == "rest":
		_dolas(1.4)
		_yuz()
		t -= 1
		if t <= 0:
			_next_act()
		return
	call("_" + act)


## Hover toward hedef_x at the hover height, with a gentle bob.
func _dolas(speed: float) -> void:
	var d := hedef_x - pos.x
	if absf(d) < 3 and t % 40 == 0:
		hedef_x = randf_range(x_min, x_max)
	pos.x += clampf(d * 0.04, -speed, speed)
	var want := floor_y + HOVER + sin(tt * 0.05) * 5.0
	pos.y = lerpf(pos.y, want, 0.06)


## Turns to face the player when they stay on the other side.
func _yuz() -> void:
	var p = closest_player()
	if p == null:
		return
	var want := -1.0 if p.pos.x < pos.x else 1.0
	if want != yon and absf(p.pos.x - pos.x) > 30:
		donus += 1
		if donus > 26:
			yon = want
			donus = 0
	else:
		donus = 0


func _var_mi(a: String) -> bool:
	match a:
		"makineli": return p_top.canli()
		"fuze": return p_fuze.canli()
		"isik": return p_isik.canli()
	return true


func _next_act() -> void:
	while not queue.is_empty() and not _var_mi(queue[0]):
		queue.pop_front()
	if queue.is_empty():
		queue = ["makineli", "fuze", "isik", "dalis"]
		if phase2():
			queue = ["makineli", "dalis", "fuze", "isik", "makineli", "dalis"]
			queue.shuffle()
			if queue[0] == last_act:
				queue.push_back(queue.pop_front())
		queue = queue.filter(_var_mi)
	# v3.0 (retro review O1): never two dives in a row - while it is off
	# screen the player can only wait
	if queue[0] == "dalis" and last_act == "dalis":
		var baska := queue.filter(func(a): return a != "dalis")
		if baska.is_empty():
			act = "rest"
			last_act = "rest"
			t = 70
			return
		queue.erase(baska[0])
		queue.push_front(baska[0])
	act = queue.pop_front()
	last_act = act
	act_no += 1
	adim = 0
	t = 0


func _end_act() -> void:
	act = "rest"
	t = level.ates_arasi(40 if phase2() else 64)
	isik.on = false
	cizgi.visible = false
	hedef_x = randf_range(x_min, x_max)


# ---------------------------------------------------------------- attacks --

func _makineli() -> void:
	match adim:
		0:
			_yuz()
			t = _warn(30)
			shots = 9 if phase2() else 6
			adim = 1
		1:
			_dolas(0.6)
			t -= 1
			if t <= 0:
				adim = 2
		2:
			_dolas(0.5)
			t -= 1
			if t <= 0:
				if shots <= 0 or not p_top.canli():
					_end_act()
					return
				fire_at_player(_nokta(NAMLU), 2)
				level.sound("turret")
				shots -= 1
				t = 7


func _fuze() -> void:
	match adim:
		0:
			_yuz()
			t = _warn(34)
			targets.clear()
			var p = closest_player()
			var px: float = p.pos.x if p else (x_min + x_max) / 2.0
			var n := 3 if phase2() else 2
			for i in n:
				var off: float = [0.0, -48.0, 48.0][i]
				targets.append(Vector2(clampf(px + off, x_min - 40, x_max + 40), floor_y + 4))
			shots = 0
			adim = 1
		1:
			_dolas(0.6)
			t -= 1
			if t <= 0:
				adim = 2
				t = 0
		2:
			_dolas(0.6)
			t -= 1
			if t <= 0:
				if shots >= targets.size() or not p_fuze.canli():
					t = 30
					adim = 3
					return
				var r = level.spawn_enemy("akbaba_fuze", _nokta(POD), 0)
				if r:
					r.vel = Vector2(1.8 * yon, 0.6)
					r.hedef = targets[shots]
					r.hiz = (3.3 if phase2() else 2.8) * Ayar.mermi_ayari()
				level.sound("fire_4")
				shots += 1
				t = 12
		3:
			_dolas(1.0)
			t -= 1
			if t <= 0:
				_end_act()


func _isik() -> void:
	var p = closest_player()
	match adim:
		0:
			t = _warn(20)
			sweep = -150.0
			kilit = 0
			adim = 1
		1:
			# the beam sweeps from behind it to well in front
			_dolas(0.4)
			t -= 1
			isik.on = t <= 0
			if t > 0:
				return
			sweep += 2.0 if not phase2() else 2.6
			lock_x = pos.x + sweep * yon
			if p and absf(p.pos.x - lock_x) < 20 and p.pos.y + 0x15 > floor_y - 24:
				kilit += 1
			else:
				kilit = maxi(0, kilit - 1)
			if kilit >= 18:
				level.sound("warning")
				t = 30
				adim = 2
			elif sweep > 170:
				_end_act()
		2:
			# locked on: the beam follows for a moment, then bombs
			if p:
				lock_x = move_toward(lock_x, p.pos.x, 1.6)
			t -= 1
			if t <= 0:
				for k in 3:
					var from := _nokta(Vector2(0, 18))
					var to := Vector2(lock_x + (k - 1) * 26, floor_y)
					var b = level.spawn_enemy("tank_mermisi", from, 0)
					if b:
						var fl := 34.0 + k * 6
						b.vel = Vector2((to.x - from.x) / fl, (to.y - from.y) / fl - 0.5 * 0.14 * fl)
				level.sound("cannon")
				t = 40
				adim = 3
		3:
			t -= 1
			if t <= 0:
				_end_act()
	isik.kirmizi = adim >= 2


func _dalis() -> void:
	match adim:
		0:
			t = _warn(28)
			var p = closest_player()
			var px: float = p.pos.x if p else pos.x
			# it leaves on its side of the player and sweeps back over them
			swoop_dir = -1.0 if pos.x > px else 1.0
			adim = 1
		1:
			t -= 1
			if t > 0:
				_dolas(0.4)
				return
			# climb out of sight beyond the edge it will come back from
			var ex: float = (x_max + 130) if swoop_dir < 0 else (x_min - 130)
			pos.x = move_toward(pos.x, ex, 4.8)
			pos.y = move_toward(pos.y, level.cam.y - 70, 3.8)
			yon = -swoop_dir
			if absf(pos.x - ex) < 1 and pos.y <= level.cam.y - 69:
				pos.y = floor_y + SWOOP
				yon = swoop_dir
				t = 36
				adim = 2
		2:
			# the red line shows how low it will sweep: lie down under it
			cizgi.global_position = Vector2(level.cam.x, floor_y + SWOOP + 18)
			cizgi.visible = (t >> 2) & 1 == 0
			t -= 1
			if t <= 0:
				cizgi.visible = false
				no_player_hit = false
				level.sound("dash")
				adim = 3
		3:
			pos.x += swoop_dir * (4.4 if phase2() else 3.8)
			if tt % 6 == 0:
				level.shake = 2
			var gone: bool = (pos.x < x_min - 120) if swoop_dir < 0 else (pos.x > x_max + 120)
			if gone:
				no_player_hit = true
				pos.y = floor_y + HOVER - 40
				yon = -swoop_dir
				hedef_x = (x_min + 40) if swoop_dir < 0 else (x_max - 40)
				adim = 4
				t = 0
		4:
			# flies back in over the pad
			_dolas(3.6)
			t += 1
			if absf(pos.x - hedef_x) < 6 or t > 110:
				_end_act()


# ------------------------------------------------------------------ hits --

func _savasta() -> bool:
	return routine == 1


func hit_by_bullet(b) -> bool:
	if dying or routine >= 2:
		return false
	var h: PatronParca = null
	if p_top.canli() and _dunya(TOP_KUTU).has_point(b.pos):
		h = p_top
	elif p_isik.canli() and _dunya(ISIK_KUTU).has_point(b.pos):
		h = p_isik
	elif p_fuze.canli() and _dunya(FUZE_KUTU).has_point(b.pos):
		h = p_fuze
	elif not _dunya(GOVDE).has_point(b.pos):
		return false
	if h == null or not _savasta():
		level.sound("hit")        # the armoured hull
		return true
	level.sound("part_hit")
	if h.vur(1):
		_parca_patladi(h)
	hp = 0
	for pp in parcalar:
		hp += pp.hp
	return true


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
	if (pp == p_top and act == "makineli") or (pp == p_fuze and act == "fuze" and adim < 3) \
			or (pp == p_isik and act == "isik"):
		warn_t = 0
		_end_act()


func touches_player(p) -> bool:
	if no_player_hit or routine != 1:
		return false
	return _dunya(GOVDE.grow_individual(0, -6, -10, 0)).intersects(AraPatron.oyuncu_kutusu(p))


func cause_name() -> String:
	return "kara_akbaba:" + act


## Test pilot: the weapon worth shooting at now (world position).
func hedef_nokta() -> Vector2:
	for pair in [[p_isik, ISIK_KUTU], [p_top, TOP_KUTU], [p_fuze, FUZE_KUTU]]:
		if pair[0].canli():
			return _dunya(pair[1]).get_center()
	return pos


# ----------------------------------------------------------------- death --

func _start_death() -> void:
	routine = 2
	explosions_left = 30
	delay = 1
	warn_t = 0
	isik.on = false
	cizgi.visible = false
	no_player_hit = true
	level.add_score(score)
	vel = Vector2(0.7 * -yon, -0.6)
	for e in level.enemies:
		if e is EnemyBullet or e.kind() in ["akbaba_fuze", "tank_mermisi"]:
			e.remove()


## Spins down onto the pad, bursting into flames, and blows up.
func _dusus() -> void:
	spin += 0.05
	vel.y += 0.03
	pos += vel
	delay -= 1
	if delay <= 0:
		delay = 5
		var r := _dunya(GOVDE)
		level.spawn_explosion(Vector2(randf_range(r.position.x, r.end.x), randf_range(r.position.y, r.end.y)),
			randi() & 1 == 0)
		if explosions_left % 4 == 0:
			level.sound("big_explosion")
		explosions_left -= 1
	if pos.y >= floor_y - 18:
		pos.y = floor_y - 18
		for k in 8:
			level.spawn_explosion(pos + Vector2(randf_range(-70, 90), randf_range(-40, 10)), true)
		level.shake = 16
		level.sound("big_explosion")
		visible = false
		routine = 3
		delay = 100


# ------------------------------------------------------------------ draw --

func draw_sprite() -> void:
	sprite.visible = false
	var fl := yon > 0
	warn.visible = warn_t > 0 and (warn_t >> 2) & 1 == 0
	Sprites.show(govde_s, "akbaba_govde_%d" % ((tt >> 4) & 1), fl)
	Sprites.show(pervane, "akbaba_pervane_%d" % (tt % 4), fl)
	Sprites.show(kuyruk, "akbaba_kuyruk_%d" % (tt % 3), fl)
	Sprites.show(s_top, "akbaba_top" + ("" if p_top.canli() else "_x"), fl)
	Sprites.show(s_fuze, "akbaba_fuze" + ("" if p_fuze.canli() else "_x"), fl)
	Sprites.show(s_isik, "akbaba_isik" + ("" if p_isik.canli() else "_x"), fl)
	for pair in [[p_top, s_top], [p_fuze, s_fuze], [p_isik, s_isik]]:
		pair[1].modulate = Color(2.6, 2.6, 2.6) if pair[0].flash > 2 else (
			Color(1.8, 1.8, 1.8) if pair[0].flash > 0 else Color.WHITE)
	# the lamp glows while the beam is on
	if p_isik.canli() and isik.on:
		s_isik.modulate = Color(1.6, 1.6, 1.3)
	var rot := 0.0
	if routine >= 2:
		rot = (spin * 0.6 + sin(spin * 3.0) * 0.25) * -yon
	for sp in [govde_s, pervane, kuyruk, s_top, s_fuze, s_isik]:
		sp.rotation = rot
	p_top.position = Vector2(-40 * -yon, 18)
	p_fuze.position = Vector2(10 * -yon, 14)
	p_isik.position = Vector2(LAMBA.x * -yon, LAMBA.y)
	# searchlight beam
	isik.tepe = Vector2(LAMBA.x * -yon, LAMBA.y)
	isik.zemin = Vector2(lock_x - pos.x, floor_y - pos.y + 4)
	isik.queue_redraw()

