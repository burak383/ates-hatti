## Level 1 boss "Zehir Tankı": a poison-gas tank (v5.54: the user's own frame
## strips, assets/v554/patron/zehir_tanki, 1x; pipeline araclar/grafik/v554/patron.py).
## Place its marker where the tank should stop (the middle of its tracks, on the
## ground). When the camera gets close the screen locks and the tank rolls in
## from the right.
##
## It attacks ONE AT A TIME. Every attack is announced first - a blinking "!"
## over the tank, a charging sound and a sign of what is coming - and there is
## a pause after each one:
##   shells - the cannon rises (its angle shows how far it will shoot), the
##            muzzle glows, then 3 shells land where you stood: keep moving
##   gas    - the gas tanks glow green, then a poison cloud pours out and sinks
##            over the floor in front of the tank: lie down (hold down) under
##            it, or stay at the far left
##   ram    - the engine revs and the tank shakes, then it charges forward
##            about 100 px: get to the left third of the screen
##   fuze   - (v5.54, replaces the pilot) the missile pod on its back rises, red
##            marks show where the missiles will land, then a salvo of 3 volleys
##            leaves the pod and dives at the marks: move away
## Below half health the pauses are shorter, there is one more shot / missile
## and the order is mixed. The dash (C / LB) passes through everything.
## Every attack follows the art: cannon = frame 2 of Atis, missiles = frames 2-4
## of Fuze. Below 30% health (rage) the "Hasar" frames replace Idle.
##
## v1.6: its three WEAPONS are what you destroy - the cannon (TOP), the green
## gas tank on its back (GAZ) and the missile pod (FÜZE, only while it is
## raised). Each has its own bar in the HUD; shots on the hull just bounce off. A
## destroyed weapon blows up, keeps smoking and its attack is gone. When all
## three are destroyed the tank dies; until then it still rams.
extends PatronTemel

const FOLDER := "res://assets/v554/patron/zehir_tanki"
const LOCK_SCREEN_X := Dunya.VIEW.x - 96.0
## Right-facing frame points are counted from the anchor (feet middle): +x forward, -y up.
## In the world the tank faces left: rel = Vector2(-x, y).
const MUZZLE := Vector2(-93, -72)       # cannon mouth
const LAUNCH := Vector2(-8, -116)       # missile pod tip (raised)
const RAM_DIST := 100.0
const SHELL_G := 0.14
## weapon hit points (times the difficulty's patron_can)
const TOP_HP := 12
const GAZ_HP := 12
const FUZE_HP := 4
## weapon boxes, anchor-relative, right-facing picture (v5.54, measured on the new frames)
const TOP_KUTU := Rect2(2, -94, 92, 38)
const GAZ_KUTU := Rect2(-68, -122, 54, 62)
const FUZE_KUTU := Rect2(-12, -122, 40, 42)    # only while the pod is raised
const GOVDE_Y := -58.0                         # hull top: below it shots bounce
## where a wrecked weapon smokes (relative to the tank)
const TOP_DUMAN := Vector2(-48, -76)
const GAZ_DUMAN := Vector2(40, -104)
const FUZE_DUMAN := Vector2(-6, -108)

# (temelde) var serit: Serit
var mask := PackedByteArray()
# (temelde) var max_hp := 1
var home_x := 0.0
# (temelde) var queue: Array = []
# (temelde) var act := ""
# (temelde) var last_act := ""
# (temelde) var act_no := 0
# (temelde) var adim := 0
# (temelde) var t := 0
var aim_time := 0
var capa := Vector2.ZERO        # frame anchor (from kutular.json)
var kare_boyu := 192
var atildi := false
var flash_t := 0
var volley := 0
# (temelde) var anim := "Drive"
# (temelde) var anim_i := 0
# (temelde) var anim_t := 0
# (temelde) var anim_speed := 6
# (temelde) var anim_loop := true
var shots_left := 0
var pod_acik := false
var gas = null
# (temelde) var warn: Yazi
# (temelde) var warn_t := 0
var flash: Sprite2D
# (temelde) var explosions_left := 0
var angry := false
# (temelde) var parcalar: Array = []
var p_top: PatronParcasi
var p_gaz: PatronParcasi
var p_fuze: PatronParcasi


func kur() -> void:
	_eski_kur()
	patron = true
	boss_adi = "ZEHİR TANKI"
	var k := float(Ayar.d("patron_can"))
	p_top = PatronParcasi.new("TOP", maxi(4, roundi(TOP_HP * k)))
	p_gaz = PatronParcasi.new("GAZ", maxi(4, roundi(GAZ_HP * k)))
	p_fuze = PatronParcasi.new("FÜZE", maxi(3, roundi(FUZE_HP * k)))
	parcalar = [p_top, p_gaz, p_fuze]
	max_hp = 0
	for pp in parcalar:
		max_hp += pp.max_hp
	hp = max_hp
	puan = 15000
	no_player_hit = true
	yere_otur(-3.0)
	dunya.patron_geldi(self)
	var lock: float = dunya.arena_kilitle(pos.x - LOCK_SCREEN_X)
	home_x = lock + LOCK_SCREEN_X
	pos.x = lock + Dunya.VIEW.x + 110
	evre = 0
	serit = kare_serit_kur(FOLDER)
	capa = serit.capa
	kare_boyu = serit.kare
	add_child(serit)
	mask = Serit.maske(FOLDER, "Idle", 0, kare_boyu)
	for pp in parcalar:
		pp.kur(self)
	flash = Sprites.make_sprite()
	flash.scale = Vector2(2, 2)
	add_child(flash)
	warn = Yazi.new()
	warn.text = "!"
	warn.boyut = Yazi.BUYUK
	warn.hiza = Yazi.Hiza.ORTA
	warn.color = Color("ffe040")
	warn.position = Vector2(-8, -146)
	warn.visible = false
	add_child(warn)




func phase2() -> bool:
	return hp * 2 <= max_hp


func davran(_delta: float) -> void:
	match evre:
		0: _roll_in()
		1: _fight()
		2: _die()
		3:
			delay -= 1
			if delay <= 0:
				dunya.bolum_bitti()
				evre = 4
	anim_t += 1
	if anim_t >= anim_speed:
		anim_t = 0
		anim_i += 1
	if flash_t > 0:
		flash_t -= 1
	p_top.position = TOP_DUMAN
	p_gaz.position = GAZ_DUMAN
	p_fuze.position = FUZE_DUMAN
	for pp in parcalar:
		pp.tick(dunya, pos)


func _play(name: String, speed := 6, loop := true) -> void:
	# v5.54: below 30% health (rage) the damaged frames replace Idle
	if name == "Idle" and ofke_evresi() and kare_kutu.has("Hasar"):
		name = "Hasar"
	anim_speed = speed
	anim_loop = loop
	if anim != name:
		anim = name
		anim_i = 0
		anim_t = 0


## Starts strip `name` from its first frame even when it is already playing.
func _baslat(name: String, speed: int, loop := false) -> void:
	anim = ""
	_play(name, speed, loop)


## Frames the warning before an attack lasts (a bit longer on easy).
func _warn(frames: int) -> int:
	var n := roundi(frames * lerpf(1.0, float(Ayar.d("ates_arasi")), 0.5))
	warn_t = n
	dunya.ses("charge")
	return n


func _roll_in() -> void:
	pos.x -= 1.0
	_play("Drive", 3)
	if Engine.get_physics_frames() % 8 == 0:
		dunya.salla(2 / 60.0)
	if pos.x <= home_x:
		pos.x = home_x
		evre = 1
		no_player_hit = false
		act = "rest"
		t = 50


# ---------------------------------------------------------------- attacks --

func _fight() -> void:
	if warn_t > 0:
		warn_t -= 1
	if not angry and phase2():
		angry = true
		dunya.salla(12 / 60.0)
		dunya.ses("big_explosion")
		dunya.hud.not_goster("TANK ÖFKELENDİ!")
	match act:
		"rest":
			_play("Idle")
			t -= 1
			if t <= 0:
				_next_act()
		"shells": _shells()
		"gas": _gas()
		"ram": _ram()
		"fuze": _fuze()


## Is the weapon this attack needs still there?
func _var_mi(a: String) -> bool:
	match a:
		"shells": return p_top.canli()
		"gas": return p_gaz.canli()
		"fuze": return p_fuze.canli()
	return true


func _next_act() -> void:
	while not queue.is_empty() and not _var_mi(queue[0]):
		queue.pop_front()
	if queue.is_empty():
		if phase2():
			queue = ["shells", "gas", "ram", "fuze"]
			queue.shuffle()
			if queue[0] == last_act:
				queue.push_back(queue.pop_front())
		else:
			queue = ["shells", "fuze", "gas", "ram"]
		queue = queue.filter(_var_mi)
	act = queue.pop_at(_uygun_saldiri() if phase2() else 0)
	last_act = act
	act_no += 1
	adim = 0
	t = 0


func _end_act() -> void:
	act = "rest"
	t = ates_arasi(42 if phase2() else 75)
	renk = Color.WHITE
	serit.position = Vector2.ZERO


## shells: the cannon frames (Atis 0-1) are the warning, the shell leaves on frame 2.
func _shells() -> void:
	match adim:
		0:
			shots_left = (4 if phase2() else 3) - (1 if Ayar.zorluk == Ayar.KOLAY else 0)
			aim_time = 50
			adim = 1
		1:
			t = _warn(aim_time)
			aim_time = 28
			_baslat("Atis", maxi(2, ceili(t / 2.0)))
			atildi = false
			adim = 2
		2:
			t -= 1
			if not atildi and anim_i >= 2:
				_fire_shell()
				shots_left -= 1
				atildi = true
				anim_speed = 4
				t = 16
				adim = 3
		3:
			t -= 1
			if t <= 0:
				adim = 1 if shots_left > 0 else 4
		4:
			_end_act()


func _fire_shell() -> void:
	var from: Vector2 = pos + MUZZLE
	var p = en_yakin_oyuncu()
	var target: Vector2 = (op(p) + Vector2(0, 0x15)) if p else from + Vector2(-160, 76)
	var tt := 50.0
	var s = dunya.dogur("tank_mermisi", from, 0)
	if s:
		s.velocity = (Vector2((target.x - from.x) / tt, (target.y - from.y) / tt - 0.5 * SHELL_G * tt)) * 60.0
	dunya.patlama(from)
	flash_t = 6
	dunya.ses("cannon")
	dunya.salla(3 / 60.0)


func _gas() -> void:
	match adim:
		0:
			t = _warn(60)
			adim = 1
		1:
			_play("Idle")
			renk = Color(0.75, 1.5, 0.75) if Erisim.bit(t, 3) else Color.WHITE
			t -= 1
			if t <= 0:
				renk = Color.WHITE
				var from: Vector2 = pos + (MUZZLE if p_top.canli() else TOP_DUMAN)
				gas = dunya.dogur("zehir_gazi", from, int(pos.y))
				dunya.ses("gas")
				adim = 2
		2:
			if gas == null or not is_instance_valid(gas) or gas.is_queued_for_deletion():
				gas = null
				_end_act()


func _ram() -> void:
	match adim:
		0:
			t = _warn(62)
			adim = 1
		1:
			_play("Drive", 2)
			serit.position.x = 1.0 if (t >> 1) & 1 else -1.0
			if t % 12 == 0:
				dunya.salla(2 / 60.0)
			t -= 1
			if t <= 0:
				serit.position = Vector2.ZERO
				dunya.ses("cannon")
				adim = 2
		2:
			_play("Drive", 1)
			pos.x -= 3.6 if phase2() else 3.0
			if pos.x <= home_x - RAM_DIST:
				pos.x = home_x - RAM_DIST
				dunya.salla(8 / 60.0)
				dunya.ses("punch")
				t = 30
				adim = 3
		3:
			_play("Idle")
			t -= 1
			if t <= 0:
				adim = 4
		4:
			_play("Drive", 4)
			pos.x += 1.25
			if pos.x >= home_x:
				pos.x = home_x
				_end_act()


## fuze: the pod rises (Fuze 0-1 = warning), volleys leave on frames 2, 3 and 4, the raised pod
## stays open for a while (that is when it can be shot), then folds back (FuzeKapa).
func _fuze() -> void:
	match adim:
		0:
			t = _warn(34)
			_baslat("Fuze", maxi(2, ceili(t / 2.0)))
			volley = 0
			adim = 1
		1:
			t -= 1
			if anim_i >= 2:
				anim_speed = 5
				dunya.ses("door")
				pod_acik = true
				adim = 2
		2:
			if volley < 3 and anim_i >= 2 + volley:
				_volley()
				volley += 1
			if volley >= 3 and anim_i >= 7:
				t = 50 if phase2() else 70
				adim = 3
		3:
			t -= 1
			if t <= 0:
				_baslat("FuzeKapa", 6)
				adim = 4
		4:
			if anim_i >= 1:
				pod_acik = false
			if anim_i >= 2:
				_end_act()


## One volley: 1 missile (2 in the second half) leaves the pod, aimed at a mark on the floor
## where the player stands now (the missile shows its red mark itself).
func _volley() -> void:
	var p = en_yakin_oyuncu()
	var px: float = op(p).x if p else pos.x - 140.0
	var n := 2 if phase2() else 1
	for i in n:
		var off: float = [0.0, 56.0][i] * (1.0 if volley % 2 == 0 else -1.0)
		var x := clampf(px + off, dunya.cam.x + 24.0, dunya.cam.x + Dunya.VIEW.x - 24.0)
		var r = dunya.dogur("akbaba_fuze", pos + LAUNCH + Vector2(-6.0 * i, 0), 0)
		if r:
			r.velocity = Vector2(-1.1 - 0.5 * i, -2.5) * 60.0
			r.hedef = Vector2(x, pos.y + 4.0)
			r.hiz = (3.3 if phase2() else 2.8) * Ayar.mermi_ayari()
	dunya.ses("fire_4")
	dunya.salla(2 / 60.0)


# ------------------------------------------------------------------ hits --

## Frame pixel of the right-facing picture, counted from the anchor, for a point relative to the tank.
func _kare(rel: Vector2) -> Vector2:
	return Vector2(-rel.x, rel.y)


## Is there tank at this point (relative to pos)?
func _solid(rel: Vector2) -> bool:
	var f := _kare(rel) + capa
	if f.x < 0 or f.y < 0 or f.x >= kare_boyu or f.y >= kare_boyu or mask.is_empty():
		return false
	return mask[int(f.y) / 4 * (kare_boyu / 4) + int(f.x) / 4] == 1


## Anchor-relative box -> box in the frame (for the part flash).
func _kb(r: Rect2) -> Rect2:
	return Rect2(r.position + capa, r.size)


## Which weapon a shot at `rel` hits: a PatronParcasi, true for the armoured
## hull (deck and tracks), or null when it flies on. Shots pass through the
## turret and the frame between the weapons, so the gas tank on its back
## can be reached with level shots from a jump.
func _hedef(rel: Vector2):
	var f := _kare(rel)
	if p_fuze.canli() and pod_acik and FUZE_KUTU.has_point(f):
		return p_fuze
	if p_top.canli() and TOP_KUTU.has_point(f) and _solid(rel):
		return p_top
	if not _solid(rel):
		return null
	if p_gaz.canli() and GAZ_KUTU.has_point(f):
		return p_gaz
	return true if f.y >= GOVDE_Y else null


func vur(miktar: int, b = null) -> bool:
	if olu or evre >= 2:
		return false
	var h = _hedef(b.global_position - pos)
	if h == null:
		return false
	if not (h is PatronParcasi) or evre != 1:
		Isabet.sekme(dunya)          # bounces off the hull
		return true
	dunya.ses("part_hit")
	if h.vur(1):
		_parca_patladi(h)
	_hp_guncelle()
	return true


func _hp_guncelle() -> void:
	hp = 0
	for pp in parcalar:
		hp += pp.hp


## A weapon was shot to pieces.
func _parca_patladi(pp: PatronParcasi) -> void:
	dunya.donma(4, "parca_yikim")    # v5.35: 4 karelik donma
	dunya.puan_ekle(2500)
	dunya.salla(10 / 60.0)
	dunya.ses("big_explosion")
	_hp_guncelle()
	if hp <= 0:
		_start_death()
		return
	dunya.hud.not_goster("%s PATLADI!" % pp.ad)
	# the attack that used it stops
	var stop: bool = (pp == p_top and act == "shells") or (pp == p_gaz and act == "gas" and adim < 2) \
			or (pp == p_fuze and act == "fuze")
	if pp == p_fuze:
		pod_acik = false
		dunya.patlama(pos + FUZE_DUMAN, true)
	if stop:
		warn_t = 0
		_play("Idle")
		_end_act()


func _dokunur(p) -> bool:
	if evre >= 2:
		return false
	var rel: Vector2 = p.global_position + Vector2(0, -18) - pos
	for off in [Vector2(0, 0x13), Vector2(0, 0), Vector2(0, -10), Vector2(-5, 8), Vector2(5, 8)]:
		if _solid(rel + off):
			return true
	return false


func _sebep() -> String:
	return "zehir_tanki"


## Test pilot: jump and shoot level (cannon, gas tank), not diagonally.
func hedef_zipla() -> bool:
	return not (p_fuze.canli() and pod_acik)


## Test pilot: the weapon worth shooting at now (world position).
func hedef_nokta() -> Vector2:
	if p_fuze.canli() and pod_acik:
		return pos + Vector2(-8, -100)
	if p_top.canli():
		return pos + Vector2(-50, -76)
	if p_gaz.canli():
		return pos + Vector2(40, -90)
	return pos + Vector2(0, -50)


# ----------------------------------------------------------------- death --

func _start_death() -> void:
	evre = 2
	explosions_left = 28
	delay = 1
	pod_acik = false
	warn_t = 0
	flash_t = 0
	renk = Color.WHITE
	serit.position = Vector2.ZERO
	no_player_hit = true
	dunya.puan_ekle(puan)
	GeriBildirim.patron_oldu(dunya)    # v5.32: sarsıntı + titreşim
	_olum_hissi()                      # v5.35: donma + flaş
	# v5.54: the user's 10 death frames play over the explosion chain (~1.75 s) and hold on the wreck
	_baslat("Death", 10)
	dunya.mermileri_sil()
	for e in get_tree().get_nodes_in_group("dusman"):
		if e.tur in ["zehir_gazi", "tank_mermisi", "grenade", "akbaba_fuze"]:
			e.queue_free()


func _die() -> void:
	delay -= 1
	if delay > 0:
		return
	delay = _zincir_ara(explosions_left)    # v5.35: sıklaşan zincir
	dunya.patlama(pos + Vector2(randi_range(-84, 84), randi_range(-110, -8)), randi() & 1 == 0)
	dunya.salla(6 / 60.0)
	if explosions_left % 4 == 0:
		dunya.ses("big_explosion")
	explosions_left -= 1
	if explosions_left <= 0:
		_son_patlama(pos + Vector2(0, -50))    # v5.35: son büyük patlama
		TaretEfekt.duman_tuttur(self, Vector2(0, -36), 200)
		evre = 3
		delay = 90


func _ciz_patron() -> void:
	sprite.visible = false
	var i := anim_i
	if not anim_loop:
		i = mini(i, serit.uzunluk(anim) - 1)
	serit.goster(anim, i, float(anim_t) / maxi(1, anim_speed), anim_loop)
	warn.visible = warn_t > 0 and Erisim.bit(warn_t, 2) == 0
	# the game draws its own muzzle flash (the art has none)
	if flash_t > 0 and evre == 1:
		Sprites.show(flash, "e_02_2")
		flash.position = MUZZLE
	else:
		flash.visible = false
	p_top.parlat_serit(serit, _kb(TOP_KUTU))
	p_gaz.parlat_serit(serit, _kb(GAZ_KUTU))
	if pod_acik:
		p_fuze.parlat_serit(serit, _kb(FUZE_KUTU))
	else:
		p_fuze.gizle_parlama()
