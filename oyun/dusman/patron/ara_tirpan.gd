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

const SWEEP := Rect2(20, -90, 80, 90)    # v5.54: yeni bıçak / kanca erişimine göre (görünür uç ~çapadan 90 px)
const FLIGHT := 64.0
## v5.54: kullanıcının yeni kare animasyonu (assets/v554/patron/tirpan, kutular karelerin alfa sınırından:
## araclar/grafik/v554/patron.py). Kırmızı savurma izi karelerden silindi, oyun kendi izini çizer (_iz).
## Tırpan savurma = Attack / WalkAttack (sweep, walk), üç dişli kanca = Attack3 (shards), öfkede Hasar.
const KARE_KLASOR := "res://assets/v554/patron/tirpan"
## 12.38: karelerin üstüne binen ağırlık (öne yaslanma, çömelme): vurmadan geriye çekilir, vururken öne atılır,
## bitince yaylanarak toparlanır. Sayı: hareketin karesi, listenin sonu tutulur.
const DURUS := {
	"Prepare": [Vector2(0.04, 0.05), Vector2(-0.1, 0.0), Vector2(-0.13, 0.03)],
	"Attack": [Vector2(-0.17, 0.0), Vector2(-0.08, 0.02), Vector2(0.1, 0.07), Vector2(0.11, 0.08), Vector2(0.05, 0.04), Vector2.ZERO],
	"Prepare3": [Vector2(-0.05, 0.03), Vector2(-0.13, 0.07), Vector2(-0.15, 0.08)],
	"Attack3": [Vector2(-0.05, 0.05), Vector2(0.12, 0.0), Vector2(0.12, 0.02), Vector2(0.1, 0.03), Vector2(0.04, 0.02), Vector2.ZERO],
	"WalkAttack": [Vector2(-0.07, 0.0), Vector2(-0.07, 0.0), Vector2(0.09, 0.05), Vector2(0.09, 0.05), Vector2(0.04, 0.02), Vector2.ZERO],
	"Prepare2": [Vector2(-0.04, 0.17)], "Jump": [Vector2(0.1, -0.1)], "Fall": [Vector2(-0.05, -0.07)], "Death": [Vector2(0.0, 0.0)]}

var target_x := 0.0
var mark: ColorRect
var walk_dir := 1.0
var atildi := false
var iz: Line2D    # v5.54: oyunun kendi savurma izi


func _kur() -> void:
	boss_adi = "TIRPAN"
	serit = kare_serit_kur(KARE_KLASOR)
	add_child(serit)
	serit.ara = {"Attack": 1, "WalkAttack": 1}
	hp_taban = 105
	puan = 7000
	govde = Rect2(-58, -100, 140, 100)    # v5.54: yeni, geniş örümcek (görünür 147x100)
	gorunur_kutu = Rect2(-61, -100, 147, 100)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	lock_screen_x = Dunya.VIEW.x - 110.0
	temas = {"walk": [2]}
	iz = Line2D.new()
	iz.width = 5.0
	iz.default_color = Color(1.0, 0.25, 0.2, 0.8)
	iz.begin_cap_mode = Line2D.LINE_CAP_ROUND
	iz.end_cap_mode = Line2D.LINE_CAP_ROUND
	iz.visible = false
	iz.z_index = 1
	var yay := PackedVector2Array()
	for i in 9:    # yay: bıçağın üstten yere inişi (sağa bakan, çapaya göre)
		var a := deg_to_rad(lerpf(-105.0, 10.0, i / 8.0))
		yay.append(Vector2(34.0 + 58.0 * cos(a), -52.0 + 50.0 * sin(a)))
	iz.points = yay
	add_child(iz)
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
			if _tirpan_degdi(2, 4):    # v5.54: bıçak aşağı iner (kare 2-3), sonra uzanır (4)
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
			_play("Prepare3", _haz_hiz(13), false)   # v5.54: kanca kolu geriye çekilir
			t = _warn(36)
			adim = 1
		1:
			t -= 1
			if t <= 0:
				_play("Attack3", 5, false)    # v5.54: üç dişli kanca öne uzanır (kare 1-4)
				atildi = false
				dunya.ses("scythe")
				adim = 2
		2:
			if _kanca_degdi(1, 4):
				var pk = en_yakin_oyuncu()
				if pk:
					pk.vur("ara_tirpan:kanca")
			if anim_i >= 3 and not atildi:
				atildi = true
				dunya.salla(10 / 60.0)
				dunya.ses("punch")
				var n := 5 if phase2() else 4
				var uc := kare_el(Vector2(100, -44))
				for i in n:
					var g = dunya.dogur("grenade", pos + Vector2(-uc.x if facing_left else uc.x, uc.y), 0x02)
					if g:
						var sx := -1.0 if i % 2 == 0 else 1.0
						g.velocity = (Vector2(sx * randf_range(0.6, 2.6), randf_range(-4.8, -3.8))) * 60.0
			if anim_i >= 5:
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


## v5.42: hazırlık animasyonu: kareler oynar.
func _haz_hiz(kare_hizi: int) -> int:
	return kare_hizi


## v5.42: savurma kutusu: pençe / iz karelerinde karenin kendi ölçüsü (eski erişimle kesilir, 12 px pay).
func _savurma_kutusu() -> Rect2:
	return kare_saldiri(SWEEP, 12.0, 18.0)


## Zamanlama eskisiyle aynı (anim_i en az / en çok); kutu kare animasyonunda karenin pençesi.
func _tirpan_degdi(en_az: int, en_cok: int) -> bool:
	if anim_i < en_az or anim_i > en_cok:
		return false
	return kare_vurdu_mu(_savurma_kutusu())


## v5.54: kanca (Attack3) kutusu: dişlerin uzandığı karelerde karenin kendi ölçüsü.
func _kanca_kutusu() -> Rect2:
	return kare_saldiri(SWEEP, 12.0, 6.0)


func _kanca_degdi(en_az: int, en_cok: int) -> bool:
	if anim_i < en_az or anim_i > en_cok:
		return false
	return kare_vurdu_mu(_kanca_kutusu())


func _tirpan_degdi_yuru() -> bool:
	var k := anim_i % 6
	if k < 2 or k > 4:
		return false
	return kare_vurdu_mu(_savurma_kutusu())


func kutu_cizimi() -> Array:
	var l := super.kutu_cizimi()
	var r := _savurma_kutusu()
	l.append([dunya_kutu(r if r.has_area() else SWEEP), Color(1.0, 0.55, 0.1)])
	return l


## v5.54: savurma izi: bıçak aşağı inerken (Attack / WalkAttack kare 2-3) yay görünür, sonra söner.
func _ciz_patron() -> void:
	var l: Array = DURUS.get(anim, [Vector2(0.02 * sin(dunya.frame * 0.06), 0.012 * sin(dunya.frame * 0.12))])
	serit.durus = l[anim_i % l.size() if anim_loop else mini(anim_i, l.size() - 1)]
	super._ciz_patron()
	var k := -1
	if evre == 1 and (anim == "Attack" or anim == "WalkAttack"):
		k = anim_i % 6 if anim == "WalkAttack" else anim_i
	iz.visible = k == 2 or k == 3
	iz.scale.x = -1.0 if facing_left else 1.0
	iz.modulate.a = 1.0 if k == 2 else 0.55


func _end_act() -> void:
	mark.visible = false
	super._end_act()


func _start_death() -> void:
	mark.visible = false
	super._start_death()
