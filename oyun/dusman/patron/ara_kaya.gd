## Level 1 mid-boss "Kaya": a hulking mutant soldier (v5.31: SD drawing with a
## skeleton animation, assets/v57/patron/kaya, 1x). He jumps down from the cliff and
## fights on the plateau; one attack at a time, each announced by a "!":
##   throw  - winds up (arm back), then throws 2 slime balls at you
##   leap   - crouches, a red mark shows where he will land, then he jumps
##            there and stamps: two shockwaves run along the floor (jump them)
##   charge - shakes with rage, runs at you and punches: back off or dash
## Below half health: one more throw, shorter pauses, mixed order.
extends PatronTemel

## v5.31: yeni çizimde yumruk önde; elin ve yumruğun ayağa göre yeri (KAT = 1)
const HAND := Vector2(0, -80)    # v5.54: fırlatmada eller tepede (Attack3 karesi "e" verir)
const PUNCH := Rect2(16, -70, 56, 40)
const FLIGHT := 56.0
## v5.54: kullanıcının yeni kare animasyonu (assets/v554/patron/kaya, kutular karelerin alfa sınırından:
## araclar/grafik/v554/patron.py). Fırlatma = eller tepede (Attack3), sıçrama inişi = iki el yere (Attack),
## yumruk = Attack2 (uzanma kare 3-4), öfke evresinde (< %30) Idle yerine Hasar (kükreme) oynar.
const KARE_KLASOR := "res://assets/v554/patron/kaya"

var shots := 0
var thrown := false
var hit_done := false
var target_x := 0.0
var run_dir := 1.0
var mark: ColorRect
## v5.54: vurulma kaplaması (serit karesinin kopyası, toplamalı beyaz) ve kalıcı hasar tonu
const VURUS_GOLGE := preload("res://oyun/dusman/patron/kaya_vurus.gdshader")
var vurus: Sprite2D


func _kur() -> void:
	boss_adi = "KAYA"
	serit = kare_serit_kur(KARE_KLASOR)
	add_child(serit)
	hp_taban = 60
	puan = 5000
	govde = Rect2(-38, -80, 86, 80)    # v5.54: yeni çömelik dev (görünür 91x80)
	gorunur_kutu = Rect2(-40, -80, 92, 80)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	lock_screen_x = Dunya.VIEW.x - 70.0
	temas = {"charge": [2, 3]}
	mark = ColorRect.new()
	mark.top_level = true
	mark.color = Color("ff4040")
	mark.size = Vector2(24, 3)
	mark.visible = false
	add_child(mark)
	vurus = Sprite2D.new()
	vurus.centered = false
	vurus.visible = false
	var vm := ShaderMaterial.new()
	vm.shader = VURUS_GOLGE
	vurus.material = vm
	serit.add_child(vurus)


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
	var el := _el()    # v5.36: atış noktası elle birlikte gider (v5.42: karedeki yumruk)
	var from := pos + Vector2(-el.x if facing_left else el.x, el.y)
	var p = en_yakin_oyuncu()
	var target: Vector2 = (op(p) + Vector2(0, 4)) if p else from + Vector2(-100 if facing_left else 100, 40)
	var b = dunya.dogur("kaya_tasi", from, 0)
	if b:
		b.velocity = ((target - from).normalized() * 1.9 * Ayar.mermi_carpani()) * 60.0
	dunya.ses("fire_4")


func _leap() -> void:
	match adim:
		0:
			face_player()
			_play("Prepare", 10)
			t = _warn(34)
			var p = en_yakin_oyuncu()
			target_x = clampf(op(p).x if p else pos.x, x_min, x_max)
			mark.visible = true
			adim = 1
		1:
			mark.global_position = Vector2(target_x - 12, floor_y + 6)
			mark.visible = Erisim.bit(t, 2) == 0
			t -= 1
			if t <= 0:
				air = true
				air_vel = Vector2((target_x - pos.x) / FLIGHT, -G * FLIGHT / 2.0)
				dunya.ses("creature_jump")
				adim = 2
		2:
			mark.visible = true
			_air_step()
			_play("Jump" if air_vel.y < 0 else "Fall", 6)
			if not air:
				mark.visible = false
				_landed()
				_play("Attack", 4, false)
				hit_done = false
				t = 34
				adim = 3
		3:
			# v5.54: şok dalgaları iki elin yere indiği karede (Attack kare 1) çıkar
			if not hit_done and anim_i >= 1:
				hit_done = true
				dunya.salla(5 / 60.0)
				dunya.ses("punch")
				for dir in [-1, 1]:
					var w = dunya.dogur("shockwave", Vector2(pos.x + dir * 24, floor_y), 0 if dir < 0 else 1)
					if w:
						w.hiz = 2.6 if phase2() else 2.1
			t -= 1
			if t <= 0:
				_end_act()


func _charge() -> void:
	match adim:
		0:
			face_player()
			_play("Prepare2", 8, false)    # v5.54: yumruk geride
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
				dunya.ses("punch")
				t = 160
				adim = 2
		2:
			pos.x += run_dir * (3.3 if phase2() else 2.8)
			var p = en_yakin_oyuncu()
			var near: bool = p != null and absf(op(p).x - pos.x) <= 62.0 and signf(op(p).x - pos.x) == run_dir
			t -= 1
			if near or pos.x <= x_min or pos.x >= x_max or t <= 0:
				pos.x = clampf(pos.x, x_min, x_max)
				_play("Attack2", 6, false)
				hit_done = false
				adim = 3
		3:
			if anim_i == 3 and not hit_done:
				dunya.ses("punch")
				hit_done = true
			if _yumruk_degdi():
				var p = en_yakin_oyuncu()
				if p:
					p.vur("ara_kaya:yumruk")
			if anim_i >= 5:
				t = 24
				adim = 4
		4:
			_play("Idle", 8)
			t -= 1
			if t <= 0:
				_end_act()


## v5.42: el noktası: karedeki yumruk.
func _el() -> Vector2:
	return kare_el(HAND)


## v5.42: yumruk kutusu: kare animasyonunda kolun uzandığı karelerde karenin kendi ölçüsü.
## v5.54: yeni yumruk görünür olarak çapadan ~61 px uzanır (eski +24 uzatma kaldırıldı, 6 px pay kaldı):
## kutu yumruğun gördüğü yere denk gelir; kosu "near" mesafesi (62 px) yumruk menziliyle aynı.
func _yumruk_kutusu() -> Rect2:
	if anim_i < 3 or anim_i > 4:    # zamanlama eskisiyle aynı: kare 3-4
		return Rect2()
	return kare_saldiri(PUNCH, 12.0, 6.0)


func _yumruk_degdi() -> bool:
	var r := _yumruk_kutusu()
	return r.has_area() and vurdu_mu(r)


func kutu_cizimi() -> Array:
	var l := super.kutu_cizimi()
	l.append([dunya_kutu(_yumruk_kutusu() if _yumruk_kutusu().has_area() else PUNCH), Color(1.0, 0.55, 0.1)])
	return l


func nokta_cizimi() -> Array:
	var el := _el()
	return [pos + Vector2(-el.x if facing_left else el.x, el.y)]


func _end_act() -> void:
	mark.visible = false
	serit.position = Vector2.ZERO
	super._end_act()


func _start_death() -> void:
	mark.visible = false
	serit.position = Vector2.ZERO
	super._start_death()


## v5.54: kaynak sayfada gerçek "hasar" satırı yok ("ofke" = kükreme), bu yüzden
##  - vurulunca kısa (3 kare, Isabet.PARLA_ARA ile sınırlı) toplamalı beyaz kaplama;
##    EKRAN FLAŞLARI kademesiyle ölçeklenir, Erisim.sakin() iken hiç çizilmez,
##  - can %50 altında kalıcı (yanıp sönmeyen) kızgın kaya tonu, %30 altında daha güçlü
##    (öfke evresinde Idle yerine zaten Hasar kükremesi oynar).
var _vurus_kalan := 0


func _ciz() -> void:
	_vurus_kalan = _parla    # PatronTemel._ciz bu karede _parla'yı azaltır; çizilen kalan kare bu
	super._ciz()


func _ciz_patron() -> void:
	super._ciz_patron()
	if serit == null:
		return
	var ton := 0.0
	if evre == 1 and hp > 0:
		if ofke_evresi():
			ton = 0.55
		elif hp * 2 <= max_hp:
			ton = 0.3
	serit.self_modulate = Color.WHITE.lerp(Color(1.3, 0.72, 0.6), ton)
	var kg := 0.0 if Erisim.sakin() else Isabet.kaplama_gucu(_vurus_kalan) * 0.45
	if kg <= 0.0 or evre != 1 or not serit.visible or serit.texture == null:
		vurus.visible = false
		return
	vurus.texture = serit.texture
	vurus.hframes = serit.hframes
	vurus.vframes = serit.vframes
	vurus.frame = serit.frame
	vurus.flip_h = serit.flip_h
	vurus.offset = serit.offset
	vurus.modulate = Color(kg, kg, kg)
	vurus.visible = true
