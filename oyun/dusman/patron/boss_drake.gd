## Level 3 boss "GİGA-DRAKE", the thermal defence giant ("Z" in level files;
## put it on the floor where the wall's left face should stand, with a lava
## pool of about 3 cells in front of it; art: araclar/grafik/drake.py and
## the Cyber-Tooth serpent, magma.py). A reactor wall fixed to the right of
## the screen; the screen locks, also in height. One attack at a time, each
## announced with a blinking "!":
##   rockets - the battery under the ceiling glows, then 3 rockets arc down
##             onto red marks around you
##   bite    - lava boils in the pool, a red mark shows where the serpent
##             strikes: it rises, arcs over and bites the floor there, rests
##             a moment with its head down (shoot it!), then pulls back
##   spit    - the serpent rises over the pool and spits fire balls
##   core    - the shutters open, the white-hot core fires two rings of
##             energy balls and stays open for a while: shoot it
## Below 35 % it rages: its armour bursts open and a hydraulic ram shoots
## across the floor at chest height - lie down, or be on the catwalk above.
## Its three WEAPONS are destroyed one by one (v1.6 rules): ROKET (the
## battery), ÇEKİRDEK (the core, only while open) and EJDER (the serpent's
## head; its body is armour). When all three are gone it dies.
extends PatronTemel

const ROKET_HP := 12
const CEKIRDEK_HP := 16
const EJDER_HP := 18
const DUVAR_EKRAN := 122.0          # the wall takes this much of the screen on the right
const BAT := Vector2(29, -176)      # battery mount (relative to pos)
const BAT_KUTU := Rect2(-44, -4, 52, 40)   # battery, around its mount
const CORE := Vector2(29, -89)
const CORE_KUTU := Rect2(0, -110, 50, 42)  # the open socket (shots come in from the left)
const PISTON := Vector2(13, -23)
const HAVUZ_X := -24.0              # middle of the lava pool
const SEG_N := 36                  # enough to reach back into the lava
const SEG_ARA := 13.0
const KAFA_KUTU := Rect2(-18, -16, 36, 32)

# (temelde) var boss_adi := "GİGA-DRAKE"
# (temelde) var max_hp := 1
# (temelde) var parcalar: Array = []
var p_roket: PatronParcasi
var p_cek: PatronParcasi
var p_ejder: PatronParcasi
var duvar: Sprite2D
var batarya: Sprite2D
var cekirdek: Sprite2D
var kapak_ust: Sprite2D
var kapak_alt: Sprite2D
var piston_bas: Sprite2D
var piston_kol: Array = []
var kafa: Sprite2D
var govde_sp: Array = []          # serpent segment sprites (the last one is the tail)
# (temelde) var warn: Yazi
# (temelde) var warn_t := 0
var isaretler: Array = []      # red marks on the floor
# (temelde) var queue: Array = []
# (temelde) var act := ""
# (temelde) var adim := 0
# (temelde) var t := 0
# (temelde) var act_no := 0
var lock := 0.0
var acik := 0.0                 # core shutters: 0 closed .. 1 open
var piston_x := 0.0             # how far the ram is out (px)
var ofkeli := false
# (temelde) var explosions_left := 0
# the serpent: a path (polyline with arc lengths) and the head's place on it
var yol: PackedVector2Array = PackedVector2Array()
var yol_s: PackedFloat32Array = PackedFloat32Array()
var bas_s := 0.0
var agiz := 0
var isi := 2
var hedef := Vector2.ZERO
var tukur_say := 0


func kur() -> void:
	_eski_kur()
	patron = true
	no_player_hit = true
	puan = 20000
	yere_otur(-3.0)
	var k := float(Ayar.d("patron_can"))
	if Ayar.zorluk != Ayar.ZOR:
		k *= 0.84
	p_roket = PatronParcasi.new("ROKET", maxi(4, roundi(ROKET_HP * k)))
	p_cek = PatronParcasi.new("ÇEKİRDEK", maxi(5, roundi(CEKIRDEK_HP * k)))
	p_ejder = PatronParcasi.new("EJDER", maxi(5, roundi(EJDER_HP * k)))
	parcalar = [p_roket, p_cek, p_ejder]
	max_hp = 0
	for pp in parcalar:
		max_hp += pp.max_hp
	hp = max_hp
	dunya.patron_geldi(self)
	lock = dunya.arena_kilitle(pos.x - (Dunya.VIEW.x - DUVAR_EKRAN))
	dunya.kamera.kilit_y = maxf(0.0, pos.y - 206.0)
	sprite.visible = false
	duvar = _spr("drake_duvar")
	batarya = _spr("drake_roket")
	batarya.position = BAT
	cekirdek = _spr("drake_cekirdek_0")
	cekirdek.position = CORE
	kapak_ust = _spr("drake_kapak_ust")
	kapak_alt = _spr("drake_kapak_alt")
	for i in 22:
		var r := _spr("drake_piston_kol")
		r.visible = false
		piston_kol.append(r)
	piston_bas = _spr("drake_piston")
	for i in SEG_N + 1:
		var s := Sprites.make_sprite()
		add_child(s)
		govde_sp.append(s)
	kafa = Sprites.make_sprite()
	add_child(kafa)
	for pp in parcalar:
		pp.kur(self)
	warn = Yazi.new()
	warn.text = "!"
	warn.boyut = Yazi.BUYUK
	warn.hiza = Yazi.Hiza.ORTA
	warn.color = Color("ffe040")
	warn.visible = false
	add_child(warn)
	for i in 3:
		var m := ColorRect.new()
		m.top_level = true
		m.color = Color("ff4040")
		m.size = Vector2(22, 3)
		m.visible = false
		add_child(m)
		isaretler.append(m)
	evre = 0
	t = 70
	dunya.salla(20 / 60.0)
	dunya.ses("big_explosion")


func _spr(key: String) -> Sprite2D:
	var s := Sprites.make_sprite()
	add_child(s)
	Sprites.show(s, key)
	return s




func _sebep() -> String:
	return "giga_drake:" + act


## Hit points left of all weapons together.
func _toplam() -> int:
	var n := 0
	for pp in parcalar:
		n += pp.hp
	return n


func ofke() -> bool:
	return hp * 100 <= max_hp * 35


# ------------------------------------------------------------- routines --

func davran(_delta: float) -> void:
	match evre:
		0:
			# the screen glides into place, then the fight starts
			t -= 1
			if t <= 0:
				evre = 1
				act = "dinlen"
				t = 50
		1: _savas()
		2: _ol()
		3:
			delay -= 1
			if delay <= 0:
				dunya.bolum_bitti()
				evre = 4
	_parca_isle()


var _son_isabet := 0
var _destek := false

func _savas() -> void:
	_son_isabet += 1
	_destek = Ayar.zorluk == Ayar.KOLAY and _son_isabet >= 720
	if warn_t > 0:
		warn_t -= 1
	if not ofkeli and ofke():
		ofkeli = true
		dunya.salla(16 / 60.0)
		dunya.ses("big_explosion")
		Sprites.show(duvar, "drake_duvar_hasar")
		dunya.hud.not_goster("GİGA-DRAKE ÖFKELENDİ!")
		for i in 5:
			dunya.patlama(pos + Vector2(randf_range(10, 110), randf_range(-220, -20)), i % 2 == 0)
	match act:
		"dinlen":
			t -= 1
			if t <= 0:
				_sonraki()
		"roket": _roket()
		"isir": _isir()
		"tukur": _tukur()
		"kapak": _kapak()
		"piston": _piston()


func _var_mi(a: String) -> bool:
	match a:
		"roket": return p_roket.canli()
		"isir", "tukur": return p_ejder.canli()
		"kapak": return p_cek.canli()
		"piston": return ofkeli
	return true


func _sonraki() -> void:
	while not queue.is_empty() and not _var_mi(queue[0]):
		queue.pop_front()
	if queue.is_empty():
		queue = ["roket", "isir", "kapak", "tukur", "isir"]
		if ofkeli:
			queue = ["piston", "isir", "roket", "piston", "kapak", "tukur"]
		queue = queue.filter(_var_mi)
		if queue.is_empty():
			queue = ["kapak"]
	# Uzayan kolay dövüşte pistonu tekrarlamak yerine canlı bir parçayı aç.
	if _destek:
		if p_cek.canli() and last_act != "kapak":
			queue.push_front("kapak")
		elif p_ejder.canli():
			queue.push_front("isir")
		elif p_roket.canli():
			queue.push_front("roket")
	act = queue.pop_front()
	last_act = act
	act_no += 1
	adim = 0
	t = 0


func _bitir() -> void:
	act = "dinlen"
	t = ates_arasi(36 if ofkeli else 60)
	for m in isaretler:
		m.visible = false


func _uyar(n: int) -> int:
	var k := roundi(n * lerpf(1.0, float(Ayar.d("ates_arasi")), 0.5))
	warn_t = k
	dunya.ses("charge")
	return k


func _isaret(i: int, x: float) -> void:
	var m: ColorRect = isaretler[i]
	m.global_position = Vector2(x - 11, pos.y + 4)
	m.visible = true


# -------------------------------------------------------------- attacks --

func _roket() -> void:
	match adim:
		0:
			t = _uyar(34)
			var p = en_yakin_oyuncu()
			var px: float = op(p).x if p else pos.x - 200
			hedef = Vector2(px, pos.y)
			for i in 3:
				_isaret(i, clampf(px + (i - 1) * 34.0, lock + 12, pos.x - 60))
			adim = 1
		1:
			for m in isaretler:
				m.modulate.a = 1.0 if Erisim.bit(t, 2) else 0.35
			t -= 1
			if t <= 0:
				tukur_say = 0
				adim = 2
		2:
			t -= 1
			if t <= 0:
				if tukur_say >= 3 or not p_roket.canli():
					_bitir()
					return
				var from := pos + BAT + Vector2(-36, 18)
				var to := Vector2(isaretler[tukur_say].global_position.x + 11, pos.y)
				var s = dunya.dogur("tank_mermisi", from, 0)
				if s:
					var tt := 46.0
					s.velocity = (Vector2((to.x - from.x) / tt, (to.y - from.y) / tt - 0.5 * 0.14 * tt)) * 60.0
				dunya.patlama(from)
				dunya.ses("cannon")
				tukur_say += 1
				t = 12


## A Bezier path for the serpent, from under the lava to `to`, as a polyline
## with arc lengths.
func _yol_kur(points: Array) -> void:
	yol = PackedVector2Array()
	yol_s = PackedFloat32Array()
	var n := 90
	var total := 0.0
	var prev: Vector2 = points[0]
	for i in n + 1:
		var u := float(i) / n
		var q: Vector2 = _bezier(points, u)
		total += q.distance_to(prev) if i > 0 else 0.0
		yol.append(q)
		yol_s.append(total)
		prev = q
	bas_s = 0.0


static func _bezier(p: Array, u: float) -> Vector2:
	var a: Vector2 = p[0].lerp(p[1], u)
	var b: Vector2 = p[1].lerp(p[2], u)
	var c: Vector2 = p[2].lerp(p[3], u)
	return a.lerp(b, u).lerp(b.lerp(c, u), u)


func _yol_nokta(s: float) -> Vector2:
	if yol.is_empty():
		return Vector2(HAVUZ_X, 60)
	if s <= 0:
		return yol[0] + (yol[1] - yol[0]).normalized() * s
	var total: float = yol_s[yol_s.size() - 1]
	if s >= total:
		return yol[yol.size() - 1]
	var lo := 0
	var hi := yol_s.size() - 1
	while hi - lo > 1:
		var mid := (lo + hi) >> 1
		if yol_s[mid] < s:
			lo = mid
		else:
			hi = mid
	var f := (s - yol_s[lo]) / maxf(0.001, yol_s[hi] - yol_s[lo])
	return yol[lo].lerp(yol[hi], f)


func _yol_sonu() -> float:
	return yol_s[yol_s.size() - 1] if not yol_s.is_empty() else 0.0


func _isir() -> void:
	match adim:
		0:
			var p = en_yakin_oyuncu()
			var px: float = (op(p).x if p else pos.x - 160) - pos.x
			px = clampf(px, lock - pos.x + 24, HAVUZ_X - 70)
			hedef = Vector2(px, -12)
			_isaret(0, pos.x + px)
			t = _uyar(62 if ofkeli else 56)
			adim = 1
		1:
			isaretler[0].modulate.a = 1.0 if Erisim.bit(t, 2) else 0.35
			if t % 6 == 0:
				dunya.patlama(pos + Vector2(HAVUZ_X + randf_range(-14, 14), 8))
			t -= 1
			if t <= 0:
				var start := Vector2(HAVUZ_X, 120)
				var top := Vector2(HAVUZ_X - 10, -150)
				var over := Vector2(hedef.x + 50, -140)
				_yol_kur([start, top, over, hedef])
				dunya.ses("dive")
				adim = 2
		2:
			bas_s += 5.9 if ofkeli else 5.3
			agiz = 1
			if bas_s >= _yol_sonu():
				bas_s = _yol_sonu()
				dunya.salla(8 / 60.0)
				dunya.ses("punch")
				isaretler[0].visible = false
				t = 46
				adim = 3
		3:
			agiz = 2
			t -= 1
			if t <= 0:
				adim = 4
		4:
			agiz = 0
			bas_s -= 4.0
			if bas_s <= 0:
				_bitir()


func _tukur() -> void:
	match adim:
		0:
			t = _uyar(30)
			adim = 1
		1:
			if t % 6 == 0:
				dunya.patlama(pos + Vector2(HAVUZ_X + randf_range(-14, 14), 8))
			t -= 1
			if t <= 0:
				_yol_kur([Vector2(HAVUZ_X, 120), Vector2(HAVUZ_X, -40), Vector2(HAVUZ_X - 30, -110),
					Vector2(HAVUZ_X - 56, -128)])
				dunya.ses("dive")
				adim = 2
		2:
			bas_s += 4.5
			agiz = 0
			if bas_s >= _yol_sonu():
				bas_s = _yol_sonu()
				tukur_say = 2 if not ofkeli else 3
				t = 18
				adim = 3
		3:
			agiz = 2 if t < 10 else 1
			t -= 1
			if t <= 0:
				if tukur_say <= 0:
					t = 20
					adim = 4
					return
				var from := pos + _yol_nokta(bas_s) + Vector2(-16, 6)
				var p = en_yakin_oyuncu()
				var target: Vector2 = op(p) if p else from + Vector2(-120, 80)
				var base := (Dunya.nisanli_hiz(from, target, 1) / 60.0)
				for k in [-1, 0, 1]:
					var b = dunya.dusman_mermisi(from, (base.rotated(deg_to_rad(k * 21))) * 60.0, tur)
				dunya.ses("fire_4")
				tukur_say -= 1
				t = 30
		4:
			agiz = 0
			t -= 1
			if t <= 0:
				bas_s -= 4.0
				if bas_s <= 0:
					_bitir()
				t = 0


func _kapak() -> void:
	match adim:
		0:
			t = _uyar(36)
			adim = 1
		1:
			t -= 1
			if t <= 0:
				dunya.ses("door")
				adim = 2
		2:
			acik = minf(1.0, acik + 1.0 / 16.0)
			if acik >= 1.0:
				tukur_say = 2 if not ofkeli else 3
				t = 16
				adim = 3
		3:
			t -= 1
			if t <= 0:
				if tukur_say <= 0:
					t = 132 if _destek else 80
					adim = 4
					return
				var from := pos + CORE
				var n := 7
				var off := 0.0 if tukur_say % 2 == 0 else 0.5
				for i in n:
					var a := PI * (0.5 + (i + off) / n)
					var b = dunya.dusman_mermisi(from, (Vector2(cos(a), sin(a)) * 1.3) * 60.0, tur)
				dunya.yonlu_ses("enemy_fire",global_position.x)
				dunya.salla(3 / 60.0)
				tukur_say -= 1
				t = 34
		4:
			t -= 1
			if t <= 0:
				adim = 5
		5:
			acik = maxf(0.0, acik - 1.0 / 16.0)
			if acik <= 0.0:
				_bitir()


func _piston() -> void:
	var reach := pos.x + PISTON.x - (lock + 6.0)
	match adim:
		0:
			t = _uyar(40)
			adim = 1
		1:
			duvar.position.x = 1.0 if (t >> 1) & 1 else 0.0
			if t % 8 == 0:
				dunya.patlama(pos + PISTON + Vector2(6, -14))
			t -= 1
			if t <= 0:
				duvar.position.x = 0
				dunya.ses("cannon")
				adim = 2
		2:
			piston_x = minf(reach, piston_x + 14.0)
			_piston_vur()
			if piston_x >= reach:
				dunya.salla(10 / 60.0)
				dunya.ses("punch")
				t = 14
				adim = 3
		3:
			_piston_vur()
			t -= 1
			if t <= 0:
				adim = 4
		4:
			piston_x = maxf(0.0, piston_x - 5.0)
			if piston_x <= 0:
				_bitir()


## The ram's head and rod hurt at chest height (lying down passes under).
func _piston_vur() -> void:
	var p = en_yakin_oyuncu()
	if p == null or not p.canli():
		return
	var head_x := pos.x + PISTON.x - piston_x
	var r := Rect2(head_x - 28, pos.y + PISTON.y - 13, piston_x + 28, 22)
	if r.intersects(p.govde_rect()):
		p.vur("giga_drake:piston")


# ------------------------------------------------------------ test pilot --

## Test pilot: the weapon worth shooting at now (world position).
func hedef_nokta() -> Vector2:
	if p_cek.canli() and acik > 0.5:
		return pos + CORE
	if _kafa_gorunur():
		return pos + _yol_nokta(bas_s)
	if p_roket.canli():
		return pos + BAT + Vector2(-18, 18)
	return pos + CORE


## Test pilot: shoot level from a jump at the core and the serpent's head.
func hedef_zipla() -> bool:
	var h := hedef_nokta() - pos
	return h.y > -110


# ----------------------------------------------------------------- hits --

func _kafa_gorunur() -> bool:
	return p_ejder.canli() and bas_s > 0 and _yol_nokta(bas_s).y < 2.0


func vur(miktar: int, b = null) -> bool:
	if olu or evre != 1 and evre != 0:
		return false
	var rel: Vector2 = b.global_position - pos
	var h: PatronParcasi = null
	if _kafa_gorunur() and KAFA_KUTU.grow(10.0 if _destek else (4.0 if Ayar.zorluk == Ayar.KOLAY else 0.0)).has_point(rel - _yol_nokta(bas_s)):
		h = p_ejder
	elif _govde_vurdu(rel, 11.0):
		Isabet.sekme(dunya)
		return true
	elif p_roket.canli() and BAT_KUTU.grow(10.0 if _destek else (5.0 if Ayar.zorluk == Ayar.KOLAY else 0.0)).has_point(rel - BAT):
		h = p_roket
	elif p_cek.canli() and acik > 0.5 and CORE_KUTU.grow(10.0 if _destek else (4.0 if Ayar.zorluk == Ayar.KOLAY else 0.0)).has_point(rel):
		h = p_cek
	elif rel.x >= 4 and rel.y > -240 and rel.y < 6:
		Isabet.sekme(dunya)          # the wall, the shutters
		return true
	else:
		return false
	if evre != 1:
		Isabet.sekme(dunya)
		return true
	_son_isabet = 0
	dunya.ses("part_hit")
	if h.vur(1):
		_parca_patladi(h)
	hp = _toplam()
	return true


func _govde_vurdu(rel: Vector2, r: float) -> bool:
	if bas_s <= 0 or not p_ejder.canli():
		return false
	for i in SEG_N + 1:
		var s := bas_s - (i + 1) * SEG_ARA
		var q := _yol_nokta(s)
		if q.y < 2.0 and rel.distance_to(q) < r:
			return true
	return false


func _dokunur(p) -> bool:
	if evre != 1:
		return false
	var rel: Vector2 = op(p) + Vector2(0, 6) - pos
	if _kafa_gorunur() and KAFA_KUTU.grow(-4).has_point(rel - _yol_nokta(bas_s)):
		return true
	if _govde_vurdu(rel, 14.0):
		return true
	return false


func _parca_patladi(pp: PatronParcasi) -> void:
	dunya.donma(4, "parca_yikim")    # v5.35: 4 karelik donma
	dunya.puan_ekle(3000)
	dunya.salla(12 / 60.0)
	dunya.ses("big_explosion")
	hp = _toplam()
	if pp == p_roket:
		Sprites.show(batarya, "drake_roket_x")
	elif pp == p_cek:
		Sprites.show(cekirdek, "drake_cekirdek_x")
	elif pp == p_ejder:
		# the serpent bursts and sinks into the lava
		for i in range(0, SEG_N + 1, 2):
			var q := _yol_nokta(bas_s - (i + 1) * SEG_ARA)
			if q.y < 2.0:
				dunya.patlama(pos + q, i % 4 == 0)
	if hp <= 0:
		_basla_olum()
		return
	dunya.hud.not_goster("%s PATLADI!" % pp.ad)
	if (pp == p_ejder and act in ["isir", "tukur"]) or (pp == p_roket and act == "roket"):
		bas_s = 0.0 if pp == p_ejder else bas_s
		_bitir()


func _basla_olum() -> void:
	evre = 2
	explosions_left = 36
	delay = 1
	warn_t = 0
	acik = 1.0
	no_player_hit = true
	dunya.puan_ekle(puan)
	GeriBildirim.patron_oldu(dunya)    # v5.32: sarsıntı + titreşim
	_olum_hissi()                      # v5.35: donma + flaş
	for m in isaretler:
		m.visible = false
	dunya.mermileri_sil()
	for e in get_tree().get_nodes_in_group("dusman"):
		if e.tur in ["tank_mermisi", "shockwave", "grenade"]:
			e.queue_free()


func _ol() -> void:
	piston_x = maxf(0.0, piston_x - 6.0)
	bas_s = maxf(0.0, bas_s - 6.0)
	delay -= 1
	if delay > 0:
		return
	delay = _zincir_ara(explosions_left)    # v5.35: sıklaşan zincir
	dunya.patlama(pos + Vector2(randf_range(0, 116), randf_range(-226, -10)), randi() & 1 == 0)
	dunya.salla(6 / 60.0)
	if explosions_left % 4 == 0:
		dunya.ses("big_explosion")
	explosions_left -= 1
	var k := 0.45 + 0.55 * explosions_left / 36.0
	duvar.modulate = Color(k, k * 0.85, k * 0.8)
	if explosions_left == 18:
		Sprites.show(duvar, "drake_duvar_hasar")
	if explosions_left <= 0:
		_son_patlama(pos + Vector2(58, -110))    # v5.35: son büyük patlama
		evre = 3
		delay = 120
		dunya.kamera.kilit_y = -1.0


# --------------------------------------------------------------- drawing --

func _parca_isle() -> void:
	p_roket.position = BAT + Vector2(-16, 18)
	p_cek.position = CORE
	p_ejder.position = _yol_nokta(bas_s) if bas_s > 0 else Vector2(HAVUZ_X, 0)
	for pp in parcalar:
		pp.tick(dunya, pos)


func _ciz_patron() -> void:
	warn.visible = warn_t > 0 and Erisim.bit(warn_t, 2) == 0
	warn.position = Vector2(-60, -150)
	# the core and its shutters
	if p_cek.canli():
		var st := 1 if p_cek.flash > 0 else (Engine.get_physics_frames() >> 3) % 3
		Sprites.show(cekirdek, "drake_cekirdek_%d" % st)
		if p_cek.flash > 0:
			cekirdek.modulate = Erisim.parlak_renk(Color(2.2, 2.2, 2.2))
		else:
			cekirdek.modulate = Color.WHITE
	var gap := roundf(acik * 20.0)
	kapak_ust.position = CORE + Vector2(0, -gap)
	kapak_alt.position = CORE + Vector2(0, gap)
	kapak_ust.visible = evre < 2 or acik < 1.0
	kapak_alt.visible = kapak_ust.visible
	# the ram
	var head := PISTON + Vector2(-piston_x, 0)
	piston_bas.position = head
	for i in piston_kol.size():
		var r: Sprite2D = piston_kol[i]
		var x := head.x + i * 16.0
		r.visible = piston_x > 0 and x < PISTON.x
		r.position = Vector2(x, PISTON.y)
	p_roket.parlat_atlas("drake_roket", BAT_KUTU, BAT)
	# the serpent
	# glows hotter as it gets hurt
	var heat := 2
	if p_ejder.canli():
		heat = 2 + (2 if p_ejder.hp * 3 <= p_ejder.max_hp else (1 if p_ejder.hp * 3 <= p_ejder.max_hp * 2 else 0))
	var show_head := _kafa_gorunur()
	kafa.visible = show_head
	if show_head:
		var hh := 4 if p_ejder.flash > 0 else heat
		Sprites.show(kafa, "drake_bas_%d_%d" % [agiz, hh])
		kafa.position = _yol_nokta(bas_s).floor()
		if Ayar.evren == 64:      # lava dalarken önünde kesilmez, eriyerek batar
			kafa.modulate.a = clampf((2.0 - kafa.position.y) / 24.0, 0.0, 1.0) if absf(kafa.position.x - HAVUZ_X) < 30.0 else 1.0
	for i in govde_sp.size():
		var s: Sprite2D = govde_sp[i]
		var arc := bas_s - (i + 1) * SEG_ARA
		var q := _yol_nokta(arc)
		if not p_ejder.canli() or bas_s <= 0 or q.y >= 2.0:
			s.visible = false
			continue
		var dogdu := not s.visible
		var ahead := _yol_nokta(arc + 4.0)
		var ang := rad_to_deg(atan2(-(ahead.y - q.y), ahead.x - q.x))
		var tail := i == govde_sp.size() - 1
		if tail:
			ang += 180.0                      # the tail points away from the body
		var d := posmod(roundi(-ang / 22.5), 16)
		Sprites.show(s, ("drake_kuyruk_%d_%d" if tail else "drake_govde_%d_%d") % [heat, d])
		s.position = q.floor()
		if dogdu:
			s.reset_physics_interpolation()
