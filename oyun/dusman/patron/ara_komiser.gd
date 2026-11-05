## Level 4 mid-boss "Demir Komiser" ("P" in level files, v1.9): the robot
## cop of the "Cyberpunk City 2" pack, twice as big (strips by
## araclar/grafik/komiser.py). He jumps down onto the roof and fights; one
## attack at a time, each announced by a "!":
##   ates  - raises the rifle and fires a burst at you (while the rifle is left)
##   kos   - stamps, then runs across the roof: get up on the catwalk or
##           dash (C / LB) through him
##   sicra - leaps over to your side; shockwaves run from where he lands
##   siren - the siren drone above his shoulder wails and two Reaperbots come
##           to help (while the drone is left)
## His two weapons are destroyed one by one (v1.6 rules): the TÜFEK (rifle,
## shoot it from the front) and the SİREN, a small drone hovering over his
## shoulder (shoot up at it, or from the catwalk). Both destroyed: he falls
## apart and the way is open.
extends PatronTemel

const KLASOR := "res://assets/neon/komiser"
const CAPA := Vector2(31, 63)
## the rifle in the 64x64 frame: lowered (Idle) or held forward
const TUFEK_ASAGI := Rect2(5, 40, 14, 23)
const TUFEK_ILERI := Rect2(38, 21, 22, 19)
const NAMLU := Vector2(56, 29)
const TUFEK_HP := 14
const SIREN_HP := 10
const FLIGHT := 52.0

# (temelde) var parcalar: Array = []
var p_tufek: PatronParcasi
var p_siren: PatronParcasi
var siren: Sprite2D
var siren_yer := Vector2.ZERO   # the siren drone (world position)
var tepe := {}            # strip -> helmet tops (komiser.json)
var mark: ColorRect
var target_x := 0.0
var shots := 0
var run_dir := 1.0
var run_from := 0.0


func _kur() -> void:
	boss_adi = "DEMİR KOMİSER"
	serit = Serit.new(KLASOR, 64, KAT, CAPA)
	add_child(serit)
	puan = 6000
	govde = Rect2(-30, -108, 56, 108)
	lock_screen_x = Dunya.VIEW.x - 120.0
	geri_sicra = 60.0
	temas = {"kos": [2]}
	var d = JSON.parse_string(FileAccess.get_file_as_string(KLASOR + "/komiser.json"))
	tepe = d if d is Dictionary else {}
	var k := float(Ayar.d("patron_can"))
	p_tufek = PatronParcasi.new("TÜFEK", maxi(4, roundi(TUFEK_HP * k)))
	p_siren = PatronParcasi.new("SİREN", maxi(3, roundi(SIREN_HP * k)))
	parcalar = [p_tufek, p_siren]
	for pp in parcalar:
		pp.kur(self)
	siren = Sprites.make_sprite()
	add_child(siren)
	mark = ColorRect.new()
	mark.top_level = true
	mark.color = Color("ff4040")
	mark.size = Vector2(40, 3)
	mark.visible = false
	add_child(mark)


func kur() -> void:
	_eski_kur()
	super.kur()
	max_hp = p_tufek.max_hp + p_siren.max_hp
	hp = max_hp


func _sira(phase2: bool) -> Array:
	var q := ["ates", "kos", "sicra", "siren"] if not phase2 else ["ates", "sicra", "kos", "ates", "siren"]
	return q.filter(_var_mi)


func _var_mi(a: String) -> bool:
	if a == "ates":
		return p_tufek.canli()
	if a == "siren":
		return p_siren.canli() and _dron_sayisi() < 2
	return true


func _dron_sayisi() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("dusman"):
		if e.tur == "drone" and not e.olu and not e.is_queued_for_deletion():
			n += 1
	return n


func _next_act() -> void:
	super._next_act()
	if not _var_mi(act):
		act = "sicra" if act == "siren" else "kos"


# ---------------------------------------------------------------- frames --

## Point of the (right-facing) 64x64 frame -> relative to the feet, facing.
func _yer(f: Vector2) -> Vector2:
	var r := (f - CAPA) * KAT
	return Vector2(-r.x if facing_left else r.x, r.y)


## Box of the frame -> box relative to the feet (for facing right).
func _kutu(f: Rect2) -> Rect2:
	return Rect2((f.position - CAPA) * KAT, f.size * KAT)


func _tufek_kare() -> Rect2:
	return TUFEK_ASAGI if anim == "Idle" else TUFEK_ILERI


func _tepe() -> Vector2:
	var list: Array = tepe.get(anim, [])
	if list.is_empty():
		return Vector2(33, 9)
	var i := anim_i if anim_loop else mini(anim_i, list.size() - 1)
	var a: Array = list[posmod(i, list.size())]
	return Vector2(a[0], a[1])


## The siren drone, in the world.
func _siren_kutu() -> Rect2:
	return Rect2(siren_yer - Vector2(15, 11), Vector2(30, 22))


## Where the siren drone wants to hover: above his front shoulder, bobbing.
func _siren_hedef() -> Vector2:
	var front := -1.0 if facing_left else 1.0
	return pos + Vector2(front * 24.0, -132.0 + sin(dunya.frame * 0.07) * 5.0)


# ---------------------------------------------------------------- attacks --

func _ates() -> void:
	match adim:
		0:
			face_player()
			_play("Aim", 9999, false)
			shots = 3 if not phase2() else 5
			t = _warn(30)
			adim = 1
		1:
			t -= 1
			if t <= 0:
				adim = 2
				t = 0
		2:
			t -= 1
			serit.position.x = (-1.0 if not facing_left else 1.0) if t > 6 else 0.0
			if t <= 0:
				if shots <= 0 or not p_tufek.canli():
					serit.position.x = 0
					_end_act()
					return
				nisanla_ates(pos + _yer(NAMLU), 2)
				dunya.ses("turret")
				shots -= 1
				t = 11


func _kos() -> void:
	match adim:
		0:
			face_player()
			_play("Run", 9999, false)
			t = _warn(36)
			adim = 1
		1:
			serit.position.x = 1.0 if (t >> 1) & 1 else -1.0
			if t % 9 == 0:
				dunya.salla(2 / 60.0)
				dunya.ses("slam")
			t -= 1
			if t <= 0:
				serit.position.x = 0
				run_dir = -1.0 if facing_left else 1.0
				run_from = pos.x
				dunya.ses("dash")
				adim = 2
		2:
			_play("Run", 3)
			pos.x += run_dir * (3.6 if phase2() else 3.0)
			if pos.x <= x_min or pos.x >= x_max or absf(pos.x - run_from) > 230:
				pos.x = clampf(pos.x, x_min, x_max)
				dunya.salla(6 / 60.0)
				dunya.ses("punch")
				t = 24
				adim = 3
		3:
			_play("Idle", 8)
			t -= 1
			if t <= 0:
				_end_act()


func _sicra() -> void:
	match adim:
		0:
			face_player()
			_play("Jump", 9999, false)
			var p = en_yakin_oyuncu()
			var px: float = op(p).x if p else pos.x
			var dir := signf(px - pos.x) if absf(px - pos.x) > 4 else (-1.0 if facing_left else 1.0)
			target_x = clampf(px + dir * 70.0, x_min, x_max)
			if absf(target_x - pos.x) < 60:
				target_x = clampf(pos.x - dir * 110.0, x_min, x_max)
			mark.visible = true
			t = _warn(30)
			adim = 1
		1:
			mark.global_position = Vector2(target_x - 20, floor_y + 6)
			mark.visible = (t >> 2) & 1 == 0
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
					var w = dunya.dogur("shockwave", Vector2(pos.x + dir * 34, floor_y), 0 if dir < 0 else 1)
					if w:
						w.hiz = 2.6 if phase2() else 2.1
				face_player()
				t = 22
				adim = 3
		3:
			_play("Idle", 8)
			t -= 1
			if t <= 0:
				_end_act()


func _siren() -> void:
	match adim:
		0:
			face_player()
			_play("Idle", 8)
			t = _warn(40)
			dunya.ses("warning")
			adim = 1
		1:
			t -= 1
			if t <= 0:
				if p_siren.canli():
					var cam: Vector2 = dunya.cam
					dunya.dogur("drone", cam + Vector2(Dunya.VIEW.x + 24, 50), 1)
					dunya.dogur("drone", cam + Vector2(-24, 70), 0)
				t = 30
				adim = 2
		2:
			t -= 1
			if t <= 0:
				_end_act()


# ------------------------------------------------------------------ hits --

func vur(miktar: int, b = null) -> bool:
	if olu or evre == 2:
		return false
	var h: PatronParcasi = null
	if p_tufek.canli() and dunya_kutu(_kutu(_tufek_kare())).has_point(b.global_position):
		h = p_tufek
	elif p_siren.canli() and _siren_kutu().has_point(b.global_position):
		h = p_siren
	elif not dunya_kutu(govde).has_point(b.global_position):
		return false
	if h == null or evre != 1:
		dunya.ses("hit")        # armour plates
		return true
	dunya.ses("part_hit")
	if h.vur(1):
		_parca_patladi(h)
	hp = p_tufek.hp + p_siren.hp
	return true


func _parca_patladi(pp: PatronParcasi) -> void:
	dunya.puan_ekle(2500)
	dunya.salla(10 / 60.0)
	dunya.ses("big_explosion")
	if not p_tufek.canli():
		serit.klasor = KLASOR + "/hasar_t"
		serit.anim = ""
	hp = p_tufek.hp + p_siren.hp
	if hp <= 0:
		_start_death()
		return
	dunya.hud.not_goster("%s PATLADI!" % pp.ad)
	if pp == p_tufek and act == "ates":
		serit.position.x = 0
		_end_act()


## Test pilot: the weapon worth shooting at now (world position).
func hedef_nokta() -> Vector2:
	if p_tufek.canli():
		return dunya_kutu(_kutu(_tufek_kare())).get_center()
	return _siren_kutu().get_center()


func _start_death() -> void:
	mark.visible = false
	super._start_death()
	_play("Idle", 99, false)


func _ciz_patron() -> void:
	super._ciz_patron()
	if siren_yer == Vector2.ZERO:
		siren_yer = _siren_hedef()
	if p_siren.canli():
		siren_yer = siren_yer.lerp(_siren_hedef(), 0.1)
		var on: int = ((dunya.frame >> 3) & 1) if not (act == "siren" and adim == 1) else ((dunya.frame >> 1) & 1)
		Sprites.show(siren, "siren_%d" % on, facing_left)
	else:
		# shot down: it falls onto the roof and lies there smoking
		siren_yer.y = minf(siren_yer.y + 2.5, floor_y - 6)
		Sprites.show(siren, "siren_x", facing_left)
	siren.position = (siren_yer - pos).floor()
	siren.scale = Vector2(KAT, KAT)
	p_tufek.position = dunya_kutu(_kutu(_tufek_kare())).get_center() - pos
	p_siren.position = siren_yer - pos
	for pp in parcalar:
		pp.tick(dunya, pos)
	p_tufek.parlat_serit(serit, _tufek_kare())
	if p_siren.canli() and p_siren.flash > 0:
		siren.modulate = Color(2.4, 2.4, 2.4)
	else:
		siren.modulate = Color.WHITE
