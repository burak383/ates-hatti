## v5 test botu: patronlarla dövüşen pilot (eski TestPilotu). Ateş eder,
## patronun vurulacak silahına nişan alır, saldırılardan kaçar (lazerin
## altına yatar, şok dalgasından zıplar, hücumdan atılır...).
class_name PatronPilotu
extends RefCounted

const A := Girdi.ZIPLA
const B := Girdi.ATES
const UP := Girdi.YUKARI
const DOWN := Girdi.ASAGI
const LEFT := Girdi.SOL
const RIGHT := Girdi.SAG
const DASH := Girdi.ATIL
const START := Girdi.START

var rng := RandomNumberGenerator.new()
var skill := 0.5
var t := 0
var stop_until := 0
var jump_hold := 0
var jump_cool := 0
var dash_use := true
var no := 1
var _plans := {}


func _init(seed_value: int, dodge := 0.5) -> void:
	rng.seed = seed_value
	skill = dodge


var _frame := -1
var _last := 0


## main.gd (--otopilot) için: bu karenin tuşları.
func input(d) -> int:
	var f := Engine.get_physics_frames()
	if f != _frame:
		_frame = f
		_last = karar(d)
	return _last


func karar(dunya) -> int:
	t += 1
	var p = BotOrtak.oyuncu(dunya, no)
	if p == null or dunya.tamam:
		return START if t % 30 < 2 else 0
	if not p.canli():
		return 0
	var pp := BotOrtak.op(p)
	var yerde: bool = p.is_on_floor()
	var bits := 0
	if t & 2:
		bits |= B
	var boss_here := BotOrtak.patron_var(dunya)
	var b = dunya.patron
	var sx: float = pp.x - dunya.cam.x
	var move := true
	if t < stop_until:
		move = false
	elif rng.randf() < 0.004:
		stop_until = t + rng.randi_range(20, 60)
	if boss_here and sx > 70:
		move = false
	if move:
		bits |= RIGHT
	elif boss_here and sx > 96:
		bits |= LEFT
	if boss_here:
		var dodge := _boss_dodge(dunya, p, pp, sx)
		if dodge >= 0:
			return dodge | (bits & B)
	if boss_here and b.has_method("hedef_zipla") and b.hedef_zipla():
		if yerde and jump_cool == 0 and rng.randf() < 0.3:
			jump_hold = 14
			jump_cool = 10
		var gap: float = b.pos.x - pp.x
		var toward := RIGHT if gap > 0 else LEFT
		var away := LEFT if gap > 0 else RIGHT
		bits &= ~(RIGHT | LEFT)
		if absf(gap) > 160:
			bits |= toward
		elif absf(gap) < 90 and t % 24 < 12:
			bits |= away
		elif t % 8 == 0:
			bits |= toward
	elif boss_here and b.has_method("hedef_nokta"):
		var tp: Vector2 = b.hedef_nokta()
		var d: Vector2 = tp - (pp + Vector2(0, -13))
		if d.y < -14:
			var up := -d.y
			var sag := d.x >= 0
			var yon := RIGHT if sag else LEFT
			var geri := LEFT if sag else RIGHT
			var arka_bos: bool = sx > 24 if sag else sx < Dunya.VIEW.x - 24
			bits &= ~(RIGHT | LEFT)
			if absf(d.x) > up + 10 and absf(d.x) < 180 and up > 30:
				bits |= yon
				if yerde and jump_cool == 0:
					jump_hold = 14
					jump_cool = 16
			elif absf(d.x) > up + 10:
				bits |= UP | yon
			elif absf(d.x) < up - 24 and arka_bos:
				bits |= geri
			else:
				bits |= UP | yon
		else:
			var yon2 := RIGHT if d.x >= 0 else LEFT
			var bakiyor: bool = (d.x >= 0) != p.sola
			bits &= ~(RIGHT | LEFT)
			if not bakiyor or (absf(d.x) > 150 and t % 3 == 0):
				bits |= yon2
	var target = null if boss_here else _closest_enemy(dunya, pp)
	if target:
		var dy: float = target.global_position.y - pp.y
		if dy < -28:
			bits |= UP
			if not move:
				bits |= RIGHT if rng.randf() < 0.5 else 0
		elif dy > 28 and yerde:
			bits |= DOWN
	if jump_cool > 0:
		jump_cool -= 1
	if jump_hold > 0:
		jump_hold -= 1
		bits |= A
	elif yerde and jump_cool == 0:
		var want := false
		if move and (_pit_ahead(dunya, p) or _wall_ahead(dunya, p)):
			want = true
		elif _bullet_coming(dunya, pp) and rng.randf() < skill:
			if dash_use and p.atil_bekleme <= 0.0 and rng.randf() < 0.5:
				return (bits & ~(RIGHT | LEFT | A)) | DASH | (LEFT if boss_here else 0)
			want = true
		elif rng.randf() < (0.03 if boss_here else 0.006):
			want = true
		if want:
			jump_hold = 12
			jump_cool = 14
			bits |= A
			bits &= ~DOWN
	return bits


func _plan(key) -> bool:
	if not _plans.has(key):
		_plans[key] = rng.randf() < skill + 0.35
	return _plans[key]


func _boss_dodge(dunya, p, pp: Vector2, sx: float) -> int:
	var b = dunya.patron
	var yerde: bool = p.is_on_floor()
	if b is PatronTemel and not b.eski_tip:
		return _ara_dodge(dunya, p, pp, b)
	if b.tur == "boss_drake":
		return _drake_dodge(dunya, p, pp, b)
	if b.tur != "boss_tank":
		return -1
	for e in BotOrtak.dusmanlar(dunya):
		if e.tur == "zehir_gazi" and _plan(e.get_instance_id()):
			return DOWN if yerde else 0
	if b.act == "ram" and b.adim <= 2 and _plan("act%d" % b.act_no):
		return LEFT if sx > 70 else 0
	for e in BotOrtak.dusmanlar(dunya):
		if e.tur != "tank_mermisi" or not _plan(e.get_instance_id()):
			continue
		var v := BotOrtak.hiz(e)
		var dy: float = pp.y + 0x15 - e.global_position.y
		var g := 0.14
		var disc := v.y * v.y + 2.0 * g * dy
		if disc < 0:
			continue
		var tl := (-v.y + sqrt(disc)) / g
		var land: float = e.global_position.x + v.x * tl
		if absf(land - pp.x) < 26:
			if land >= pp.x and sx > 40:
				return LEFT
			return RIGHT
	return -1


func _ara_dodge(dunya, p, pp: Vector2, b) -> int:
	if b.evre != 1 or not _plan("ara%d" % b.act_no):
		return -1
	var yerde: bool = p.is_on_floor()
	var dx: float = pp.x - b.pos.x
	var away := LEFT if dx < 0 else RIGHT
	var room: bool = (pp.x - dunya.cam.x > 40) if dx < 0 else (dunya.cam.x + Dunya.VIEW.x - pp.x > 40)
	var danger := false
	var reach := 0.0
	var ozel := _ozel_dodge(dunya, p, pp, b)
	if ozel >= 0:
		return ozel
	match b.act:
		"gok":
			danger = b.adim in [2, 3] and absf(dx) < 64.0
		"alev":
			danger = b.adim >= 1
			reach = 128.0
		"leap", "sicra":
			if b.adim <= 2:
				dx = pp.x - b.target_x
				away = LEFT if dx < 0 else RIGHT
				room = (pp.x - dunya.cam.x > 40) if dx < 0 else (dunya.cam.x + Dunya.VIEW.x - pp.x > 40)
				danger = absf(dx) < 70
		"charge":
			danger = b.adim <= 3
			reach = 110.0
		"hucum":
			if b.adim == 2 and absf(dx) < 70 and p.atil_bekleme <= 0.0:
				return DASH | (RIGHT if dx < 0 else LEFT)
			return -1
		"sweep", "walk":
			danger = true
			reach = 130.0
		"lazer":
			if b.adim == 1 and b.t < 14 or b.adim == 2:
				var alcak: bool = b._isin_y > b.floor_y - 16
				if alcak:
					return A if yerde else 0
				return DOWN if yerde else 0
			return -1
	if not danger:
		return -1
	if reach > 0 and absf(dx) > reach:
		return 0
	if room:
		return away
	if p.atil_bekleme <= 0.0 and absf(dx) < 80:
		return DASH | (RIGHT if dx < 0 else LEFT)
	return 0


## 12.25: patronların özel saldırıları (hamle.gd). -1: bu saldırıda özel bir iş yok.
func _ozel_dodge(dunya, p, pp: Vector2, b) -> int:
	var yerde: bool = p.is_on_floor()
	var zipla: int = A if yerde or jump_hold > 0 or p.velocity.y < 0.0 else 0
	match b.act:
		"tarama":      # ışının altına, patronun dibine koş
			return RIGHT if pp.x < b.pos.x - 96.0 else 0
		"dil":
			if b.adim == 1 and b.t < 14 or b.adim == 2 and b.t < 44:
				return DOWN if yerde else 0
		"kapan":
			if dunya.get_tree().get_nodes_in_group("dusman").any(func(h): return h is Hamle and h.resim == Hamle.KISKAC and h.yas < 70 and absf(h.global_position.x - pp.x) < 44.0):
				return zipla
		"zihin", "kiyamet":       # en öndeki halkanın boşluğuna git
			var on: Hamle = null
			for h in dunya.get_tree().get_nodes_in_group("dusman"):
				if h is Hamle and h.has_meta("bosluk") and h._son == 0 and b._halka_r(h) < (pp - h.global_position).length() + 6.0 and (on == null or h.yas > on.yas):
					on = h
			if on:
				var fark: float = float(on.get_meta("bosluk")) - pp.x
				return 0 if absf(fark) < 6.0 else RIGHT if fark > 0.0 else LEFT
		"yumruk", "cekic":
			for h in dunya.get_tree().get_nodes_in_group("dusman"):
				if h is Hamle and h.resim == Hamle.YUMRUK and h._son == 0:
					var u: float = h.global_position.x - pp.x
					if h.dokunus == 0 and u > 0.0 and u < 48.0:
						return zipla
					if h.dokunus > 0 and u < 24.0 and u > -80.0 and h.global_position.y < b.floor_y - 22.0:
						return DOWN if yerde else 0
		"dalga", "girdap":
			if dunya.get_tree().get_nodes_in_group("dusman").any(func(h): return h is Hamle and h.v == Vector2.ZERO and h._son == 0 and h.global_position.x > pp.x - 10.0 and h.global_position.x < pp.x + 42.0):
				return zipla | RIGHT
		"dikis":
			if b.adim == 2 and absf(b._giris_x - pp.x) < 36.0 and (b.target_x - pp.x) * (b._giris_x - pp.x) < 0.0:
				return zipla
		"yarma":
			if b.adim == 2 and absf(b.pos.x - pp.x) < 74.0 and p.atil_bekleme <= 0.0:
				return DASH | (LEFT if b.pos.x < pp.x else RIGHT)
		"bakis":
			if b.adim == 2 or b.adim == 1 and b.t < 40:
				return 0
		"deprem", "cig":
			if b.adim == 1 and b.t < 13:
				return zipla
		"direkler":
			if b.adim == 3 and b.t % 58 < 23 and b._direk_var() and pp.x > b._direk[0].global_position.x - 8.0 and pp.x < b._direk[1].global_position.x + 8.0:
				return zipla if b._ark_y() > b.floor_y - 16.0 else DOWN if yerde else 0
		"perde":
			if b.adim == 2:
				var isin_x: float = b.nokta(Vector2(118, 150)).x - pp.x
				if absf(isin_x) < 34.0 and p.atil_bekleme <= 0.0:
					return DASH | (RIGHT if isin_x > 0 else LEFT)
	# Zeminde haber veren ya da yolda olan nesneler: boş bir yere geç, duvarda zıpla / yat.
	var kotu: Array = []
	for h in dunya.get_tree().get_nodes_in_group("dusman"):
		if not h is Hamle or h._son > 0:
			continue
		var x: float = h.global_position.x
		if h._isin and h.v == Vector2.ZERO and absf(h.rotation + PI / 2.0) < 0.01:      # yürüyen ışık duvarı
			var d := x - pp.x
			if d > -20.0 and d < 34.0:
				if h.global_position.y > b.floor_y - 4.0:
					return A if yerde or jump_hold > 0 or p.velocity.y < 0.0 else 0
				return DOWN if yerde else 0
		elif h._isin:
			var kala: int = h.uyari - h.yas
			if absf(sin(h.rotation)) > 0.9:
				if kala < 44:
					kotu.append(Vector2(x - 14.0, x + 14.0))
			elif kala < 12:       # yatay ışın
				return zipla if h.global_position.y > b.floor_y - 16.0 else DOWN if yerde else 0
		elif h.has_meta("hedef"):
			kotu.append(Vector2(float(h.get_meta("hedef")) - 28.0, float(h.get_meta("hedef")) + 28.0))
		elif b.act == "kamci":
			if h.yas < 97:
				kotu.append(Vector2(x - 104.0, x + 16.0))
			elif x - pp.x > 0.0 and x - pp.x < 104.0:
				return zipla
		elif h.resim == Hamle.TUMSEK and h.dokunus == 1 or h.resim == Hamle.MERMI_BUZ and h.dokunus == 1:
			var yarim := 24.0 if h.resim == Hamle.TUMSEK else 52.0
			kotu.append(Vector2(x - yarim, x + yarim))
		elif h.govde_kutu.monitorable and h.v == Vector2.ZERO and h.kutu.end.y > -8.0 and h.kutu.size.x < 60.0:      # yerde duran tehlike
			kotu.append(Vector2(x + h.kutu.position.x - 9.0, x + h.kutu.end.x + 9.0))
		elif (h.uyari - h.yas > 0 and h.uyari - h.yas < 44) or b.act in ["ray", "hali"] and h.uyari > 9000 \
				or h.resim in [Hamle.MAYIN, Hamle.SPOR] and h.global_position.y > pp.y - 34.0 \
				or h.resim == Hamle.KAYA and not h.gecer:
			var gen: float = maxf(h.kutu.size.x / 2.0, h.r) + (24.0 if h.resim == Hamle.MAYIN else 14.0)
			kotu.append(Vector2(x - gen, x + gen))
	var guvenli := func(x: float) -> bool: return not kotu.any(func(k): return x > k.x and x < k.y)
	if b.act == "isinlan" and b.adim == 2:
		kotu.append(Vector2(b.target_x - 56.0, b.target_x + 56.0))
	if kotu.is_empty() or guvenli.call(pp.x):
		return -1
	for adim_ in range(1, 45):
		for yon in [-1, 1]:
			var x: float = pp.x + yon * adim_ * 4.0
			if x > dunya.cam.x + 12.0 and x < dunya.cam.x + Dunya.VIEW.x - 12.0 and guvenli.call(x):
				return LEFT if yon < 0 else RIGHT
	return -1


func _drake_dodge(dunya, p, pp: Vector2, b) -> int:
	if b.evre != 1 or not _plan("drake%d" % b.act_no):
		return -1
	match b.act:
		"piston":
			if b.adim >= 1 and b.adim <= 3 and p.is_on_floor():
				return DOWN
		"isir", "roket":
			if b.adim <= 2:
				for m in b.isaretler:
					if m.visible and absf(m.global_position.x + 11 - pp.x) < 30:
						var room: bool = pp.x - dunya.cam.x > 50
						return LEFT if room else RIGHT
	return -1


func _closest_enemy(dunya, pp: Vector2):
	var best = null
	var bd:= 1000000000.0
	for e in BotOrtak.dusmanlar(dunya):
		if not e.vurulabilir() or e.has_method("al"):
			continue
		var d: Vector2 = e.global_position - pp
		if d.x < -8 or d.x > 200:
			continue
		var dist := d.length()
		if dist < bd:
			bd = dist
			best = e
	return best


func _pit_ahead(dunya, p) -> bool:
	var x: float = p.global_position.x + 12
	var y: float = p.global_position.y + 3
	while y < dunya.cam.y + Dunya.VIEW.y + 32:
		var c: int = dunya.col_at(x, y)
		if c != 0:
			return dunya.asit and c == 4
		y += 16
	return true


func _wall_ahead(dunya, p) -> bool:
	var f: FizikKurucu = dunya.fizik
	var x: float = p.global_position.x + 14
	return f.kati_mi(floori(x) >> 4, floori(p.global_position.y - 14) >> 4) \
			or f.kati_mi(floori(x) >> 4, floori(p.global_position.y - 26) >> 4)


func _bullet_coming(dunya, pp: Vector2) -> bool:
	var liste := BotOrtak.mermiler(dunya)
	for e in BotOrtak.dusmanlar(dunya):
		if e.tur in ["grenade", "shockwave", "kaya_tasi"] or e is Hamle and e.govde_kutu.monitorable:
			liste.append(e)
	for e in liste:
		var d: Vector2 = e.global_position - pp
		var vx: float = BotOrtak.hiz(e).x if not (e is Dusman and e.tur == "shockwave") else (1.0 if e.attrs & 1 else -1.0)
		if absf(d.y) < 24 and absf(d.x) < 56 and signf(vx) == -signf(d.x):
			return true
	return false
