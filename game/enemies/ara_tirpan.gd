## Level 2 mid-boss "Tırpan": a crystal spider robot with scythe arms (art:
## CraftPix factory boss pack, assets/craftpix/orumcek, 2x). It drops into
## the assembly hall; one attack at a time, each announced by a "!" and a pose:
##   sweep  - raises the big scythe over its back, then sweeps the floor in
##            front of it (about 100 px): keep away or dash through
##   leap   - crouches, a red mark shows the landing spot on the other side,
##            jumps over and stamps: two shockwaves (jump them)
##   shards - lifts both arms and slams the floor: crystal shards fly up and
##            rain down around the hall
## Below half health it also walks at you swinging (walk), pauses get shorter
## and the order is mixed.
extends AraPatron

const SWEEP := Rect2(34, -66, 74, 64)
const FLIGHT := 64.0

var target_x := 0.0
var mark: ColorRect
var walk_dir := 1.0


func _kur() -> void:
	boss_adi = "TIRPAN"
	serit = Serit.new("orumcek", 96, KAT, Vector2(37, 96))
	add_child(serit)
	hp_taban = 80
	score = 7000
	govde = Rect2(-58, -122, 116, 122)
	lock_screen_x = Level.VIEW.x - 110.0
	temas = {"walk": [2]}
	mark = ColorRect.new()
	mark.top_level = true
	mark.color = Color("ff4040")
	mark.size = Vector2(40, 3)
	mark.visible = false
	add_child(mark)


func _sira(phase2: bool) -> Array:
	return ["sweep", "leap", "shards"] if not phase2 else ["sweep", "leap", "shards", "walk"]


# ---------------------------------------------------------------- attacks --

func _sweep() -> void:
	match adim:
		0:
			face_player()
			_play("Attack", 9999, false)   # frame 0: scythe raised over the back
			t = _warn(40)
			adim = 1
		1:
			t -= 1
			if t <= 0:
				anim_i = 1
				anim_t = 0
				anim_speed = 4
				level.sound("scythe")
				adim = 2
		2:
			if anim_i >= 1 and anim_i <= 3 and vurdu_mu(SWEEP):
				var p = closest_player()
				if p:
					p.kill("ara_tirpan:tirpan")
			if anim_i >= 5:
				t = 26
				adim = 3
		3:
			t -= 1
			if t <= 0:
				_end_act()


func _leap() -> void:
	match adim:
		0:
			face_player()
			_play("Jump", 9999, false)    # crouch
			t = _warn(34)
			var mid := (x_min + x_max) / 2.0
			target_x = x_min + 10.0 if pos.x > mid else x_max - 10.0
			mark.visible = true
			adim = 1
		1:
			mark.global_position = Vector2(target_x - 20, floor_y + 6)
			mark.visible = (t >> 2) & 1 == 0
			t -= 1
			if t <= 0:
				air = true
				air_vel = Vector2((target_x - pos.x) / FLIGHT, -G * FLIGHT / 2.0)
				facing_left = target_x < pos.x
				level.sound("dash")
				adim = 2
		2:
			mark.visible = true
			_air_step()
			if air_vel.y < 0:
				_play("Jump", 5, false)
				anim_i = maxi(anim_i, 2)
			else:
				_play("Fall", 6, false)
			if not air:
				mark.visible = false
				_landed()
				for dir in [-1, 1]:
					var w = level.spawn_enemy("shockwave", Vector2(pos.x + dir * 50, floor_y), 0 if dir < 0 else 1)
					if w:
						w.speed = 2.6 if phase2() else 2.1
				t = 30
				adim = 3
		3:
			_play("Idle", 8)
			t -= 1
			if t <= 0:
				face_player()
				_end_act()


func _shards() -> void:
	match adim:
		0:
			face_player()
			_play("Attack3", 9999, false)
			anim_i = 2                       # both arms up
			t = _warn(36)
			adim = 1
		1:
			t -= 1
			if t <= 0:
				anim_i = 3
				anim_t = 0
				anim_speed = 4
				adim = 2
		2:
			if anim_i >= 4:
				level.shake = 10
				level.sound("punch")
				var n := 5 if phase2() else 4
				for i in n:
					var g = level.spawn_enemy("grenade", pos + Vector2(0, -60), 0x02)
					if g:
						var sx := -1.0 if i % 2 == 0 else 1.0
						g.vel = Vector2(sx * randf_range(0.6, 2.6), randf_range(-4.8, -3.8))
				t = 40
				adim = 3
		3:
			t -= 1
			if t <= 0:
				_end_act()


func _walk() -> void:
	match adim:
		0:
			face_player()
			_play("Attack", 9999, false)
			t = _warn(30)
			adim = 1
		1:
			t -= 1
			if t <= 0:
				walk_dir = -1.0 if facing_left else 1.0
				_play("WalkAttack", 5)
				t = 110
				adim = 2
		2:
			pos.x = clampf(pos.x + walk_dir * 1.1, x_min, x_max)
			if anim_i % 6 == 1 and anim_t == 0:
				level.sound("scythe")
			if anim_i % 6 >= 1 and anim_i % 6 <= 3 and vurdu_mu(SWEEP):
				var p = closest_player()
				if p:
					p.kill("ara_tirpan:yuru")
			t -= 1
			if t <= 0 or pos.x <= x_min or pos.x >= x_max:
				t = 20
				adim = 3
		3:
			_play("Idle", 8)
			t -= 1
			if t <= 0:
				_end_act()


func _end_act() -> void:
	mark.visible = false
	super._end_act()


func _start_death() -> void:
	mark.visible = false
	super._start_death()
