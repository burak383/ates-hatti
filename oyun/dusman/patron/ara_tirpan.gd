## Level 2 mid-boss "Tırpan": a crystal spider robot with scythe arms (v5.31:
## SD drawing with a skeleton animation, assets/v57/patron/tirpan, 1x). It drops into
## the assembly hall; one attack at a time, each announced by a "!" and a pose:
##   sweep  - raises the big scythe over its back, then sweeps the floor in
##            front of it (about 100 px): keep away or dash through
##   leap   - crouches, a red mark shows the landing spot on the other side,
##            jumps over and stamps: two shockwaves (jump them)
##   shards - lifts both arms and slams the floor: crystal shards fly up and
##            rain down around the hall
## Below half health it also walks at you swinging (walk), pauses get shorter
## and the order is mixed.
extends PatronTemel

const SWEEP := Rect2(20, -78, 64, 76)    # v5.31: yeni kolun erişimine göre
const FLIGHT := 64.0
## v5.42: true -> eski iskeletli çizim (assets/v57/patron/tirpan); false -> kullanıcının kare animasyonu
## (assets/v542/patron/tirpan, kutular karelerin alfa sınırından: araclar/grafik/v542/ara_patron.py).
const ESKI_ISKELET := false
const KARE_KLASOR := "res://assets/v542/patron/tirpan"

var target_x := 0.0
var mark: ColorRect
var walk_dir := 1.0


func _kur() -> void:
	boss_adi = "TIRPAN"
	serit = null if ESKI_ISKELET else kare_serit_kur(KARE_KLASOR)
	if serit == null:
		kare_kutu = {}
		serit = IskeletSerit.olustur("res://assets/v57/patron/tirpan", 144, 1.0, Vector2(72, 143))
	add_child(serit)
	hp_taban = 80
	puan = 7000
	govde = Rect2(-46, -126, 92, 126)
	gorunur_kutu = Rect2(-42, -123, 84, 120)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	lock_screen_x = Dunya.VIEW.x - 110.0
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
			_play("Prepare", _haz_hiz(13), false)   # scythe arm raised
			t = _warn(40)
			adim = 1
		1:
			t -= 1
			if t <= 0:
				_play("Attack", 4, false)
				anim_i = 1
				anim_t = 0
				dunya.ses("scythe")
				adim = 2
		2:
			if _tirpan_degdi(1, 3):
				var p = en_yakin_oyuncu()
				if p:
					p.vur("ara_tirpan:tirpan")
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
			_play("Prepare2", 9999, false)    # crouch
			t = _warn(34)
			var mid := (x_min + x_max) / 2.0
			target_x = x_min + 10.0 if pos.x > mid else x_max - 10.0
			mark.visible = true
			adim = 1
		1:
			mark.global_position = Vector2(target_x - 20, floor_y + 6)
			mark.visible = Erisim.bit(t, 2) == 0
			t -= 1
			if t <= 0:
				air = true
				air_vel = Vector2((target_x - pos.x) / FLIGHT, -G * FLIGHT / 2.0)
				facing_left = target_x < pos.x
				dunya.ses("dash")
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
					var w = dunya.dogur("shockwave", Vector2(pos.x + dir * 50, floor_y), 0 if dir < 0 else 1)
					if w:
						w.hiz = 2.6 if phase2() else 2.1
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
			_play("Prepare3", _haz_hiz(13), false)   # both arms up
			t = _warn(36)
			adim = 1
		1:
			t -= 1
			if t <= 0:
				_play("Attack3", 4, false)
				anim_i = 3
				anim_t = 0
				adim = 2
		2:
			if anim_i >= 4:
				dunya.salla(10 / 60.0)
				dunya.ses("punch")
				var n := 5 if phase2() else 4
				for i in n:
					var g = dunya.dogur("grenade", pos + Vector2(0, -60), 0x02)
					if g:
						var sx := -1.0 if i % 2 == 0 else 1.0
						g.velocity = (Vector2(sx * randf_range(0.6, 2.6), randf_range(-4.8, -3.8))) * 60.0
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
			_play("Prepare", _haz_hiz(10), false)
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
				dunya.ses("scythe")
			if _tirpan_degdi_yuru():
				var p = en_yakin_oyuncu()
				if p:
					p.vur("ara_tirpan:yuru")
			t -= 1
			if t <= 0 or pos.x <= x_min or pos.x >= x_max:
				t = 20
				adim = 3
		3:
			_play("Idle", 8)
			t -= 1
			if t <= 0:
				_end_act()


## v5.42: hazırlık animasyonu: iskeletli çizimde poz tutulur (9999), karede kareler oynar.
func _haz_hiz(kare_hizi: int) -> int:
	return 9999 if kare_kutu.is_empty() else kare_hizi


## v5.42: savurma kutusu: kare animasyonunda pençe / iz karelerinde karenin kendi ölçüsü
## (eski erişimle kesilir, 12 px pay), değilse eski sabit kutu.
func _savurma_kutusu() -> Rect2:
	if kare_kutu.is_empty():
		return SWEEP
	return kare_saldiri(SWEEP, 12.0, 18.0)


## Zamanlama eskisiyle aynı (anim_i en az / en çok); kutu kare animasyonunda karenin pençesi.
func _tirpan_degdi(en_az: int, en_cok: int) -> bool:
	if anim_i < en_az or anim_i > en_cok:
		return false
	if kare_kutu.is_empty():
		return vurdu_mu(SWEEP)
	return kare_vurdu_mu(_savurma_kutusu())


func _tirpan_degdi_yuru() -> bool:
	var k := anim_i % 6
	if k < 1 or k > 3:
		return false
	if kare_kutu.is_empty():
		return vurdu_mu(SWEEP)
	return kare_vurdu_mu(_savurma_kutusu())


func kutu_cizimi() -> Array:
	var l := super.kutu_cizimi()
	var r := _savurma_kutusu()
	l.append([dunya_kutu(r if r.has_area() else SWEEP), Color(1.0, 0.55, 0.1)])
	return l


func _end_act() -> void:
	mark.visible = false
	super._end_act()


func _start_death() -> void:
	mark.visible = false
	super._start_death()
