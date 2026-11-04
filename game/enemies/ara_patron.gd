## Base for the mid-bosses drawn with the CraftPix art (assets/craftpix/<folder>,
## 2x). Like the end bosses they lock the screen, have a health bar and attack
## ONE AT A TIME: a blinking "!" (and a pose) announces every attack and there
## is a pause after it. When beaten the screen scrolls on.
##
## A subclass sets the art and numbers in `_kur()`, lists its attacks in
## `_sira()` and implements each attack as a method "_<name>()" that ends
## with `_end_act()`. Coordinates of boxes are for the boss facing right
## (they are mirrored when it faces left).
class_name AraPatron
extends Enemy

const KAT := 2.0
const G := 0.22                 # gravity for jumps (px / frame²)

var boss_adi := ""
var serit: Serit
var max_hp := 1
var hp_taban := 30              # times the difficulty's patron_can
var govde := Rect2(-24, -70, 48, 70)    # body (shots and touching)
var anim := "Idle"
var anim_i := 0
var anim_t := 0
var anim_speed := 6
var anim_loop := true
var warn: Yazi
var warn_t := 0
var act := ""
var last_act := ""
var act_no := 0
var adim := 0
var t := 0
var queue: Array = []
var facing_left := true
var floor_y := 0.0
var x_min := 0.0
var x_max := 0.0
var air := false
var air_vel := Vector2.ZERO
var explosions_left := 0
var fade := 0
var alpha := 1.0
var lock_screen_x := Level.VIEW.x - 110.0
var geri_sicra := 70.0          # hops back when the player is closer than this
var temas := {}                 # act -> steps in which touching the body hurts


func init() -> void:
	is_boss = true
	no_player_hit = true
	bullets_pass = false
	_kur()
	max_hp = maxi(8, roundi(hp_taban * float(Ayar.d("patron_can"))))
	hp = max_hp
	snap_to_ground(0)
	floor_y = pos.y
	level.boss_appears(self)
	var lock: float = level.lock_arena(pos.x - lock_screen_x)
	_arena(lock)
	warn = Yazi.new()
	warn.text = "!"
	warn.boyut = Yazi.BUYUK
	warn.hiza = Yazi.Hiza.ORTA
	warn.color = Color("ffe040")
	warn.visible = false
	add_child(warn)
	routine = 0
	_giris_basla()


## Subclass: set boss_adi, serit, hp_taban, govde, score...
func _kur() -> void:
	pass


## Subclass: the attack order (phase 2 = below half health).
func _sira(_phase2: bool) -> Array:
	return []


## Subclass: how the boss enters (default: drops from above).
func _giris_basla() -> void:
	pos.y = level.cam.y - 20
	air = true
	air_vel = Vector2.ZERO


## Arena: the flat floor around the boss, inside the locked screen.
func _arena(lock: float) -> void:
	x_min = lock + 40
	x_max = lock + Level.VIEW.x - 40
	# stop where the floor changes height (slopes, walls, pits)
	var x := pos.x
	while x > x_min and _floor_same(x - 8):
		x -= 8
	x_min = maxf(x_min, x + absf(govde.position.x) + 8)
	x = pos.x
	while x < x_max and _floor_same(x + 8):
		x += 8
	x_max = minf(x_max, x - absf(govde.position.x) - 8)


func _floor_same(x: float) -> bool:
	return level.col_at(x, floor_y + 4) != 0 and level.col_at(x, floor_y - 12) == 0 \
		and level.col_at(x, floor_y - 40) == 0


func _check_offscreen() -> void:
	pass


func phase2() -> bool:
	return hp * 2 <= max_hp


func routine_step() -> void:
	match routine:
		0: _giris()
		1: _fight()
		2: _die()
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


func _giris() -> void:
	if air:
		_air_step()
		_play("Fall", 6)
		return
	_landed()
	routine = 1
	no_player_hit = false
	act = "rest"
	t = 40


## Gravity, landing on the arena floor.
func _air_step() -> void:
	air_vel.y += G
	pos += air_vel
	pos.x = clampf(pos.x, x_min, x_max)
	if air_vel.y > 0 and pos.y >= floor_y:
		pos.y = floor_y
		air = false
		air_vel = Vector2.ZERO


func _landed() -> void:
	level.shake = 8
	level.sound("punch")


func face_player() -> void:
	var p = closest_player()
	if p:
		facing_left = p.pos.x < pos.x


func _fight() -> void:
	if warn_t > 0:
		warn_t -= 1
	if act == "rest":
		if air:
			_air_step()
			_play("Fall", 6)
			if not air:
				_landed()
			return
		face_player()
		_play("Idle", 8)
		t -= 1
		var p = closest_player()
		if p and absf(p.pos.x - pos.x) < geri_sicra and t > 20 and t < 50:
			# too close: hop back to make room
			var back := -1.0 if p.pos.x > pos.x else 1.0
			var to := clampf(pos.x + back * 90.0, x_min, x_max)
			if absf(to - pos.x) > 30:
				air = true
				air_vel = Vector2((to - pos.x) / 40.0, -G * 20.0)
				return
		if t <= 0:
			_next_act()
		return
	call("_" + act)


func _next_act() -> void:
	if queue.is_empty():
		queue = _sira(phase2())
		if phase2():
			queue.shuffle()
			if queue.size() > 1 and queue[0] == last_act:
				queue.push_back(queue.pop_front())
	act = queue.pop_front()
	last_act = act
	act_no += 1
	adim = 0
	t = 0


func _end_act() -> void:
	act = "rest"
	t = level.ates_arasi(40 if phase2() else 70)


## A box (given for facing right) placed in the world for the current facing.
func dunya(r: Rect2) -> Rect2:
	if facing_left:
		r = Rect2(-r.position.x - r.size.x, r.position.y, r.size.x, r.size.y)
	r.position += pos
	return r


## The player's body as a box (feet at pos.y + 0x15).
static func oyuncu_kutusu(p) -> Rect2:
	var feet: float = p.pos.y + 0x15
	var h := 32.0 + Ayar.bas_payi()   # v3.7: the taller hero's head too
	if p.action_state == 0x3f or p.action_state == 0x5f:
		h = 13.0
	elif p.jump_status & 0x80:
		h = 22.0
	return Rect2(p.pos.x - 5, feet - h, 10, h)


func vurdu_mu(r: Rect2) -> bool:
	var p = closest_player()
	return p != null and dunya(r).intersects(oyuncu_kutusu(p))


func hit_by_bullet(b) -> bool:
	if dying or routine == 2:
		return false
	if not dunya(govde).has_point(b.pos):
		return false
	level.sound("hit")
	if routine == 1:
		hp -= b.hasar if "hasar" in b else 1
		hit_flash = 3
		if hp <= 0:
			hp = 0
			_start_death()
	return true


func touches_player(p) -> bool:
	if routine == 2 or no_player_hit or not tehlikeli():
		return false
	return dunya(govde.grow(-4)).intersects(oyuncu_kutusu(p))


## Does touching the body hurt right now? Only while it comes down on you
## or in the attack steps listed in `temas` - standing next to it is safe.
func tehlikeli() -> bool:
	if air and air_vel.y > 0:
		return true
	return temas.has(act) and adim in temas[act]


func cause_name() -> String:
	return kind() + ":" + act


# ----------------------------------------------------------------- death --

func _start_death() -> void:
	routine = 2
	explosions_left = 10
	delay = 20
	warn_t = 0
	tint = Color.WHITE
	no_player_hit = true
	air = false
	pos.y = floor_y
	level.add_score(score)
	_play("Death", 7, false)
	for e in level.enemies:
		if e is EnemyBullet or e.kind() in ["kaya_tasi", "shockwave", "grenade"]:
			e.remove()
	level.sound("big_explosion")


func _die() -> void:
	delay -= 1
	if delay > 0:
		return
	if explosions_left > 0:
		delay = 7
		var r := dunya(govde)
		level.spawn_explosion(Vector2(randf_range(r.position.x, r.end.x), randf_range(r.position.y, r.end.y)),
			randi() & 1 == 0)
		explosions_left -= 1
		if explosions_left == 0:
			fade = 60
			level.mid_boss_done(self)
		return
	fade -= 1
	delay = 1
	alpha = fade / 60.0
	if fade <= 0:
		remove()


func step() -> void:
	super.step()
	modulate.a = alpha


func draw_sprite() -> void:
	sprite.visible = false
	var i := anim_i
	if not anim_loop:
		i = mini(i, serit.uzunluk(anim) - 1)
	serit.sola = facing_left
	serit.goster(anim, i)
	warn.visible = warn_t > 0 and (warn_t >> 2) & 1 == 0
	warn.position = Vector2(-8, govde.position.y - 26)
