## Weather over a level (v2.0, header line "hava: kar" or "hava: kar 0:120"):
## snow falling and swaying, sand blown sideways, leaves drifting, sparks
## rising, rain (v5.1). Drawn over the level (under the HUD); the flakes move
## with the camera a little so they feel like they are in the scene. Only
## between the given columns (fading in and out at the ends); several ranges
## can be given: "hava: kar 0:100 172:260". Several kinds at once are
## separated with ";": "hava: yaprak 0:92; yagmur 92:168".
##
## v5.1 YAĞMUR: two layers of slanted streaks (far ones thinner and slower),
## splashes where the drops hit the ground or water, a faint grey veil and
## the sound of rain (louder the more of it shows). "yagmur simsek" adds a
## storm: now and then lightning flashes over the screen and thunder follows.
##
## v5.2 TİPİ ("hava: kar ...; tipi 18:44 64:96"): in those columns a light
## blizzard rises now and then (timing in Dunya.tipi_guc). While it builds
## the snow starts to fly sideways (the warning); while it blows, streaks of
## snow race across, a white veil (thicker on the windward side) hides the
## far side of the screen, the wind howls and pushes the player back.
class_name Hava
extends CanvasLayer

var level
var tur := "kar"
var bora := false
var simsek := false             # yağmurda şimşek ve gök gürültüsü
var araliklar: Array = []      # [x0, x1] in pixels; empty = everywhere
var parca: Array = []           # [x, y, vx, vy, phase, size, colour index]
var hamle := 0.0
var savrulma := 0.0

# Aynı görev karesi iki oyuncuda da aynı hava cephesini verir.
# Görsel rüzgâr, hareket fiziğinin tipi_guc değerini değiştirmez.
static func cephe(kare: float, faz: float) -> float:
	var t := kare/60.0 + faz
	return smoothstep(-0.48,0.82,0.72*sin(t*0.66)+0.28*sin(t*1.73+0.7))

func _hava11() -> void:
	hamle = 0.0
	savrulma = 0.0
	if Erisim.sakin() or tur in ["tipi","firtina"]:
		return
	var an := float(level.frame)
	if ProjectSettings.get_setting("physics/common/physics_interpolation",false):
		an += Engine.get_physics_interpolation_fraction()
	hamle = cephe(an,0.17*float(tur.length()))
	var hiz := 2.4 if tur == "yagmur" else (1.7 if tur == "kum" else 0.87)
	savrulma = -hiz*hamle

var _damla_payi := 0.0
var sicrama: Array = []         # yağmur: [world x, world y, age, size]
var rng := RandomNumberGenerator.new()
var cizim: Node2D
var _onceki_cam := Vector2.ZERO
var _simsek_t := 0.0            # kalan şimşek parlaması (s)
var _simsek_bekle := 6.0        # sonraki şimşeğe (s)
var _gok_bekle := -1.0          # şimşekten sonra gök gürültüsüne (s)
var _tipi_ipucu := false

const RENK := {
	"kar": [Color(1, 1, 1, 0.9), Color(0.85, 0.92, 1.0, 0.75), Color(0.7, 0.8, 0.95, 0.6)],
	"kum": [Color(0.95, 0.78, 0.5, 0.7), Color(0.85, 0.62, 0.36, 0.55), Color(1.0, 0.9, 0.7, 0.45)],
	"yaprak": [Color(0.42, 0.62, 0.25, 0.85), Color(0.6, 0.55, 0.2, 0.8), Color(0.3, 0.45, 0.2, 0.8)],
	"kivilcim": [Color(1.0, 0.9, 0.5, 0.95), Color(1.0, 0.55, 0.25, 0.85), Color(0.6, 0.85, 1.0, 0.8)],
	# yağmur: önde parlak, arkada soluk damlalar
	"yagmur": [Color(0.78, 0.86, 1.0, 0.55), Color(0.7, 0.8, 0.95, 0.38), Color(0.6, 0.7, 0.9, 0.22)],
	# tipi: savrulan kar çizgileri
	"tipi": [Color(1, 1, 1, 0.85), Color(0.9, 0.95, 1.0, 0.6), Color(0.8, 0.88, 1.0, 0.4)],
	# v5.4 kum fırtınası: savrulan kum çizgileri
	"firtina": [Color(1.0, 0.86, 0.6, 0.85), Color(0.92, 0.72, 0.46, 0.6), Color(0.8, 0.6, 0.38, 0.45)],
}
const YAGMUR_ACI := -0.2        # damlanın yatay / dikey hızı (rüzgâr sola)
const YAGMUR_PERDE := Color(0.32, 0.38, 0.5, 0.13)
const TIPI_PERDE := Color(0.9, 0.94, 1.0)
const FIRTINA_PERDE := Color(0.86, 0.62, 0.36)
const TIPI_PERDE_SOL := 0.14    # perdenin yoğunluğu: solda (rüzgâr altı)...
const TIPI_PERDE_SAG := 0.42    # ...sağda (rüzgârın geldiği yan)


func kur(lv, tanim: String) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	level = lv
	var p := tanim.split(" ", false)
	tur = p[0] if p.size() > 0 else "kar"
	for k in range(1, p.size()):
		if p[k].contains(":"):
			araliklar.append([float(p[k].get_slice(":", 0)) * 16.0, float(p[k].get_slice(":", 1)) * 16.0])
		elif p[k] == "simsek":
			simsek = true
	if tur == "bora":      # 12.51: yağmurlu fırtına; rüzgârı kum fırtınası gibi iter
		bora = true
		tur = "firtina"
	rng.seed = 11 + hash(tanim) % 97
	var n: int = {"kar": 90, "kum": 70, "yaprak": 26, "kivilcim": 40, "yagmur": 150, "tipi": 130, "firtina": 150}.get(tur, 60)
	for i in n:
		parca.append(_yeni(true))
	layer = 4
	cizim = Cizim.new()
	cizim.hava = self
	add_child(cizim)
	_simsek_bekle = rng.randf_range(3.0, 7.0)
	if tur == "yagmur" or tur == "tipi" or tur == "firtina":
		Ses.ortam(_ses_adi(), -60.0)


func _exit_tree() -> void:
	if tur == "yagmur" or tur == "tipi" or tur == "firtina":
		Ses.ortam_dur(_ses_adi())


func _ses_adi() -> String:
	return "tipi" if tur == "firtina" else tur


func _yeni(her_yer: bool) -> Array:
	var x := rng.randf_range(-20, Level.VIEW.x + 20)
	var y := rng.randf_range(-20, Level.VIEW.y) if her_yer else -8.0
	match tur:
		"kum":
			if not her_yer:
				x = Level.VIEW.x + 10
				y = rng.randf_range(0, Level.VIEW.y)
			return [x, y, -rng.randf_range(2.0, 4.5), rng.randf_range(-0.2, 0.3), rng.randf() * TAU, 1, rng.randi_range(0, 2)]
		"yaprak":
			return [x, y, rng.randf_range(-0.6, -0.1), rng.randf_range(0.3, 0.7), rng.randf() * TAU, 2, rng.randi_range(0, 2)]
		"kivilcim":
			if not her_yer:
				y = Level.VIEW.y + 6
			return [x, y, rng.randf_range(-0.3, 0.3), -rng.randf_range(0.4, 1.2), rng.randf() * TAU, 1, rng.randi_range(0, 2)]
		"yagmur":
			# katman: 0 önde (hızlı, uzun), 1 orta, 2 arkada (yavaş, kısa)
			var k := rng.randi_range(0, 2) if rng.randf() < 0.7 else 0
			var vy: float = [6.5, 5.2, 4.0][k] + rng.randf_range(-0.4, 0.4)
			if not her_yer:
				y = rng.randf_range(-30.0, -4.0)
				x = rng.randf_range(-10.0, Level.VIEW.x + 60.0)
			return [x, y, vy * YAGMUR_ACI, vy, 0.0, [9.0, 7.0, 5.0][k], k]
		"tipi", "firtina":
			# katman: 0 önde (hızlı, uzun), 2 arkada
			var k := rng.randi_range(0, 2)
			if not her_yer:
				x = Level.VIEW.x + rng.randf_range(4.0, 60.0)
				y = rng.randf_range(-10.0, Level.VIEW.y)
			var vx: float = -[9.0, 7.0, 5.0][k] - rng.randf_range(0.0, 1.5)
			return [x, y, vx, rng.randf_range(0.4, 1.4), rng.randf() * TAU, [10.0, 7.0, 4.0][k], k]
	return [x, y, rng.randf_range(-0.5, -0.1), rng.randf_range(0.5, 1.3), rng.randf() * TAU,
		2 if rng.randf() < 0.3 else 1, rng.randi_range(0, 2)]


## Tipi: şu anda ne kadar esiyor (ekranın ortasındaki yere göre, 0..1).
func tipi_esinti() -> float:
	if level == null or not level.has_method("tipi_guc"):
		return 0.0
	return level.tipi_guc(level.frame) * level.tipi_k(level.cam.x + Level.VIEW.x / 2.0)


## How much of the weather shows (fades over 6 tiles at the ends).
func guc() -> float:
	if level == null:
		return 0.0
	if araliklar.is_empty():
		return 1.0
	var x: float = level.cam.x + Level.VIEW.x / 2.0
	var g := 0.0
	for r in araliklar:
		g = maxf(g, clampf(minf(x - r[0], r[1] - x) / 96.0, 0.0, 1.0))
	return g


func _seyrek() -> float:
	return 1.0-hamle if not Erisim.sakin() else 0.0


func _process(delta: float) -> void:
	if level == null or not is_instance_valid(level):
		return
	var duruyor: bool = level.get("duraklatildi") == true
	if not duruyor:
		_hava11()
	if tur == "yagmur":
		# yağmurun sesi, ne kadarı görünüyorsa o kadar (duraklatınca kısık)
		var g := guc() * (0.35 if duruyor else 1.0)
		Ses.ortam_duzey("yagmur", linear_to_db(maxf(g, 0.001)) - 2.0 - 4.0*_seyrek())
	var esinti := tipi_esinti()
	if tur == "tipi" or tur == "firtina":
		# bölgede hafif bir uğultu, eserken yüksek
		var bolge: float = level.tipi_k(level.cam.x + Level.VIEW.x / 2.0)
		var g := bolge * (0.18 + 0.82 * esinti) * (0.35 if duruyor else 1.0)
		Ses.ortam_duzey("tipi", linear_to_db(maxf(g, 0.001)))
		if esinti > 0.5 and not _tipi_ipucu and level.get("hud") != null:
			_tipi_ipucu = true
			level.hud.not_goster("BORA! RÜZGÂR SENİ GERİ İTİYOR" if bora else "KUM FIRTINASI! RÜZGÂR SENİ GERİ İTİYOR" if tur == "firtina" \
					else "TİPİ! RÜZGÂR SENİ GERİ İTİYOR")
	if duruyor:
		return
	# hareketler karede değil saniyede (yüksek tazelemeli ekranda da aynı hız)
	var k := clampf(delta * 60.0, 0.0, 3.0)
	var cam: Vector2 = level.cam
	var d := (cam - _onceki_cam) * 0.6
	_onceki_cam = cam
	if d.length() > 40:
		d = Vector2.ZERO
	for i in parca.size():
		var p: Array = parca[i]
		var dk := d
		if tur == "yagmur":
			dk *= [1.0, 0.8, 0.55][p[6]]     # arkadaki damlalar daha az kayar
		else:
			p[4] += 0.05 * k
		p[0] += (p[2] + savrulma*(1.0-0.16*p[6]) + sin(p[4]) * (0.35 if tur == "kar" or tur == "yaprak" else 0.0)) * k - dk.x
		p[1] += p[3] * k - dk.y
		if (tur == "kar" or tur == "kum") and esinti > 0.0:
			# tipide kar da yana savrulur
			p[0] -= esinti * (3.0 + p[6]) * k
			p[1] -= esinti * 0.4 * k
		var cik: bool = p[1] > Level.VIEW.y + 8 or p[1] < -32 or p[0] < -24 or p[0] > Level.VIEW.x + 64
		if cik:
			parca[i] = _yeni(false)
			if tur == "kar" or tur == "yaprak":
				parca[i][0] = rng.randf_range(-20, Level.VIEW.x + 40)
	if tur == "yagmur":
		_sicramalar(k, delta)
		if simsek:
			_simsek_adim(delta)
	cizim.queue_redraw()


## Damlaların yere (ya da suya) çarptığı yerde küçük sıçramalar.
func _sicramalar(k: float, delta: float) -> void:
	for s in sicrama:
		s[2] += delta
	sicrama = sicrama.filter(func(s): return s[2] < 0.22)
	var f = level.get("fizik")
	if f == null:
		return
	# Her çizimde yuvarlamak 120 Hz ekranda 180 yerine 240 damla üretirdi.
	_damla_payi += 3.0 * guc() * k * (1.0 - 0.55*_seyrek())
	var n := floori(_damla_payi)
	_damla_payi -= n
	for i in n:
		var wx: float = level.cam.x + rng.randf_range(0.0, Level.VIEW.x)
		var wy: float = f.zemin_y(wx, level.cam.y + rng.randf_range(0.0, 40.0))
		if wy < INF and wy < level.cam.y + Level.VIEW.y and sicrama.size() < 60:
			sicrama.append([wx, wy, 0.0, rng.randf_range(0.7, 1.3)])


func _simsek_adim(delta: float) -> void:
	if _simsek_t > 0.0:
		_simsek_t -= delta
	if _gok_bekle >= 0.0:
		_gok_bekle -= delta
		if _gok_bekle < 0.0 and guc() > 0.3:
			Ses.play("gok_gurultusu")
	_simsek_bekle -= delta
	if _simsek_bekle <= 0.0:
		_simsek_bekle = rng.randf_range(7.0, 15.0)
		if guc() > 0.3:
			_simsek_t = 0.45
			_gok_bekle = rng.randf_range(0.25, 1.0)


## Şimşeğin parlaklığı: iki kez çakar, sonra söner.
func simsek_isigi() -> float:
	if _simsek_t <= 0.0:
		return 0.0
	var t := 0.45 - _simsek_t
	# v5.32: ARKA PLAN EFEKTLERİ: SAKİN: çift çakma yok, tek yumuşak ve sönük parıltı;
	# EKRAN FLAŞLARI da tam ekran şimşeği kısar (KAPALI: yalnız gök gürültüsü)
	if Erisim.sakin():
		return 0.14 * sin(t / 0.45 * PI) * Erisim.flas_carpan()
	var k := Erisim.flas_carpan()
	if t < 0.06:
		return 0.55 * k
	if t < 0.12:
		return 0.1 * k
	if t < 0.18:
		return 0.42 * k
	return 0.42 * (1.0 - (t - 0.18) / 0.27) * k


class Cizim extends Node2D:
	var hava: Hava

	func _draw() -> void:
		if hava.tur == "tipi" or hava.tur == "firtina":
			_tipi(hava.tipi_esinti(), Hava.RENK["yagmur" if hava.bora else hava.tur])
			return
		var a := hava.guc()
		if a <= 0.0:
			return
		if hava.hamle>0.0 and not Erisim.sakin():
			_sis(a*hava.hamle)
		a *= 1.0 - 0.39*hava._seyrek()
		var renk: Array = Hava.RENK.get(hava.tur, Hava.RENK.kar)
		if hava.tur == "yagmur":
			_yagmur(a, renk)
			return

		# v3.0 HD-2D: soft round flakes, streaks and leaves at screen resolution
		if HDIsik.hd() and Ekran.ic > 1:
			for p in hava.parca:
				var c: Color = renk[p[6]]
				c.a *= a
				var s: float = float(p[5])
				var q := Vector2(p[0], p[1])
				match hava.tur:
					"kum":
						draw_line(q, q + Vector2(3.5, 0.4), c, 0.6)
					"yaprak":
						var d := Vector2.from_angle(p[4]) * 1.3
						draw_line(q - d, q + d, c, 1.1)
					"kivilcim":
						var c2 := c
						c2.a *= 0.35
						draw_circle(q, s * 0.9, c2)
						draw_circle(q, s * 0.35, c)
					_:
						draw_circle(q, s * 0.55, c)
			return
		for p in hava.parca:
			var c: Color = renk[p[6]]
			c.a *= a
			var s: int = p[5]
			if hava.tur == "kum":
				draw_rect(Rect2(floorf(p[0]), floorf(p[1]), 3, 1), c)
			elif hava.tur == "yaprak":
				draw_rect(Rect2(floorf(p[0]), floorf(p[1]), 2, 1 + int(sin(p[4]) > 0)), c)
			else:
				draw_rect(Rect2(floorf(p[0]), floorf(p[1]), s, s), c)

	# Sürüklenen ince sis katmanları. Saydam üst sınırın altında, HUD'dan önce çizilir.
	func _sis(guc: float) -> void:
		if Ayar.etkin_kalite()==0 or hava.tur=="kivilcim":
			return
		var ton := Color("ffe0a0") if hava.tur=="kum" else Color("c0ddfa")
		var zaman := float(hava.level.frame)/60.0
		for i in 3:
			var x := fposmod(227.0*i-zaman*(18.0+i*7.0)-hava.level.cam.x*0.12,Level.VIEW.x+380.0)-190.0
			var y := Level.VIEW.y*(0.25+i*0.29)+sin(zaman+i)*8.0
			var merkez := Vector2(x,y)
			var uc := Vector2(185,0)
			var kalin := Vector2(0,14+i*4)
			var soluk := Color(ton,0.0)
			var dolu := Color(ton,guc*(0.13 if hava.tur=="kum" else 0.09))
			for yan in [-1.0,1.0]:
				draw_polygon(PackedVector2Array([merkez-uc,merkez+kalin*float(yan),merkez]),PackedColorArray([soluk,soluk,dolu]))
				draw_polygon(PackedVector2Array([merkez+uc,merkez+kalin*float(yan),merkez]),PackedColorArray([soluk,soluk,dolu]))

	func _yagmur(a: float, renk: Array) -> void:
		var perde := Hava.YAGMUR_PERDE
		perde.a *= a
		draw_rect(Rect2(Vector2.ZERO, Level.VIEW), perde)
		var hd := HDIsik.hd() and Ekran.ic > 1
		# arkadan öne: önce soluk katman
		for katman in [2, 1, 0]:
			for p in hava.parca:
				if p[6] != katman:
					continue
				var c: Color = renk[katman]
				c.a *= a
				var q := Vector2(p[0], p[1])
				var yon := Vector2(p[2]+hava.savrulma*(1.0-0.16*katman), p[3]).normalized() * float(p[5])
				if hd:
					draw_line(q, q + yon, c, 0.7 if katman == 0 else 0.5)
				else:
					# piksel görünüm: kısa dik çizgiler
					draw_rect(Rect2(floorf(q.x), floorf(q.y), 1, float(p[5]) * 0.6), c)
		var cam: Vector2 = hava.level.cam
		for s in hava.sicrama:
			var t: float = s[2] / 0.22
			var q := Vector2(s[0], s[1]) - cam
			var c := Color(0.8, 0.88, 1.0, 0.6 * (1.0 - t) * a)
			var w: float = (1.5 + 3.0 * t) * float(s[3])
			var h: float = 2.5 * sin(t * PI) * float(s[3])
			if hd:
				draw_line(q + Vector2(-w, 0), q + Vector2(-w * 0.6, -h), c, 0.7)
				draw_line(q + Vector2(w, 0), q + Vector2(w * 0.6, -h), c, 0.7)
				draw_line(q + Vector2(-w * 0.5, 0.5), q + Vector2(w * 0.5, 0.5), Color(c, c.a * 0.5), 0.6)
			else:
				draw_rect(Rect2(floorf(q.x - w), floorf(q.y - h), 1, 1), c)
				draw_rect(Rect2(floorf(q.x + w), floorf(q.y - h), 1, 1), c)
		var l := hava.simsek_isigi()
		if l > 0.0:
			draw_rect(Rect2(Vector2.ZERO, Level.VIEW), Color(0.85, 0.9, 1.0, l * a))

	func _tipi(a: float, renk: Array) -> void:
		if a <= 0.0:
			return
		# perde: rüzgârın geldiği sağ yanda daha kalın (uzak görünmez)
		var perde := Hava.YAGMUR_PERDE if hava.bora else Hava.FIRTINA_PERDE if hava.tur == "firtina" else Hava.TIPI_PERDE
		var kat := 1.25 if hava.tur == "firtina" else 1.0
		var sol := perde
		sol.a = Hava.TIPI_PERDE_SOL * a * kat
		var sag := perde
		sag.a = Hava.TIPI_PERDE_SAG * a * kat
		var v := Level.VIEW
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(v.x, 0), v, Vector2(0, v.y)]),
			PackedColorArray([sol, sag, sag, sol]))
		var hd := HDIsik.hd() and Ekran.ic > 1
		for katman in [2, 1, 0]:
			for p in hava.parca:
				if p[6] != katman:
					continue
				var c: Color = renk[katman]
				c.a *= a
				var q := Vector2(p[0], p[1])
				var boy: float = float(p[5]) * (0.5 + 0.5 * a)
				if hd:
					draw_line(q, q + Vector2(boy, -boy * 0.12), c, 0.9 if katman == 0 else 0.6)
				else:
					draw_rect(Rect2(floorf(q.x), floorf(q.y), ceilf(boy * 0.7), 1), c)
