## Test pilot (--otopilot SEED): plays the game by itself so difficulty can be
## measured. It runs right, fires all the time, aims at enemies above or
## below, jumps over pits and walls, dodges some bullets (`skill`), waits in
## front of the boss and presses START on menus. Used with --god and
## --vurulma-log to record every hit along a level.
class_name TestPilotu
extends RefCounted

var rng := RandomNumberGenerator.new()
var skill := 0.5          # chance to dodge a bullet coming at the body
var t := 0
var stop_until := 0
var jump_hold := 0
var jump_cool := 0
var dash_use := true      # the pilot also dodges with the dash


func _init(seed_value: int, dodge := 0.5) -> void:
	rng.seed = seed_value
	skill = dodge


var _frame := -1
var _last := 0


func input(level) -> int:
	# the game may ask several times per frame; decide once per frame
	var f := Engine.get_physics_frames()
	if f == _frame:
		return _last
	_frame = f
	_last = _decide(level)
	return _last


var no := 1      # v3.6 co-op: the player this pilot plays


func _decide(level) -> int:
	t += 1
	if level == null or not is_instance_valid(level) or (level.player2 if no == 2 and level.player2 else level.player) == null or level.done:
		return Player.START if t % 30 < 2 else 0
	var p: Player = level.player2 if no == 2 and level.player2 else level.player
	if p.state != 2:
		return 0
	var bits := 0
	if t & 2:
		bits |= Player.B
	# --- moving
	var boss_here: bool = level.boss != null and is_instance_valid(level.boss) and level.boss.hp > 0
	var sx: float = p.pos.x - level.cam.x
	var move := true
	if t < stop_until:
		move = false
	elif rng.randf() < 0.004:
		stop_until = t + rng.randi_range(20, 60)
	if boss_here and sx > 70:
		move = false
	if move:
		bits |= Player.RIGHT
	elif boss_here and sx > 96:
		bits |= Player.LEFT
	# --- boss specific dodging (what a player learns after a try or two)
	if boss_here:
		var dodge := _boss_dodge(level, p, sx)
		if dodge >= 0:
			return dodge | (bits & Player.B)
	# --- aiming at a boss weapon (v1.6): walk to where a diagonal shot
	# reaches it and fire up-right, or straight ahead when it is low
	if boss_here and level.boss.has_method("hedef_zipla") and level.boss.hedef_zipla():
		# level shots from the top of a jump, about 140 px in front of it
		if p.jump_status == 0 and jump_cool == 0 and rng.randf() < 0.3:
			jump_hold = 14
			jump_cool = 10
		# keep 90-160 px from it on whichever side, facing it
		var gap: float = level.boss.pos.x - p.pos.x
		var toward := Player.RIGHT if gap > 0 else Player.LEFT
		var away := Player.LEFT if gap > 0 else Player.RIGHT
		bits &= ~(Player.RIGHT | Player.LEFT)
		if absf(gap) > 160:
			bits |= toward
		elif absf(gap) < 90 and t % 24 < 12:
			bits |= away
		elif t % 8 == 0:
			bits |= toward
	elif boss_here and level.boss.has_method("hedef_nokta"):
		var tp: Vector2 = level.boss.hedef_nokta()
		var d: Vector2 = tp - (p.pos + Vector2(0, -13))
		if d.y < -14:
			# v2.0: on whichever side the boss is (they move about now)
			var up := -d.y
			var sag := d.x >= 0
			var yon := Player.RIGHT if sag else Player.LEFT
			var geri := Player.LEFT if sag else Player.RIGHT
			var arka_bos: bool = sx > 24 if sag else sx < Level.VIEW.x - 24
			bits &= ~(Player.RIGHT | Player.LEFT)
			if absf(d.x) > up + 10 and absf(d.x) < 180 and up > 30:
				# too high to reach with a diagonal from here (a wide boss
				# in the way): jump and fire level from the top of the jump
				bits |= yon
				if p.jump_status == 0 and jump_cool == 0:
					jump_hold = 14
					jump_cool = 16
			elif absf(d.x) > up + 10:
				bits |= Player.UP | yon
			elif absf(d.x) < up - 24 and arka_bos:
				bits |= geri
			else:
				bits |= Player.UP | yon
		else:
			# level with the gun or below: face it and fire (tap toward it
			# to turn round without walking into it)
			var yon2 := Player.RIGHT if d.x >= 0 else Player.LEFT
			var bakiyor: bool = (d.x >= 0) != p.facing_left
			bits &= ~(Player.RIGHT | Player.LEFT)
			if not bakiyor or (absf(d.x) > 150 and t % 3 == 0):
				bits |= yon2
	# --- aiming at the closest enemy ahead
	var target = null if boss_here else _closest_enemy(level, p)
	if target:
		var dy: float = target.pos.y - p.pos.y
		if dy < -28:
			bits |= Player.UP
			if not move:
				bits |= Player.RIGHT if rng.randf() < 0.5 else 0
		elif dy > 28 and p.jump_status == 0:
			bits |= Player.DOWN
	# --- jumping
	if jump_cool > 0:
		jump_cool -= 1
	if jump_hold > 0:
		jump_hold -= 1
		bits |= Player.A
	elif p.jump_status == 0 and jump_cool == 0:
		var want := false
		if move and (_pit_ahead(level, p) or _wall_ahead(level, p)):
			want = true
		elif _bullet_coming(level, p) and rng.randf() < skill:
			if dash_use and p.dash_cool == 0 and rng.randf() < 0.5:
				# dodge through it (away from a boss)
				return (bits & ~(Player.RIGHT | Player.LEFT | Player.A)) | Player.DASH | \
					(Player.LEFT if boss_here else 0)
			want = true
		elif rng.randf() < (0.03 if boss_here else 0.006):
			want = true
		if want:
			jump_hold = 12
			jump_cool = 14
			bits |= Player.A
			bits &= ~Player.DOWN
	return bits


var _plans := {}   # threat -> will the pilot dodge it (decided once)


func _plan(key) -> bool:
	if not _plans.has(key):
		_plans[key] = rng.randf() < skill + 0.35
	return _plans[key]


## Extra input against the tank boss, or -1 to play normally. Whether a
## threat is dodged is decided once per threat (like a player who either
## sees it coming or doesn't).
func _boss_dodge(level, p, sx: float) -> int:
	var b = level.boss
	if b is AraPatron:
		return _ara_dodge(level, p, b)
	if b.kind() == "boss_drake":
		return _drake_dodge(level, p, b)
	if b.kind() != "boss_tank":
		return -1
	for e in level.enemies:
		if e.kind() == "zehir_gazi" and not e.removed and _plan(e.get_instance_id()):
			return Player.DOWN if p.jump_status == 0 else 0
	if b.act == "ram" and b.adim <= 2 and _plan("act%d" % b.act_no):
		return Player.LEFT if sx > 70 else 0
	for e in level.enemies:
		if e.kind() != "tank_mermisi" or e.dying or e.removed or not _plan(e.get_instance_id()):
			continue
		var dy: float = p.pos.y + 0x15 - e.pos.y
		var vy: float = e.vel.y
		var g := 0.14
		var disc := vy * vy + 2.0 * g * dy
		if disc < 0:
			continue
		var tl := (-vy + sqrt(disc)) / g
		var land: float = e.pos.x + e.vel.x * tl
		if absf(land - p.pos.x) < 26:
			if land >= p.pos.x and sx > 40:
				return Player.LEFT
			return Player.RIGHT
	return -1


## Against a mid-boss: get away from its landing mark, its charge and its
## scythe, dash through when cornered.
func _ara_dodge(level, p, b) -> int:
	if b.routine != 1 or not _plan("ara%d" % b.act_no):
		return -1
	var dx: float = p.pos.x - b.pos.x
	var away := Player.LEFT if dx < 0 else Player.RIGHT
	var room: bool = (p.pos.x - level.cam.x > 40) if dx < 0 else (level.cam.x + Level.VIEW.x - p.pos.x > 40)
	var danger := false
	var reach := 0.0
	match b.act:
		"leap", "sicra":
			if b.adim <= 2:
				dx = p.pos.x - b.target_x
				away = Player.LEFT if dx < 0 else Player.RIGHT
				room = (p.pos.x - level.cam.x > 40) if dx < 0 else (level.cam.x + Level.VIEW.x - p.pos.x > 40)
				danger = absf(dx) < 70
		"charge":
			danger = b.adim <= 3
			reach = 110.0
		"hucum":
			# a charge across the floor: dash through it when it comes
			if b.adim == 2 and absf(dx) < 70 and p.dash_cool == 0:
				return Player.DASH | (Player.RIGHT if dx < 0 else Player.LEFT)
			return -1
		"sweep", "walk":
			danger = true
			reach = 130.0
		"lazer":
			# v2.0 (GenelPatron): jump a beam along the floor, lie under a high one
			if b.adim == 1 and b.t < 14 or b.adim == 2:
				var alcak: bool = b._isin_y > b.floor_y - 16
				if alcak:
					return Player.A if p.jump_status == 0 else 0
				return Player.DOWN if p.jump_status == 0 else 0
			return -1
	if not danger:
		return -1
	if reach > 0 and absf(dx) > reach:
		return 0
	if room:
		return away
	if p.dash_cool == 0 and absf(dx) < 80:
		return Player.DASH | (Player.RIGHT if dx < 0 else Player.LEFT)
	return 0


## Against GİGA-DRAKE: lie down under the ram, get away from the marks of
## the rockets and of the serpent's bite.
func _drake_dodge(level, p, b) -> int:
	if b.routine != 1 or not _plan("drake%d" % b.act_no):
		return -1
	match b.act:
		"piston":
			if b.adim >= 1 and b.adim <= 3 and p.jump_status == 0:
				return Player.DOWN
		"isir", "roket":
			if b.adim <= 2:
				for m in b.isaretler:
					if m.visible and absf(m.global_position.x + 11 - p.pos.x) < 30:
						var room: bool = p.pos.x - level.cam.x > 50
						return Player.LEFT if room else Player.RIGHT
	return -1


func _closest_enemy(level, p):
	var best = null
	var bd := 1e9
	for e in level.enemies:
		if e.dying or e.bullets_pass or e is EnemyBullet or e.has_method("picked_up"):
			continue
		var d: Vector2 = e.pos - p.pos
		if d.x < -8 or d.x > 200:
			continue
		var dist := d.length()
		if dist < bd:
			bd = dist
			best = e
	return best


func _pit_ahead(level, p) -> bool:
	for dx in [12]:
		var x: float = p.pos.x + dx
		var y: float = p.pos.y + 0x15
		var found := false
		while y < level.cam.y + Level.VIEW.y + 32:
			var c: int = level.col_at(x, y)
			if c != 0:
				found = not (level.asit and c == 4)   # v1.9.2: acid is a pit
				break
			y += 16
		if not found:
			return true
	return false


func _wall_ahead(level, p) -> bool:
	return level.is_wall(p.pos.x + 14, p.pos.y + 4) or level.is_wall(p.pos.x + 14, p.pos.y - 8)


func _bullet_coming(level, p) -> bool:
	for e in level.enemies:
		if not (e is EnemyBullet or e.kind() in ["grenade", "shockwave", "kaya_tasi"]):
			continue
		var d: Vector2 = e.pos - p.pos
		var vx: float = e.vel.x if e.kind() != "shockwave" else (1.0 if e.attrs & 1 else -1.0)
		if absf(d.y) < 24 and absf(d.x) < 56 and signf(vx) == -signf(d.x):
			return true
	return false
