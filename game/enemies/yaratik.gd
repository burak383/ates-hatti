## v3.5, 2. aşama: the hive's creatures. One script, the kind is attrs
## ("dusman: Y = yaratik 3" in a level file). Each has a reason to behave as
## it does - they are animals of an alien ecosystem, not soldiers:
##   0 YENGEÇ     scuttles at you along the ground, darts the last steps
##   1 SIÇRAYAN   a seed-bug: waits, then leaps at you in an arc
##   2 AHTAPOT    floats over the ground, drops spore blobs straight down
##   3 SALYANGOZ  sits still, spits a fan of 3 acid globs when you come close
##   4 SOLUCAN    hides under the ground (can't be hit), bursts out to bite
##                when you pass over it, then dives back
##   5 KURBAĞA    the frogman: patrols, leaps at you, thrusts its trident
##   6 BALIK      lives in the water, jumps out in an arc toward you
##   7 SPOR       a floating spore: drifts toward you, bursts into 6 globs
##                when shot or when you are near
##   8 YUMURTA    an egg cluster: hatches crabs while you are near (8 hits)
##   9 MAYIN      a floating mine in the water: touching it kills
## Art: araclar/grafik/yaratiklar_v35.py (sources in KAYNAKLAR.txt).
extends Enemy

enum { YENGEC, SICRAYAN, AHTAPOT, SALYANGOZ, SOLUCAN, KURBAGA, BALIK, SPOR, YUMURTA, MAYIN }
const AD := ["yengec", "sicrayan", "ahtapot", "salyangoz", "solucan", "kurbaga", "balik", "spor", "yumurta", "mayin"]
const G := 0.2

var tur := 0
var t := 0
var sola := true
var hava := false
var evre := 0
var baslangic := Vector2()
var cocuklar: Array = []


func init() -> void:
	tur = clampi(attrs & 15, 0, 9)
	baslangic = pos
	routine = 1
	t = randi() % 40
	match tur:
		YENGEC:
			# v3.7: the box now covers the whole picture (it was only the legs, so a
			# standing shot went through the shell)
			hp = 3; score = 300; box = Rect2(-13, -10, 26, 25); snap_to_ground()
		SICRAYAN:
			hp = 3; score = 400; box = Rect2(-12, -6, 24, 21); snap_to_ground(); t = 30 + randi() % 50
		AHTAPOT:
			hp = 4; score = 500; box = Rect2(-11, -15, 22, 30)
		SALYANGOZ:
			hp = 6; score = 600; box = Rect2(-14, -12, 28, 27); snap_to_ground(); t = 40
		SOLUCAN:
			hp = 4; score = 500; box = Rect2(-8, -14, 16, 29); snap_to_ground()
			bullets_pass = true; no_player_hit = true
		KURBAGA:
			hp = 5; score = 700; box = Rect2(-12, -18, 24, 33); snap_to_ground()
		BALIK:
			hp = 2; score = 300; box = Rect2(-12, -9, 24, 18)
			bullets_pass = true; no_player_hit = true; t = 40 + randi() % 60
		SPOR:
			hp = 1; score = 200; box = Rect2(-6, -6, 12, 12)
		YUMURTA:
			hp = 8; score = 1000; box = Rect2(-15, -9, 30, 24); snap_to_ground(); t = 60
		MAYIN:
			hp = 3; score = 300; box = Rect2(-16, -16, 32, 32)


func routine_step() -> void:
	t += 1
	var p = closest_player()
	match tur:
		YENGEC: _yengec(p)
		SICRAYAN: _sicrayan(p)
		AHTAPOT: _ahtapot(p)
		SALYANGOZ: _salyangoz(p)
		SOLUCAN: _solucan(p)
		KURBAGA: _kurbaga(p)
		BALIK: _balik(p)
		SPOR: _spor(p)
		YUMURTA: _yumurta(p)
		MAYIN:
			pos.y = baslangic.y + sin(t * 0.05) * 3.0


# ------------------------------------------------------------- walking --

## Walks `hiz` toward its facing on the ground; stops at edges and walls.
func _yuru(hiz: float) -> void:
	var dir := -1.0 if sola else 1.0
	var ahead := pos.x + dir * 14
	if level.bg_collision_code(ahead, pos.y + 0x14) == 0 or level.is_wall(ahead, pos.y):
		vel.x = 0
	else:
		vel.x = dir * hiz
	pos.x += vel.x
	var code: int = level.bg_collision_code(pos.x, pos.y + 0x10)
	if code != 0 and code != 4:
		snap_to_bg(0x10, code)


## In the air: falls, lands. Returns true while flying.
func _ucus() -> bool:
	if not hava:
		return false
	vel.y += G
	apply_velocity()
	var code: int = level.bg_collision_code(pos.x, pos.y + 0x10)
	if vel.y > 0 and code != 0 and code != 4:
		snap_to_bg(0x10, code)
		hava = false
		vel = Vector2.ZERO
		t = 0
	return true


func _zipla(p, vx: float, vy: float) -> void:
	if p:
		sola = p.pos.x < pos.x
	hava = true
	vel = Vector2((-1.0 if sola else 1.0) * vx, vy)
	level.sound("creature_jump")


func _yengec(p) -> void:
	if _ucus():
		return
	if p:
		sola = p.pos.x < pos.x
	var yakin: bool = p != null and absf(p.pos.x - pos.x) < 48
	_yuru(1.45 if yakin else 0.8)   # v3.7: was 1.9 (faster than the player)


func _sicrayan(p) -> void:
	if _ucus():
		return
	if p and t > 70 and absf(p.pos.x - pos.x) < 160:
		_zipla(p, clampf(absf(p.pos.x - pos.x) / 40.0, 0.8, 2.4), -4.4)


func _kurbaga(p) -> void:
	if _ucus():
		return
	if evre > 0:
		evre -= 1          # the trident thrust
		return
	if p:
		var d: float = absf(p.pos.x - pos.x)
		sola = p.pos.x < pos.x
		if d < 34 and t > 30:
			evre = 24
			t = 0
			return
		if d < 140 and t > 80:
			_zipla(p, clampf(d / 36.0, 1.0, 2.6), -3.8)
			return
	_yuru(0.6)


# ------------------------------------------------------------- shooting --

func _ahtapot(p) -> void:
	if p:
		var dx: float = p.pos.x - pos.x
		pos.x += clampf(dx * 0.01, -0.5, 0.5)
		sola = dx < 0
	pos.y = baslangic.y + sin(t * 0.06) * 6.0
	if t % 110 == 60 and p and absf(p.pos.x - pos.x) < 90:
		var b = level.spawn_enemy_bullet(pos + Vector2(0, 12), Vector2(0, 1.4))
		if b:
			b.source = "ahtapot"


func _salyangoz(p) -> void:
	if p:
		sola = p.pos.x < pos.x
	if evre > 0:
		evre -= 1
		if evre == 10 and p:
			# a fan of three acid globs
			var from := pos + Vector2(-12 if sola else 12, -6)
			var v := EnemyBullet.aimed_velocity(from, p.pos, 1)
			for a in [-0.25, 0.0, 0.25]:
				var b = level.spawn_enemy_bullet(from, v.rotated(a))
				if b:
					b.source = "salyangoz"
			level.sound("enemy_fire")
		return
	if p and t > 100 and absf(p.pos.x - pos.x) < 200:
		evre = 40
		t = 0


func _spor(p) -> void:
	if p:
		var d: Vector2 = p.pos - pos
		pos += d.normalized() * 0.45
		if d.length() < 26:
			_patla_spor()
			return
	pos.y += sin(t * 0.1) * 0.3


func _patla_spor() -> void:
	for k in 6:
		var b = level.spawn_enemy_bullet(pos, Vector2.from_angle(k * TAU / 6.0 + 0.3) * 1.2)
		if b:
			b.source = "spor"
	hp = 0
	level.add_score(score)
	start_explosion()


func on_destroyed() -> void:
	if tur == SPOR:
		_patla_spor()
		return
	circular_explosion = tur == MAYIN or tur == YUMURTA
	start_explosion()


# --------------------------------------------------------- hiding ones --

func _solucan(p) -> void:
	match evre:
		0:  # under the ground
			if p and t > 60 and absf(p.pos.x - pos.x) < 56:
				evre = 1
				t = 0
				bullets_pass = false
				level.sound("dive")
				if p:
					sola = p.pos.x < pos.x
		1:  # bursting out
			if t >= 20:
				evre = 2
				t = 0
				no_player_hit = false
		2:  # biting
			if t >= 60:
				evre = 3
				t = 0
				no_player_hit = true
		3:  # back down
			if t >= 20:
				evre = 0
				t = 0
				bullets_pass = true


func _balik(p) -> void:
	if hava:
		vel.y += 0.16
		apply_velocity()
		if vel.y > 0 and pos.y >= baslangic.y:
			pos = Vector2(pos.x, baslangic.y)
			hava = false
			bullets_pass = true
			no_player_hit = true
			t = 0
			Parcacik.kivilcim(pos, Vector2.UP, 6, Color(0.7, 0.9, 1.0))
		return
	if p and t > 100 and absf(p.pos.x - pos.x) < 150:
		sola = p.pos.x < pos.x
		hava = true
		bullets_pass = false
		no_player_hit = false
		vel = Vector2(clampf((p.pos.x - pos.x) / 60.0, -1.8, 1.8), -5.2)
		Parcacik.kivilcim(pos, Vector2.UP, 8, Color(0.7, 0.9, 1.0))
		level.sound("creature_jump")


func _yumurta(p) -> void:
	cocuklar = cocuklar.filter(func(c): return is_instance_valid(c) and not c.removed and not c.dying)
	if p and t > 240 and absf(p.pos.x - pos.x) < 180 and cocuklar.size() < 2:   # v3.7: was 150
		t = 0
		evre = 20
		var c = level.spawn_enemy("yaratik", pos + Vector2(0, -2), YENGEC)
		if c:
			c.sola = p.pos.x < pos.x
			cocuklar.append(c)
	if evre > 0:
		evre -= 1


# ---------------------------------------------------------------- draw --

func cause_name() -> String:
	return AD[tur]


func touches_player(pl) -> bool:
	if (tur == SOLUCAN or tur == BALIK) and no_player_hit:
		return false
	return super.touches_player(pl)


func draw_sprite() -> void:
	if dying:
		super.draw_sprite()
		return
	var k := ""
	match tur:
		YENGEC: k = "yengec_%d" % ((t >> 2) % 4)
		SICRAYAN: k = "sicrayan_zipla" if hava else "sicrayan_dur_%d" % ((t >> 3) % 4)
		AHTAPOT: k = "ahtapot_%d" % ((t >> 3) % 4)
		SALYANGOZ: k = "salyangoz_tukur_%d" % clampi((40 - evre) / 4, 0, 9) if evre > 0 else "salyangoz_dur_%d" % ((t >> 4) % 4)
		SOLUCAN:
			match evre:
				0: k = ""
				1: k = "tsolucan_cik_%d" % clampi(t / 2, 0, 9)
				2: k = "tsolucan_isir_%d" % ((t >> 2) % 6)
				3: k = "tsolucan_cik_%d" % clampi(9 - t / 2, 0, 9)
		KURBAGA: k = "kurbaga_atak_%d" % clampi((24 - evre) / 6, 0, 3) if evre > 0 else "kurbaga_yuru_%d" % ((t >> 3) % 6)
		BALIK: k = "balik_%d" % ((t >> 2) % 4) if hava else ""
		SPOR: k = "spor_%d" % ((t >> 3) % 4)
		YUMURTA: k = "yumurta_acik" if evre > 0 else "yumurta_%d" % ((t >> 4) % 4)
		MAYIN: k = "mayin"
	if k == "":
		sprite.visible = false
		return
	var flip := sola           # the art faces right
	if tur == BALIK:
		sprite.rotation = vel.angle() + (PI if vel.x < 0 else 0.0) if hava else 0.0
	Sprites.show(sprite, k, flip)
