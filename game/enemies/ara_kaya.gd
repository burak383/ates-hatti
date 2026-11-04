## Level 1 mid-boss "Kaya": a hulking mutant soldier (art: CraftPix factory
## boss pack, assets/craftpix/iri, 2x). He jumps down from the cliff and
## fights on the plateau; one attack at a time, each announced by a "!":
##   throw  - winds up (arm back), then throws 2 slime balls at you
##   leap   - crouches, a red mark shows where he will land, then he jumps
##            there and stamps: two shockwaves run along the floor (jump them)
##   charge - shakes with rage, runs at you and punches: back off or dash
## Below half health: one more throw, shorter pauses, mixed order.
extends AraPatron

const HAND := Vector2(68, -50)
const PUNCH := Rect2(16, -64, 60, 32)
const FLIGHT := 56.0

var shots := 0
var thrown := false
var hit_done := false
var target_x := 0.0
var run_dir := 1.0
var mark: ColorRect


func _kur() -> void:
	boss_adi = "KAYA"
	serit = Serit.new("iri", 96, KAT, Vector2(50, 96))
	add_child(serit)
	hp_taban = 60
	score = 5000
	govde = Rect2(-26, -74, 52, 74)
	lock_screen_x = Level.VIEW.x - 70.0
	temas = {"charge": [2, 3]}
	mark = ColorRect.new()
	mark.top_level = true
	mark.color = Color("ff4040")
	mark.size = Vector2(24, 3)
	mark.visible = false
	add_child(mark)


func _sira(phase2: bool) -> Array:
	return ["throw", "leap", "charge"] if not phase2 else ["throw", "leap", "charge", "leap"]


## Comes down from the cliff to the right.
func _giris_basla() -> void:
	pos.y = floor_y - 90
	pos.x = x_max
	air = true
	air_vel = Vector2(-1.2, -2.0)
	facing_left = true


# ---------------------------------------------------------------- attacks --

func _throw() -> void:
	match adim:
		0:
			face_player()
			shots = 3 if phase2() else 2
			_play("Prepare", 8)
			t = _warn(36)
			thrown = false
			adim = 1
		1:
			t -= 1
			if t <= 0:
				_play("Attack3", 4, false)
				thrown = false
				adim = 2
		2:
			if anim_i >= 2 and not thrown:
				thrown = true
				_throw_ball()
			if anim_i >= 5:
				shots -= 1
				if shots > 0:
					t = 18
					adim = 3
				else:
					_end_act()
		3:
			_play("Idle", 8)
			face_player()
			t -= 1
			if t <= 0:
				_play("Prepare", 8)
				t = 14
				adim = 1


func _throw_ball() -> void:
	var from := pos + Vector2(-HAND.x if facing_left else HAND.x, HAND.y)
	var p = closest_player()
	var target: Vector2 = (p.pos + Vector2(0, 4)) if p else from + Vector2(-100 if facing_left else 100, 40)
	var b = level.spawn_enemy("kaya_tasi", from, 0)
	if b:
		b.vel = (target - from).normalized() * 1.9 * Ayar.mermi_carpani()
	level.sound("fire_4")


func _leap() -> void:
	match adim:
		0:
			face_player()
			_play("Prepare", 10)
			t = _warn(34)
			var p = closest_player()
			target_x = clampf(p.pos.x if p else pos.x, x_min, x_max)
			mark.visible = true
			adim = 1
		1:
			mark.global_position = Vector2(target_x - 12, floor_y + 6)
			mark.visible = (t >> 2) & 1 == 0
			t -= 1
			if t <= 0:
				air = true
				air_vel = Vector2((target_x - pos.x) / FLIGHT, -G * FLIGHT / 2.0)
				level.sound("creature_jump")
				adim = 2
		2:
			mark.visible = true
			_air_step()
			_play("Jump" if air_vel.y < 0 else "Fall", 6)
			if not air:
				mark.visible = false
				_landed()
				for dir in [-1, 1]:
					var w = level.spawn_enemy("shockwave", Vector2(pos.x + dir * 24, floor_y), 0 if dir < 0 else 1)
					if w:
						w.speed = 2.6 if phase2() else 2.1
				_play("Attack", 4, false)
				t = 34
				adim = 3
		3:
			t -= 1
			if t <= 0:
				_end_act()


func _charge() -> void:
	match adim:
		0:
			face_player()
			_play("Prepare", 3)
			t = _warn(40)
			adim = 1
		1:
			serit.position.x = 1.0 if (t >> 1) & 1 else -1.0
			t -= 1
			if t <= 0:
				serit.position = Vector2.ZERO
				face_player()
				run_dir = -1.0 if facing_left else 1.0
				_play("Run", 4)
				level.sound("punch")
				t = 160
				adim = 2
		2:
			pos.x += run_dir * (3.3 if phase2() else 2.8)
			var p = closest_player()
			var near: bool = p != null and absf(p.pos.x - pos.x) <= 62.0 and signf(p.pos.x - pos.x) == run_dir
			t -= 1
			if near or pos.x <= x_min or pos.x >= x_max or t <= 0:
				pos.x = clampf(pos.x, x_min, x_max)
				_play("Attack2", 6, false)
				hit_done = false
				adim = 3
		3:
			if anim_i == 3 and not hit_done:
				level.sound("punch")
				hit_done = true
			if anim_i >= 3 and anim_i <= 4 and vurdu_mu(PUNCH):
				var p = closest_player()
				if p:
					p.kill("ara_kaya:yumruk")
			if anim_i >= 5:
				t = 24
				adim = 4
		4:
			_play("Idle", 8)
			t -= 1
			if t <= 0:
				_end_act()


func _end_act() -> void:
	mark.visible = false
	serit.position = Vector2.ZERO
	super._end_act()


func _start_death() -> void:
	mark.visible = false
	serit.position = Vector2.ZERO
	super._start_death()
