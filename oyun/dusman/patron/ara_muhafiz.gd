## Level 3 mid-boss "Ağır Muhafız" (heavy guard, "Q" in level files; v5.31:
## SD drawing with a skeleton animation, assets/v57/patron/muhafiz, 1x). A squat robot behind a tall
## ballistic shield: shots on the shield and the armour bounce off. Its two
## weapons are destroyed one by one (v1.6 rules): the GUN on top of the
## shield (shoot it from the front) and the reactor CORE on its back - get
## behind it. It turns round only slowly, so:
##   leap   - crouches, a red mark shows where it lands: BEHIND you. Run
##            from the shockwaves, then shoot its back before it turns.
##   charge - hunkers behind the shield and charges across the floor:
##            dash (C / LB) through it; it ends up with its back to you.
##   fire   - raises the shield gun and fires a burst (only while the gun
##            is left).
## Both destroyed: it falls apart and the way is open.
extends PatronTemel

## v5.31: yeni çizimde ayağa göre kutular (KAT = 1; kare 200x200, çapa 100,199)
const KALKAN := Rect2(-2, -113, 40, 76)        # ön zırh: mermi sektirir
const TOP_KUTU := Rect2(34, -95, 61, 58)       # öndeki toplar
const CEKIRDEK := Rect2(-66, -95, 52, 36)      # sırttaki turuncu çekirdek; arkadan gelen mermi sırtın kenarında durur, kutu oradan başlar
const TOP_SERIT := Rect2(134, 104, 61, 58)     # the same, in the 200x200 frame
const CEK_SERIT := Rect2(38, 104, 36, 36)
const TOP_HP := 18          # v3.7: was 10 (fell in 6 s)
const CEKIRDEK_HP := 28     # v3.7: was 16
const KLASOR := "res://assets/v57/patron/muhafiz"
const FLIGHT := 50.0

# (temelde) var parcalar: Array = []
var p_top: PatronParcasi
var p_cek: PatronParcasi
var donus := 0
var mark: ColorRect
var target_x := 0.0
var shots := 0
var run_dir := 1.0
var run_from := 0.0


func _kur() -> void:
	boss_adi = "AĞIR MUHAFIZ"
	serit = IskeletSerit.olustur(KLASOR, 200, 1.0, Vector2(100, 199))
	add_child(serit)
	puan = 6000
	govde = Rect2(-62, -121, 124, 121)
	gorunur_kutu = Rect2(-58, -119, 116, 116)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (Opus: denetimin 149 px eni öndeki saydam pikselleri de sayıyordu, oyunda ~30 px taşıyordu)
	lock_screen_x = Dunya.VIEW.x - 120.0
	geri_sicra = 0.0
	temas = {"hucum": [2]}
	var k := float(Ayar.d("patron_can"))
	p_top = PatronParcasi.new("TOP", maxi(3, roundi(TOP_HP * k)))
	p_cek = PatronParcasi.new("ÇEKİRDEK", maxi(4, roundi(CEKIRDEK_HP * k)))
	parcalar = [p_top, p_cek]
	for pp in parcalar:
		pp.kur(self)
	mark = ColorRect.new()
	mark.top_level = true
	mark.color = Color("ff4040")
	mark.size = Vector2(40, 3)
	mark.visible = false
	add_child(mark)


func kur() -> void:
	_eski_kur()
	super.kur()
	max_hp = p_top.max_hp + p_cek.max_hp
	hp = max_hp


func _sira(phase2: bool) -> Array:
	var q := ["ates", "sicra", "hucum"] if not phase2 else ["ates", "hucum", "sicra", "ates"]
	return q.filter(func(a): return a != "ates" or p_top.canli())


## Turns round only after the player has been behind it for a while.
func face_player() -> void:
	var p = en_yakin_oyuncu()
	if p == null:
		return
	var want_left: bool = op(p).x < pos.x
	if want_left == facing_left:
		donus = 0
		return
	donus += 1
	if donus >= (52 if phase2() else 72):
		facing_left = want_left
		donus = 0
		dunya.ses("slam")


func _next_act() -> void:
	super._next_act()
	if act == "ates" and not p_top.canli():
		act = "hucum"


# ---------------------------------------------------------------- attacks --

## Üst namlunun ucu, çizimle birlikte döner.
func _agiz() -> Vector2:
	var v := Vector2(194, 115)
	if serit is IskeletSerit:
		v = serit.yuzey_nokta(v)
	return dunya_kutu(Rect2(v - serit.capa, Vector2(2, 2))).position


func _ates() -> void:
	match adim:
		0:
			_play("Ates", 9999, false)
			anim_i = 1
			shots = 3 if not phase2() else 4
			t = _warn(30)
			adim = 1
		1:
			t -= 1
			if t <= 0:
				adim = 2
				t = 0
		2:
			t -= 1
			anim_i = 0 if t > 8 else 1
			if t <= 0:
				if shots <= 0 or not p_top.canli():
					_end_act()
					return
				var m := _agiz()
				nisanla_ates(m, 2)
				if serit is IskeletSerit:
					serit.tekme()        # her atışta gövde ve namlu geri teper
				dunya.yonlu_ses("turret",global_position.x)
				shots -= 1
				t = 12


func _sicra() -> void:
	match adim:
		0:
			_play("Prepare", 9999, false)
			var p = en_yakin_oyuncu()
			var px: float = op(p).x if p else pos.x
			# lands on the far side of the player
			var dir := signf(px - pos.x) if absf(px - pos.x) > 4 else (-1.0 if facing_left else 1.0)
			target_x = clampf(px + dir * 90.0, x_min, x_max)
			if absf(target_x - pos.x) < 60:
				target_x = clampf(pos.x - dir * 120.0, x_min, x_max)
			mark.visible = true
			t = _warn(34)
			adim = 1
		1:
			mark.global_position = Vector2(target_x - 20, floor_y + 6)
			mark.visible = Erisim.bit(t, 2) == 0
			t -= 1
			if t <= 0:
				air = true
				air_vel = Vector2((target_x - pos.x) / FLIGHT, -G * FLIGHT / 2.0)
				dunya.ses("dash")
				adim = 2
		2:
			mark.visible = true
			_air_step()
			_play("Jump", 9999, false)
			if not air:
				mark.visible = false
				_landed()
				dunya.salla(10 / 60.0)
				for dir in [-1, 1]:
					var w = dunya.dogur("shockwave", Vector2(pos.x + dir * 50, floor_y), 0 if dir < 0 else 1)
					if w:
						w.hiz = 2.5 if phase2() else 2.0
				t = 24
				adim = 3
		3:
			_play("Prepare", 9999, false)
			t -= 1
			if t <= 0:
				_end_act()


func _hucum() -> void:
	match adim:
		0:
			_play("Prepare", 9999, false)
			t = _warn(40)
			adim = 1
		1:
			serit.position.x = 1.0 if (t >> 1) & 1 else -1.0
			t -= 1
			if t <= 0:
				serit.position.x = 0
				run_dir = -1.0 if facing_left else 1.0
				run_from = pos.x
				dunya.ses("cannon")
				adim = 2
		2:
			_play("Walk", 3)
			pos.x += run_dir * (3.6 if phase2() else 3.0)
			if Engine.get_physics_frames() % 6 == 0:
				dunya.salla(3 / 60.0)
			if pos.x <= x_min or pos.x >= x_max or absf(pos.x - run_from) > 200:
				pos.x = clampf(pos.x, x_min, x_max)
				dunya.salla(8 / 60.0)
				dunya.ses("punch")
				t = 26
				adim = 3
		3:
			_play("Idle", 8)
			t -= 1
			if t <= 0:
				_end_act()


# ------------------------------------------------------------------ hits --

func vur(miktar: int, b = null) -> bool:
	if olu or evre == 2:
		return false
	var h: PatronParcasi = null
	if p_top.canli() and dunya_kutu(TOP_KUTU).has_point(b.global_position):
		h = p_top
	elif p_cek.canli() and dunya_kutu(CEKIRDEK).has_point(b.global_position):
		h = p_cek
	elif not dunya_kutu(KALKAN).has_point(b.global_position) and not _vurus_govde().has_point(b.global_position):
		return false
	if h == null or evre != 1:
		Isabet.sekme(dunya)
		return true
	dunya.ses("part_hit")
	if h.vur(1):
		_parca_patladi(h)
	hp = p_top.hp + p_cek.hp
	return true


func _parca_patladi(pp: PatronParcasi) -> void:
	dunya.donma(4, "parca_yikim")    # v5.35: 4 karelik donma
	dunya.puan_ekle(2500)
	dunya.salla(10 / 60.0)
	dunya.ses("big_explosion")
	var m := ("t" if not p_top.canli() else "") + ("c" if not p_cek.canli() else "")
	serit.klasor = KLASOR + "/hasar_" + m
	serit.anim = ""
	hp = p_top.hp + p_cek.hp
	if hp <= 0:
		_start_death()
		return
	dunya.hud.not_goster("%s PATLADI!" % pp.ad)
	if pp == p_top and act == "ates":
		_end_act()


## Test pilot: the weapon worth shooting at now (world position).
func kutu_cizimi() -> Array:
	var l := super.kutu_cizimi()
	l.append([dunya_kutu(KALKAN), Color(0.5, 0.6, 1.0)])
	if p_top.canli():
		l.append([dunya_kutu(TOP_KUTU), Color(1.0, 0.2, 0.2)])
	if p_cek.canli():
		l.append([dunya_kutu(CEKIRDEK), Color(1.0, 0.2, 0.2)])
	return l


func nokta_cizimi() -> Array:
	return [_agiz()]


func hedef_nokta() -> Vector2:
	var p = en_yakin_oyuncu()
	var facing_p: bool = p != null and (op(p).x < pos.x) == facing_left
	if p_top.canli() and facing_p:
		return dunya_kutu(TOP_KUTU).get_center()
	if p_cek.canli():
		return dunya_kutu(CEKIRDEK).get_center()
	return dunya_kutu(TOP_KUTU).get_center()


## Test pilot: the core is shot level from a jump.
func hedef_zipla() -> bool:
	var p = en_yakin_oyuncu()
	var facing_p: bool = p != null and (op(p).x < pos.x) == facing_left
	return p_cek.canli() and not (p_top.canli() and facing_p)


func _start_death() -> void:
	mark.visible = false
	super._start_death()


func _ciz_patron() -> void:
	super._ciz_patron()
	var g := dunya_kutu(TOP_KUTU)
	p_top.position = g.get_center() - pos
	if not p_top.canli():
		p_top.position.x -= -20.0 if facing_left else 20.0      # HD gövdede kalan kesik uç
	p_cek.position = dunya_kutu(CEKIRDEK).get_center() - pos
	p_cek.position.x -= 11.0 if facing_left else -11.0      # duman ve alev çekirdeğin ortasından
	for pp in parcalar:
		pp.tick(dunya, pos)
	p_top.parlat_serit(serit, TOP_SERIT)
	p_cek.parlat_serit(serit, CEK_SERIT)
