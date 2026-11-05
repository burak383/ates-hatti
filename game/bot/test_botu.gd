## Test bot (v1.9.3, --test-botu): plays every level from start to finish in
## place of the player, so that bugs can be found without playing.
##
## Moving: BotHarita works out the way to the end of the level; each move is
## first tried on BotFizik (the copy of the player's movement) from where the
## player really stands, and only done when the copy lands where it should.
## Fighting: fires all the time, aims at the nearest enemy, stops in front of
## enemies that take several hits; bosses and mid-bosses are fought the way
## TestPilotu (the older test pilot) does it.
## When it cannot get on for a long time it reports it (Denetci) and moves
## the player further along the way, so the rest of the level is still tested.
class_name TestBotu
extends RefCounted

const A := Player.A
const B := Player.B
const UP := Player.UP
const DOWN := Player.DOWN
const LEFT := Player.LEFT
const RIGHT := Player.RIGHT
const DASH := Player.DASH
const START := Player.START

const TAKILMA_KARE := 1500     # no progress for 25 s: stuck
const DUSMAN_BEKLE := 150      # frames standing in front of one enemy at most
const DAR_PENCERE := 16        # a take-off spot narrower than this (px) is hard on a pad

var pilot: TestPilotu
var denetci                    # Denetci (reports)
var harita: BotHarita
var lv = null
var t := 0
var plan: Array = []
var plan_bas := -1             # the place the plan starts from
var yapilan = null             # the move being done: {"e", "k", "bas", "iz"}
var _onceki_a := false
var _onceki_b := false     # v4.0: fire held last frame (the vent needs a fresh press)
var _bekle := 0                # frames waited for a move to work (flickering platforms)
var en_iyi_kalan := INF        # progress: least cost left to the end so far
var son_ilerleme := 0
var yol_yok_kare := 0
var _dusman_bekle := {}        # enemy id -> frames spent shooting at it
var fizik_farki := 0           # frames where the real player and the copy differed
var dar_adaylar: Array = []    # jumps done with a narrow take-off spot (Denetci checks them)
var _pencere_bakildi := {}
var iz_yaz := OS.get_cmdline_user_args().has("--bot-iz")   # debug: print every move
var _iz_aralik: Array = []     # --bot-iz-kare A,B: also every frame from A to B
var _frame := -1
var _last := 0


## v3.6 co-op: which player this bot plays (1 or 2)
var no := 1:
	set(v):
		no = v
		if pilot:
			pilot.no = v


func _oyuncu(level) -> Player:
	return level.player2 if no == 2 and level.player2 else level.player


func _init(seed_value := 1) -> void:
	pilot = TestPilotu.new(seed_value, 0.6)
	var a := OS.get_cmdline_user_args()
	var i := a.find("--bot-iz-kare")
	if i >= 0 and i + 1 < a.size():
		_iz_aralik = Array(a[i + 1].split(",")).map(func(v): return int(v))


func input(level) -> int:
	var f := Engine.get_physics_frames()
	if f == _frame:
		return _last
	_frame = f
	_last = _karar(level)
	# v4.0: a locked gun: let go of fire, press it once in the vent window
	var p = _oyuncu(level) if level != null and is_instance_valid(level) else null
	if p != null and p.isi_kilit > 0:
		_last &= ~B
		var m: float = p.isi_isaret()
		var orta: float = (p.isi_pencere.x + p.isi_pencere.y) / 2.0
		if not _onceki_b and absf(m - orta) < 0.03:
			_last |= B
	_onceki_b = (_last & B) != 0
	_onceki_a = (_last & A) != 0
	return _last


func _karar(level) -> int:
	t += 1
	if level == null or not is_instance_valid(level) or _oyuncu(level) == null or level.done:
		return START if t % 30 < 2 else 0
	if level != lv:
		_yeni_bolum(level)
	var p: Player = _oyuncu(level)
	if p.state != 2:
		# dying is no progress: dying again and again at one place is stuck
		yapilan = null
		plan = []
		return 0
	# bosses and mid-bosses: the test pilot's way of fighting them
	if level.boss != null and is_instance_valid(level.boss) and level.boss.hp > 0:
		son_ilerleme = t
		yapilan = null
		plan = []
		return pilot._decide(level)
	if p.pos.x >= harita.hedef_x:
		son_ilerleme = t
		return pilot._decide(level)
	# v2.0: a signal gantry coming over the train roof: lie down and wait
	if p.jump_status == 0 and yapilan == null and _kiris_geliyor(level, p):
		son_ilerleme = t
		return DOWN | (B if t & 2 else 0)
	var bits := _yuru(level, p)
	var hareket := bits
	bits = _savas(level, p, bits)
	if yapilan != null and yapilan.e.tip == "tirman":
		bits = (bits & B) | int(yapilan.e.yon)   # v3.6: only fire while climbing
	_takilma(level, p)
	if iz_yaz and _iz_aralik.size() == 2 and level.frame >= _iz_aralik[0] and level.frame <= _iz_aralik[1]:
		print("BOT %d x=%.2f y=%.2f js=%d hareket=%d bits=%d plan=%s yapilan=%s" % [level.frame, p.pos.x, p.pos.y,
			p.jump_status, hareket, bits, str(plan.map(func(e): return [e.tip, e.to])) if plan.size() < 4 else "%d hamle" % plan.size(),
			"evet" if yapilan != null else "-"])
	return bits


func _kiris_geliyor(level, p: Player) -> bool:
	for e in level.enemies:
		if e.kind() != "kiris" or e.removed:
			continue
		if e.routine == 1 or (e.routine == 2 and e.pos.x > p.pos.x - 30.0):
			return true
	return false


func _yeni_bolum(level) -> void:
	lv = level
	harita = BotHarita.new(level)
	harita.hedef_x = _hedef(level)
	plan = []
	yapilan = null
	en_iyi_kalan = INF
	son_ilerleme = t
	_dusman_bekle = {}
	fizik_farki = 0
	dar_adaylar = []
	_pencere_bakildi = {}


## Where the bot is going: the boss's arena (it comes on screen there), or
## the end of the level.
func _hedef(level) -> float:
	var bx := -1.0
	for s in level.spawns:
		if str(s.type).begins_with("boss_") and s.type != "boss_gun":
			bx = maxf(bx, s.pos.x)
	if bx > 0:
		return bx - 150.0
	if level.end_x > 0:
		return level.end_x
	return level.level_size.x - 48.0


# -------------------------------------------------------------- moving --

func _yuru(level, p: Player) -> int:
	if yapilan != null:
		return _hamle_devam(level, p)
	if p.tirman:
		return A          # v3.6: grabbed a ladder by accident (aiming up): let go
	if p.jump_status != 0:
		if not plan.is_empty() and plan[0].tip == "dus":
			# walked off the ledge as planned: the rest of the move in the air
			_dus_basladi(plan[0], plan_bas)
			return _hamle_devam(level, p)
		# in the air without a plan (spawned, pushed, slipped off): steer
		# to the best place it can still land on
		return _havada(level, p)
	var k := harita.dugum(p.pos.x, p.pos.y)
	if not plan.is_empty() and plan_bas != k and k == plan[0].to:
		_ilerle(k)
	if plan.is_empty() or plan_bas != k:
		_planla(k)
	if plan.is_empty():
		if harita.dugumler[k].x >= harita.hedef_x:
			return pilot._decide(level)   # already where the boss comes
		return _yol_yok(level, p)
	var e: Dictionary = plan[0]
	match e.tip:
		"yuru":
			return e.yon
		"dus":
			return e.yon
		"tirman":
			# v3.6: to the ladder's column, then hold up / down on it
			var dxm: float = e.kalkis - p.pos.x
			if absf(dxm) > 1.0:
				return RIGHT if dxm > 0 else LEFT
			yapilan = {"e": e, "k": 0, "bas": k}
			return e.yon
		_:
			var dx: float = e.kalkis - p.pos.x
			# close to the take-off point: try the move from here on the copy
			# every frame (the real player is often a fraction of a pixel off)
			if absf(dx) <= 6.0 and not _onceki_a:
				var f := BotFizik.new().oyuncudan(level, p)
				f.ctrl = 0
				f.iz_tut = true
				var n := f.oyna(e.plan, 220)
				if n >= 0 and harita.dugum(f.x, f.y) == e.to:
					_pencere_bak(level, p, k, e)
					if iz_yaz:
						print("BOT %d hamle %s x=%.2f y=%.2f -> %d (%s) plan=%s" % [level.frame, e.tip, p.pos.x, p.pos.y, e.to, str(e.inis), str(e.plan)])
					yapilan = {"e": e, "k": 0, "bas": k, "iz": f.iz}
					_bekle = 0
					return _hamle_devam(level, p)
			if absf(dx) > 0.5:
				var yon := RIGHT if dx > 0 else LEFT
				if not _kenardan_duser(level, p, yon):
					return yon
			if _onceki_a:
				return 0      # jump needs the button to be pressed again
			# not now (a flickering platform is away, the screen's edge...)
			_bekle += 1
			if _bekle > 200:
				_bekle = 0
				_ceza(k, e.to, 400.0)
				plan = []
			return 0


var kalan := 0.0              # cost of the plan left


## How wide the take-off spot of this jump is; a narrow one (and not a dash)
## is noted with a screenshot of the place, Denetci decides at the end of
## the level whether the way on needs it.
func _pencere_bak(level, p: Player, k: int, e: Dictionary) -> void:
	if e.tip != "zipla" or e.atil:
		return
	var key := "%d>%d" % [k, e.to]
	if _pencere_bakildi.has(key):
		return
	_pencere_bakildi[key] = true
	var pw := harita.pencere(e, k)
	var w: int = pw.w
	if iz_yaz:
		print("BOT pencere %s x=%.1f -> %d: %d px%s" % [e.tip, e.kalkis, e.to, w, " (iska oldurur)" if pw.olumcul else ""])
	if w < DAR_PENCERE:
		dar_adaylar.append({"bas": k, "e": e, "w": w, "olumcul": pw.olumcul, "y": p.pos.y, "kare": level.frame,
			"resim": denetci._ekran_resmi(level) if denetci else ""})


## True when a step or two that way walks off the ledge (or kills).
func _kenardan_duser(level, p: Player, yon: int) -> bool:
	var f := BotFizik.new().oyuncudan(level, p)
	f.adim(yon)
	f.adim(yon)
	return f.js != 0 or f.olum != ""


## Falling without a plan: try keeping on, turning, or an air dash on the
## copy and pick what lands closest to the way on (alive).
func _havada(level, p: Player) -> int:
	var secenek := [[[0, 0]], [[0, LEFT]], [[0, RIGHT]]]
	if not p.air_dash_used and p.dash_cool == 0 and p.dash_timer == 0:
		secenek.append([[0, LEFT | DASH], [1, LEFT]])
		secenek.append([[0, RIGHT | DASH], [1, RIGHT]])
	var en_iyi = null
	var en_iyi_puan := INF
	for pl in secenek:
		var f := BotFizik.new().oyuncudan(level, p)
		var n := f.oyna(pl, 240)
		if n < 0:
			continue
		var puan: float = maxf(0.0, harita.hedef_x - f.x) + n * 0.2
		if puan < en_iyi_puan:
			en_iyi_puan = puan
			en_iyi = {"tip": "kurtar", "plan": pl, "to": harita.dugum(f.x, f.y)}
	if en_iyi == null:
		return 0
	plan = []
	yapilan = {"e": en_iyi, "k": 0, "bas": -1}
	return _hamle_devam(level, p)


func _planla(k: int) -> void:
	plan = harita.yol(k)
	plan_bas = k
	kalan = 0.0
	for e in plan:
		kalan += e.maliyet
	if not plan.is_empty():
		yol_yok_kare = 0
		_ilerleme_bak()


## The first move of the plan is done: on to the next.
func _ilerle(k: int) -> void:
	kalan -= plan[0].maliyet
	plan.pop_front()
	plan_bas = k
	_ilerleme_bak()


func _ilerleme_bak() -> void:
	if kalan < en_iyi_kalan - 8.0:
		en_iyi_kalan = kalan
		son_ilerleme = t


func _hamle_devam(level, p: Player) -> int:
	var y: Dictionary = yapilan
	var e: Dictionary = y.e
	var bits := 0
	if e.tip == "yuru":
		yapilan = null
		return e.yon
	# compare with the copy's frame-by-frame prediction
	var j: int = y.k
	if y.has("iz") and j >= 1 and j - 1 < y.iz.size():
		var beklenen: Vector2 = y.iz[j - 1]
		if beklenen.distance_to(p.pos) > 0.6:
			fizik_farki += 1
			if denetci:
				denetci.fizik_farki(lv, beklenen, p.pos, e)
			if iz_yaz:
				print("BOT %d FIZIK FARKI beklenen %s gercek %s (k=%d)" % [lv.frame, str(beklenen), str(p.pos), j])
			y.erase("iz")
	var plan_: Array = e.plan if e.has("plan") else []
	for s in plan_:
		if s[0] <= y.k:
			bits = s[1]
	y.k += 1
	# landed: the move is over
	if y.k > 2 and p.jump_status == 0 and p.dash_timer == 0 and not p.tirman:
		var simdi := harita.dugum(p.pos.x, p.pos.y)
		if iz_yaz:
			print("BOT %d indi x=%.2f y=%.2f dugum %d hedef %d" % [lv.frame, p.pos.x, p.pos.y, simdi, e.to])
		yapilan = null
		if simdi == e.to and not plan.is_empty() and plan[0].to == e.to:
			_ilerle(simdi)
		else:
			if simdi != e.to:
				_ceza(y.bas, e.to, 250.0)
			plan = []
		return 0
	if y.k > (900 if e.tip == "tirman" else 260):
		yapilan = null
		plan = []
	return bits


## Walked off a ledge: the move ("dus") goes on in the air.
func _dus_basladi(e: Dictionary, k: int) -> void:
	var plan_: Array = [[0, e.yon]]
	for h in e.hava:
		plan_.append(h)
	yapilan = {"e": {"tip": "dus", "plan": plan_, "to": e.to}, "k": 0, "bas": k}


func _ceza(a: int, b: int, c: float) -> void:
	var key := "%d>%d" % [a, b]
	harita.ceza[key] = float(harita.ceza.get(key, 0.0)) + c


## No way to the end from here (a dead end - or a gap in the bot's moves).
func _yol_yok(level, p: Player) -> int:
	yol_yok_kare += 1
	if yol_yok_kare == 1 and denetci:
		denetci.bulgu(level, "YOL BULUNAMADI", 2,
			"Bot buradan bölüm sonuna giden bir yol bulamadı (çıkmaz yer ya da ulaşılamayan bölge olabilir).",
			p.pos)
	if yol_yok_kare > 240:
		_isinla(level, p, "yol bulunamadı")
		yol_yok_kare = 0
		return 0
	return pilot._decide(level)


# ------------------------------------------------------------ fighting --

func _savas(level, p: Player, bits: int) -> int:
	var basiyor_a := (bits & A) != 0
	if t & 2:
		bits |= B
	var hedef = _en_yakin(level, p)
	if hedef == null:
		return bits
	var d: Vector2 = hedef.pos - p.pos
	var su := p.surface == 4
	if not basiyor_a:
		if d.y < -28:
			bits |= UP
		elif d.y > 28 and not su and (bits & (LEFT | RIGHT) or p.jump_status != 0):
			bits |= DOWN
	# stand and shoot at an enemy that takes several hits, when it is ahead
	if yapilan == null and p.jump_status == 0 and not basiyor_a and absf(d.y) < 40 and absf(d.x) < 120:
		var yon_sag := d.x > 0
		var bakiyor := (not p.facing_left) == yon_sag
		var id: int = hedef.get_instance_id()
		var sure: int = _dusman_bekle.get(id, 0)
		if bakiyor and hedef.hp > 1 and hedef.hp < 0xf0 and sure < DUSMAN_BEKLE:
			_dusman_bekle[id] = sure + 1
			son_ilerleme += 1   # waiting here is not being stuck
			bits &= ~(LEFT | RIGHT)
	return bits


func _en_yakin(level, p: Player):
	var best = null
	var bd := 1e9
	for e in level.enemies:
		if e.dying or e.bullets_pass or e.removed or e is EnemyBullet or e.has_method("picked_up"):
			continue
		if e.hp >= 0xf0:
			continue
		var s: Vector2 = e.pos - level.cam
		if s.x < 0 or s.x > Level.VIEW.x or s.y < -16 or s.y > Level.VIEW.y + 16:
			continue
		var dist: float = (e.pos - p.pos).length()
		if dist < bd:
			bd = dist
			best = e
	return best


# ---------------------------------------------------------- not stuck --

func _takilma(level, p: Player) -> void:
	if t - son_ilerleme < TAKILMA_KARE:
		return
	if denetci:
		var neden := "Harita, kamera ya da bir engel oyuncuyu durduruyor olabilir (ya da bot bu geçişi beceremiyor)."
		var sx: float = p.pos.x - level.cam.x
		if sx >= Level.VIEW.x - 0x14 - 2:
			neden = "Oyuncu ekranın sağ kenarına dayanmış ama kamera ilerlemiyor (kamera durağı ya da kilit açılmıyor)."
		elif sx <= 0x14 + 2:
			neden = "Oyuncu ekranın sol kenarına dayanmış; geri dönmesi gereken bir yol olabilir (kamera geri gitmez)."
		denetci.bulgu(level, "İLERLEYEMEDİ", 2,
			"Bot burada %d saniye boyunca ilerleyemedi. %s" % [TAKILMA_KARE / 60, neden], p.pos)
	_isinla(level, p, "takıldı")


## Moves the player some way further along the plan (or to the next ground
## to the right) so that the rest of the level can still be tested.
func _isinla(level, p: Player, neden: String) -> void:
	var to := Vector2(-1, -1)
	if plan.size() > 3:
		to = plan[mini(5, plan.size() - 1)].inis
	if to.x < 0:
		to = _sagdaki_zemin(level, p.pos.x + 64.0)
	if to.x < 0:
		return
	if denetci:
		denetci.isinlandi(level, p.pos, to, neden)
	level.isinla(to + Vector2(0, -4), p)
	yapilan = null
	plan = []
	en_iyi_kalan = INF
	son_ilerleme = t


func _sagdaki_zemin(level, x0: float) -> Vector2:
	var cx0 := floori(x0 / 16.0)
	var p: Player = _oyuncu(level)
	var en_iyi := Vector2(-1, -1)
	var en_iyi_d := 1e9
	for cx in range(cx0, mini(cx0 + 20, level.gw)):
		for cy in range(1, level.gh):
			var c: int = level.col_at(cx * 16 + 8, cy * 16 + 8)
			var ust: int = level.col_at(cx * 16 + 8, cy * 16 - 8)
			var ust2: int = level.col_at(cx * 16 + 8, cy * 16 - 24)
			if c != 0 and not (level.asit and c == 4) and ust == 0 and ust2 == 0 \
					and not level.lav_mi(Vector2(cx * 16 + 8, cy * 16 - 2)):
				var pt := Vector2(cx * 16 + 8, cy * 16 - Player.LANDING_TEST + 2)
				var d := absf(pt.y - p.pos.y) + (cx - cx0) * 4.0
				if d < en_iyi_d:
					en_iyi_d = d
					en_iyi = pt
		if en_iyi.x >= 0 and cx > cx0 + 2:
			break
	return en_iyi
