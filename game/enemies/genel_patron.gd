## A boss or mid-boss described by data (v2.0, levels 5-10). A subclass sets
## in _kur(): the art (a Serit of square frames), its weapons (PatronParca)
## with their boxes and muzzles in the frame, and its attacks; everything
## else - announcing attacks with "!", the health bars, weapons blowing up
## one by one, dying - is shared (AraPatron).
##
## Attacks (each needs a weapon that is still there, see `gerek`):
##   ates     aimed bursts from a muzzle
##   yelpaze  a fan of bullets
##   fuze     homing rockets with red target marks (akbaba_fuze)
##   bomba    shells lobbed at you (tank_mermisi)
##   lazer    a red warning line, then a beam across the arena (at chest
##            height: lie down; at the feet: jump)
##   hucum    runs across the arena (dash through it or jump)
##   sicra    leaps to your side; shockwaves where it lands
##   cagir    calls helpers (drones, soldiers...)
##   yagmur   red marks on the floor, then things fall from above
##   dalis    (flying) swoops low across the arena
## A flying boss (ucan) hovers above the floor and sways between attacks.
## The last weapon destroyed: it dies; an end boss (son) ends the level.
class_name GenelPatron
extends AraPatron

var son := false
var ucan := false
var ucus_y := -78.0            # how high a flying boss hovers over the floor
var hiz := 1.4                 # running / flying speed
var parcalar: Array = []
var kutu := {}                 # PatronParca -> Rect2 in the frame (right-facing)
var namlu := {}                # PatronParca -> Vector2 in the frame
var gerek := {}                # attack -> PatronParca it needs
var ayar := {}                 # attack -> {numbers}
var saldiri_1: Array = []      # attack order
var saldiri_2: Array = []      # below half health (shuffled)
var yardimci := "drone"        # what "cagir" calls
var yagmur_tur := "dusen"      # what "yagmur" drops
var yagmur_attrs := 1          # (dusen: 1 icicle, 2 steel plate, 3 acid drop)
var hasar_klasor := ""         # strips used once weapons are gone ("" = same)
var hasar_esik := 1            # ... this many of them
var giris_tur := "dus"         # dus: drops from above, sur: drives in from the right,
                               # yerinde: rises out of the floor where it stands
var sabit_yon := false         # always faces left (machines built into the arena)
var kilit := {}                # PatronParca -> [parts that must go first]
var _sway := 0.0
var _isaretler: Array = []
var _isin: ColorRect
var _isin_y := 0.0
var target_x := 0.0
var _kalan := 0
var _hedefler: Array = []


## Subclass: set boss_adi, serit, score, govde... then call parca() for each
## weapon and fill saldiri_1 / saldiri_2 / ayar / gerek.
func _kur() -> void:
	pass


## A weapon: name, hit points (times the difficulty's patron_can), box and
## muzzle in the frame.
func parca(ad: String, can: int, r: Rect2, agiz := Vector2(-1, -1)) -> PatronParca:
	var k := float(Ayar.d("patron_can"))
	# v3.7: a mid-boss met again in the second stage is tougher there
	if level and level.bolum_no >= 11 and "/ara_" in get_script().resource_path:
		k *= 1.6
	var pp := PatronParca.new(ad, maxi(3, roundi(can * k)))
	parcalar.append(pp)
	kutu[pp] = r
	namlu[pp] = agiz if agiz.x >= 0 else r.get_center()
	pp.kur(self)
	return pp


func init() -> void:
	super.init()
	var toplam := 0
	for pp in parcalar:
		toplam += pp.max_hp
	max_hp = maxi(1, toplam)
	hp = max_hp
	_isin = ColorRect.new()
	_isin.top_level = true
	_isin.visible = false
	add_child(_isin)
	for i in 4:
		var m := ColorRect.new()
		m.top_level = true
		m.color = Color("ff4040")
		m.size = Vector2(24, 3)
		m.visible = false
		add_child(m)
		_isaretler.append(m)


var _giris_x := 0.0


func _giris_basla() -> void:
	if ucan:
		pos.y = level.cam.y - 40
		air = false
		return
	match giris_tur:
		"sur":
			_giris_x = pos.x
			pos.x = level.cam.x + Level.VIEW.x + 140
			air = false
			return
		"yerinde":
			air = false
			_giris_x = 90.0
			return
	super._giris_basla()


func _giris_bitti() -> void:
	routine = 1
	no_player_hit = false
	act = "rest"
	t = 40


func _giris() -> void:
	if ucan:
		pos.y = move_toward(pos.y, floor_y + ucus_y, 1.6)
		_play("Idle", 6)
		if absf(pos.y - (floor_y + ucus_y)) < 1.0:
			_giris_bitti()
		return
	match giris_tur:
		"sur":
			_play("Walk", 4)
			pos.x = move_toward(pos.x, _giris_x, 1.4)
			if level.frame % 10 == 0:
				level.shake = 2
			if absf(pos.x - _giris_x) < 0.5:
				_landed()
				_giris_bitti()
			return
		"yerinde":
			# shaking and glowing into life
			_play("Idle", 8)
			_giris_x -= 1.0
			alpha = clampf(1.0 - _giris_x / 90.0, 0.0, 1.0)
			if int(_giris_x) % 12 == 0:
				level.shake = 3
				level.sound("charge")
			if _giris_x <= 0:
				alpha = 1.0
				_landed()
				_giris_bitti()
			return
	super._giris()


func face_player() -> void:
	if sabit_yon:
		facing_left = true
		return
	super.face_player()


## Strips a boss has no art for fall back to Idle.
func _play(name: String, speed := 6, loop := true) -> void:
	if serit and Serit.doku(serit.klasor, name) == null:
		name = "Idle"
	super._play(name, speed, loop)


func _sira(phase2: bool) -> Array:
	var q: Array = (saldiri_2 if phase2 and not saldiri_2.is_empty() else saldiri_1).duplicate()
	q = q.filter(_var_mi)
	if q.is_empty():
		q = ["bekle"]
	return q


func _var_mi(a: String) -> bool:
	var p = gerek.get(a, null)
	return p == null or p.canli()


func _a(act_: String, k: String, v):
	return ayar.get(act_, {}).get(k, v)


func _fight() -> void:
	if ucan and act == "rest":
		if warn_t > 0:
			warn_t -= 1
		face_player()
		_play("Idle", 6)
		_sway += 0.025
		var p = closest_player()
		var hedef := pos.x
		if p:
			hedef = clampf(p.pos.x + (90.0 if p.pos.x < (x_min + x_max) / 2.0 else -90.0), x_min, x_max)
		pos.x = move_toward(pos.x, hedef + sin(_sway) * 30.0, hiz * 0.6)
		pos.y = move_toward(pos.y, floor_y + ucus_y + sin(_sway * 2.0) * 8.0, 1.0)
		t -= 1
		if t <= 0:
			_next_act()
		return
	super._fight()


# ------------------------------------------------------------ geometry --

## A point in the frame (right-facing picture) -> world.
func nokta(v: Vector2) -> Vector2:
	var d := (v - serit.capa) * serit.kat
	if facing_left:
		d.x = -d.x
	return pos + d + serit.position


## A box in the frame -> world.
func kutu_dunya(r: Rect2) -> Rect2:
	var a := nokta(r.position)
	var b := nokta(r.end)
	return Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs())


func _namlu(pp: PatronParca) -> Vector2:
	return nokta(namlu[pp])


# ------------------------------------------------------------- attacks --

func _bekle() -> void:
	_play("Idle", 8)
	t += 1
	if t > 40:
		_end_act()


func _uyar(n := 34) -> void:
	_warn(n)
	_play("Attack", 6)


## ates: bursts of aimed shots.
func _ates() -> void:
	var pp: PatronParca = gerek.get("ates", parcalar[0])
	match adim:
		0:
			face_player()
			t = _warn(34)
			_play("Attack", 6)
			_kalan = int(_a("ates", "sayi", 6)) + (2 if phase2() else 0)
			adim = 1
		1:
			t -= 1
			if t <= 0:
				adim = 2
				t = 0
		2:
			t -= 1
			if t <= 0:
				if not pp.canli():
					_end_act()
					return
				fire_at_player(_namlu(pp), int(_a("ates", "hiz", 1)))
				_kalan -= 1
				t = int(_a("ates", "ara", 9))
				if _kalan <= 0:
					_end_act()


## yelpaze: a fan of bullets towards you, a few times.
func _yelpaze() -> void:
	var pp: PatronParca = gerek.get("yelpaze", parcalar[0])
	match adim:
		0:
			face_player()
			t = _warn(36)
			_play("Attack", 6)
			_kalan = int(_a("yelpaze", "tekrar", 3))
			adim = 1
		1:
			t -= 1
			if t <= 0:
				if not pp.canli():
					_end_act()
					return
				var from := _namlu(pp)
				var p = closest_player()
				var ana: float = (p.pos + Vector2(0, -12) - from).angle() if p else (PI if facing_left else 0.0)
				var n := int(_a("yelpaze", "adet", 5))
				var aci := float(_a("yelpaze", "aci", 0.22))
				var v := float(_a("yelpaze", "v", 1.6)) * Ayar.mermi_ayari()
				for i in n:
					var a: float = ana + (i - (n - 1) / 2.0) * aci
					var eb = level.spawn_enemy_bullet(from, Vector2.from_angle(a) * v)
					if eb:
						eb.source = kind()
				level.sound("enemy_fire")
				_kalan -= 1
				t = 34 if not phase2() else 26
				if _kalan <= 0:
					_end_act()


## fuze: homing rockets; red marks show where they will come down.
func _fuze() -> void:
	var pp: PatronParca = gerek.get("fuze", parcalar[0])
	match adim:
		0:
			face_player()
			t = _warn(40)
			_play("Attack", 6)
			_kalan = int(_a("fuze", "sayi", 3)) + (1 if phase2() else 0)
			_hedefler = []
			var p = closest_player()
			var px: float = p.pos.x if p else pos.x
			for i in _kalan:
				var x := clampf(px + (i - (_kalan - 1) / 2.0) * 46.0, level.cam.x + 20, level.cam.x + Level.VIEW.x - 20)
				_hedefler.append(Vector2(x, floor_y))
			for i in _isaretler.size():
				_isaretler[i].visible = i < _hedefler.size()
				if i < _hedefler.size():
					_isaretler[i].position = _hedefler[i] + Vector2(-12, -2)
			adim = 1
		1:
			t -= 1
			for m in _isaretler:
				m.modulate.a = 0.4 + 0.6 * float((level.frame >> 2) & 1)
			if t <= 0:
				adim = 2
				t = 0
		2:
			t -= 1
			if t <= 0:
				if not pp.canli() or _kalan <= 0:
					for m in _isaretler:
						m.visible = false
					_end_act()
					return
				var r = level.spawn_enemy("akbaba_fuze", _namlu(pp), 0)
				if r:
					r.vel = Vector2(1.6 * (-1.0 if facing_left else 1.0), -2.4)
					r.hedef = _hedefler[_hedefler.size() - _kalan]
					r.hiz = (3.0 if phase2() else 2.6) * Ayar.mermi_ayari()
				level.sound("cannon")
				_kalan -= 1
				t = 16


## bomba: shells lobbed at you and around you.
func _bomba() -> void:
	var pp: PatronParca = gerek.get("bomba", parcalar[0])
	match adim:
		0:
			face_player()
			t = _warn(34)
			_play("Attack", 6)
			_kalan = int(_a("bomba", "sayi", 3)) + (1 if phase2() else 0)
			adim = 1
		1:
			t -= 1
			if t <= 0:
				if not pp.canli() or _kalan <= 0:
					_end_act()
					return
				var p = closest_player()
				var from := _namlu(pp)
				var k: int = int(_a("bomba", "sayi", 3)) - _kalan
				var to := Vector2((p.pos.x if p else pos.x) + (k - 1) * 30.0, floor_y)
				var b = level.spawn_enemy("tank_mermisi", from, 0)
				if b:
					var fl := 40.0 + k * 6
					b.vel = Vector2((to.x - from.x) / fl, (to.y - from.y) / fl - 0.5 * 0.14 * fl)
				level.sound("cannon")
				_kalan -= 1
				t = 22


## lazer: a warning line, then the beam (high: lie down; low: jump).
func _lazer() -> void:
	var pp: PatronParca = gerek.get("lazer", parcalar[0])
	match adim:
		0:
			face_player()
			t = _warn(30)
			_play("Attack", 6)
			var alcak: bool = _a("lazer", "alcak", false) if not phase2() else (act_no % 2 == 0)
			_isin_y = floor_y - (8.0 if alcak else 26.0)
			_isin.color = Color(1, 0.2, 0.2, 0.7)
			_isin.size = Vector2(Level.VIEW.x, 1)
			_isin.position = Vector2(level.cam.x, _isin_y)
			_isin.visible = true
			adim = 1
			t = 50
		1:
			t -= 1
			_isin.visible = (t >> 2) & 1 == 0 or t < 12
			if t <= 0:
				if not pp.canli():
					_isin.visible = false
					_end_act()
					return
				adim = 2
				t = 34
				level.sound("charge")
				level.shake = 6
		2:
			t -= 1
			var kal := 6.0 + sin(t * 0.9) * 1.5
			_isin.color = Color(1, 0.85, 0.85) if (t >> 1) & 1 else Color(1, 0.35, 0.3)
			_isin.size = Vector2(Level.VIEW.x, kal)
			_isin.position = Vector2(level.cam.x, _isin_y - kal / 2.0)
			var p = closest_player()
			if p and p.alive() and oyuncu_kutusu(p).intersects(Rect2(_isin.position, _isin.size)):
				p.kill(kind() + ":lazer")
			# v3.0 HD-2D: the beam lights the arena
			for i in 3:
				HDIsik.parla(Vector2(level.cam.x + 70.0 + i * 140.0, _isin_y), Color(1.0, 0.3, 0.25), 1.4, 2, 1.1)
			if t <= 0:
				_isin.visible = false
				_end_act()


## hucum: runs across the arena.
func _hucum() -> void:
	match adim:
		0:
			face_player()
			t = _warn(36)
			_play("Idle", 4)
			adim = 1
		1:
			t -= 1
			if t <= 0:
				adim = 2
				target_x = x_min if facing_left else x_max
				level.sound("punch")
		2:
			_play("Walk", 3)
			pos.x = move_toward(pos.x, target_x, hiz * (2.6 if phase2() else 2.2))
			if absf(pos.x - target_x) < 1.0:
				adim = 3
				t = 20
				level.shake = 8
		3:
			t -= 1
			if t <= 0:
				_end_act()


## sicra: leaps over to you; shockwaves where it lands.
func _sicra() -> void:
	match adim:
		0:
			face_player()
			var p = closest_player()
			target_x = clampf(p.pos.x if p else pos.x, x_min, x_max)
			t = _warn(30)
			_play("Idle", 4)
			for i in _isaretler.size():
				_isaretler[i].visible = i == 0
			_isaretler[0].position = Vector2(target_x - 12, floor_y - 2)
			adim = 1
		1:
			t -= 1
			if t <= 0:
				air = true
				var fl := 44.0
				air_vel = Vector2((target_x - pos.x) / fl, -G * fl / 2.0)
				adim = 2
		2:
			_air_step()
			_play("Jump" if air_vel.y < 0 else "Fall", 6)
			if not air:
				_isaretler[0].visible = false
				_landed()
				for dir in [-1, 1]:
					var w = level.spawn_enemy("shockwave", Vector2(pos.x + dir * 30, floor_y), 0 if dir < 0 else 1)
					if w:
						w.speed = 2.6 if phase2() else 2.1
				adim = 3
				t = 26
		3:
			t -= 1
			if t <= 0:
				_end_act()


## cagir: calls two helpers.
func _cagir() -> void:
	match adim:
		0:
			t = _warn(40)
			_play("Attack", 6)
			adim = 1
		1:
			t -= 1
			if t <= 0:
				var cam: Vector2 = level.cam
				var n := 0
				for e in level.enemies:
					if e.kind() == yardimci and not e.removed and not e.dying:
						n += 1
				# one helper at a time (v3.7: was two - with the boss's own
				# fire and the falling debris that was too much at once)
				if n < 1:
					var sag := act_no % 2 == 0
					level.spawn_enemy(yardimci, cam + Vector2(Level.VIEW.x + 24 if sag else -24, 50 + 20 * n),
						1 if sag else 0)
				adim = 2
				t = 30
		2:
			t -= 1
			if t <= 0:
				_end_act()


## yagmur: marks on the floor, then rocks / icicles / debris fall there.
func _yagmur() -> void:
	match adim:
		0:
			t = _warn(36)
			_play("Attack", 6)
			var p = closest_player()
			var px: float = p.pos.x if p else pos.x
			_hedefler = []
			for i in 3 + (1 if phase2() else 0):
				_hedefler.append(clampf(px + (i - 1) * 52.0 + randf_range(-10, 10), level.cam.x + 16, level.cam.x + Level.VIEW.x - 16))
			for i in _isaretler.size():
				_isaretler[i].visible = i < _hedefler.size()
				if i < _hedefler.size():
					_isaretler[i].position = Vector2(_hedefler[i] - 12, floor_y - 2)
			adim = 1
			t = 50
		1:
			t -= 1
			for m in _isaretler:
				m.modulate.a = 0.4 + 0.6 * float((level.frame >> 2) & 1)
			if t <= 0:
				for x in _hedefler:
					var r = level.spawn_enemy(yagmur_tur, Vector2(x, level.cam.y - 10), yagmur_attrs)
					if r and "vel" in r:
						r.vel = Vector2(0, 2.0)
				for m in _isaretler:
					m.visible = false
				level.shake = 6
				adim = 2
				t = 40
		2:
			t -= 1
			if t <= 0:
				_end_act()


## dalis (flying): dives low across the arena.
func _dalis() -> void:
	match adim:
		0:
			face_player()
			t = _warn(34)
			adim = 1
			target_x = x_min if facing_left else x_max
		1:
			t -= 1
			pos.y = move_toward(pos.y, floor_y + ucus_y - 20, 1.0)
			if t <= 0:
				adim = 2
				level.sound("dive")
		2:
			pos.x = move_toward(pos.x, target_x, hiz * 2.4)
			pos.y = move_toward(pos.y, floor_y - float(_a("dalis", "yukseklik", 24)), 3.0)
			if absf(pos.x - target_x) < 2.0:
				adim = 3
		3:
			pos.y = move_toward(pos.y, floor_y + ucus_y, 1.8)
			if absf(pos.y - (floor_y + ucus_y)) < 2.0:
				_end_act()


# ---------------------------------------------------------------- hits --

func hit_by_bullet(b) -> bool:
	if dying or routine == 2:
		return false
	var h: PatronParca = null
	var zirh := false
	for pp in parcalar:
		if pp.canli() and kutu_dunya(kutu[pp]).has_point(b.pos):
			if not _acik(pp):
				zirh = true
				continue
			h = pp
			break
	if h == null and not zirh and not dunya(govde).has_point(b.pos):
		return false
	if h == null and not zirh and "vel" in b:
		# the bullet is at the armour: does its path lead into a weapon just
		# behind it? (weapons sit inside the body box)
		var v: Vector2 = b.vel.normalized() * 4.0
		for k in range(1, 20):
			var q: Vector2 = b.pos + v * k
			for pp in parcalar:
				if pp.canli() and _acik(pp) and kutu_dunya(kutu[pp]).grow(3).has_point(q):
					h = pp
					break
			if h != null:
				break
	if h == null or routine != 1:
		level.sound("hit")
		return true
	level.sound("part_hit")
	if h.vur(b.hasar if "hasar" in b else 1):
		_parca_patladi(h)
	_hp_topla()
	return true


## Can this weapon be hit yet (all the parts in front of it gone)?
func _acik(pp: PatronParca) -> bool:
	for k in kilit.get(pp, []):
		if k.canli():
			return false
	return true


func _hp_topla() -> void:
	hp = 0
	for pp in parcalar:
		hp += pp.hp


func _parca_patladi(pp: PatronParca) -> void:
	level.add_score(2500)
	level.shake = 10
	level.sound("big_explosion")
	var giden := parcalar.filter(func(q): return not q.canli()).size()
	if hasar_klasor != "" and giden >= hasar_esik and serit.klasor != hasar_klasor:
		serit.klasor = hasar_klasor
		serit.anim = ""
		level.shake = 20
		level.hud.show_note("ÇEKİRDEK AÇIKTA!")
	_hp_topla()
	if hp <= 0:
		_start_death()
		return
	level.hud.show_note("%s PATLADI!" % pp.ad)
	if gerek.get(act, null) == pp:
		_isin.visible = false
		for m in _isaretler:
			m.visible = false
		_end_act()


## For the test pilot: the weapon worth shooting at.
func hedef_nokta() -> Vector2:
	# the lowest weapon that can be hit (the easiest to reach)
	var best := Vector2.ZERO
	var var_ := false
	for pp in parcalar:
		if pp.canli() and _acik(pp):
			var c := kutu_dunya(kutu[pp]).get_center()
			if not var_ or c.y > best.y:
				best = c
				var_ = true
	return best if var_ else dunya(govde).get_center()


func touches_player(p) -> bool:
	if ucan and act == "dalis" and adim == 2:
		return dunya(govde.grow(-4)).intersects(oyuncu_kutusu(p))
	if act == "hucum" and adim == 2:
		return dunya(govde.grow(-4)).intersects(oyuncu_kutusu(p))
	return super.touches_player(p)


func _start_death() -> void:
	_isin.visible = false
	for m in _isaretler:
		m.visible = false
	super._start_death()
	for e in level.enemies:
		if e.kind() in ["akbaba_fuze", "tank_mermisi", "drone"] and e != self:
			e.remove()
	if son:
		explosions_left = 24
		delay = 10
	if ucan:
		pos.y = minf(pos.y, floor_y - 4)


func routine_step() -> void:
	if routine >= 3:
		# an end boss is gone: a moment of quiet, then the level is won
		delay -= 1
		if delay <= 0 and routine == 3:
			routine = 4
			level.level_clear()
		return
	super.routine_step()


func _die() -> void:
	if ucan and pos.y < floor_y - 4:
		# a flying boss falls burning
		pos.y = move_toward(pos.y, floor_y - 4, 1.2)
		rotation = move_toward(rotation, 0.3 * (-1.0 if facing_left else 1.0), 0.01)
	if not son:
		super._die()
		return
	delay -= 1
	if delay > 0:
		return
	if explosions_left > 0:
		delay = 5
		var r := dunya(govde)
		level.spawn_explosion(Vector2(randf_range(r.position.x, r.end.x), randf_range(r.position.y, r.end.y)),
			randi() % 3 == 0)
		if explosions_left % 4 == 0:
			level.sound("big_explosion")
		explosions_left -= 1
		level.shake = 4
		if explosions_left == 0:
			var m := dunya(govde).get_center()
			for k in 8:
				level.spawn_explosion(m + Vector2(randf_range(-60, 60), randf_range(-40, 20)), true)
			level.shake = 16
			level.sound("big_explosion")
			fade = 30
		return
	fade -= 1
	delay = 1
	alpha = maxf(0.0, fade / 30.0)
	if fade <= 0:
		visible = false
		routine = 3
		delay = 100


func draw_sprite() -> void:
	super.draw_sprite()
	for pp in parcalar:
		pp.position = kutu_dunya(kutu[pp]).get_center() - pos
		pp.tick(level, pos)
		pp.parlat_serit(serit, kutu[pp])
		# v3.0 HD-2D: a weak point glows while it lives (and you can hit it)
		if HDIsik.hd():
			var l: PointLight2D = pp.get_meta("isik") if pp.has_meta("isik") else null
			if l == null and pp.canli():
				l = HDIsik.isik_ekle(pp, Color(1.0, 0.4, 0.3), 0.7, 0.0)
				pp.set_meta("isik", l)
			if l:
				l.energy = (0.35 + 0.25 * sin(level.frame * 0.12)) * (1.0 if _acik(pp) else 0.35) if pp.canli() else 0.0
