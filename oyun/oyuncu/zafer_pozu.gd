## 13.5: kahramanların zafer pozları. Bölüm bitince oyuncunun üstünde (OyuncuGorunum), mağazada kahramanın
## sayfasında (Tanitim) oynar. Var olan karelerle kurulur; yalnız çizimdir, oyunun hesabına dokunmaz.
class_name ZaferPozu
extends Node2D

const SURE := 136
const TARET := Vector2(27, 0)
const NAMLU := Vector2(-6, -57)     # yukarı kalkmış tüfeğin ucu
## Kahraman -> [atış anları], tüfek sesi bu karelerde çalınır
const ATIS := {"komando": [20, 36, 52], "muhendis": [48, 62, 76, 90], "oncu07": [46], "kizil": [10, 32]}

var kim := "komando"
var t := 0
var sola := false
var renk := Color.WHITE
var _kilic: KilicSavur
var _taret: Taret


## Mühendis'in kurduğu taret; oyundaki taretin boyasını taşır.
class Taret extends Node2D:
	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		show_behind_parent = true
		material = ShaderMaterial.new()
		material.shader = preload("res://oyun/oyuncu/hd_komando.gdshader")
		Gorunum.giydir(material, "muhendis")

	func _draw() -> void:
		var z: ZaferPozu = get_parent()
		var k := clampf((z.t - 14) / 16.0, 0.0, 1.0)
		if k > 0.0:
			var yer := z._x(TARET)
			var aci := lerpf(0.0, -PI * 0.5, smoothstep(32.0, 46.0, z.t))
			KahramanParca.ciz(self, "taret_govde", Transform2D(0.0, Vector2(1.0, k), 0.0, yer))
			KahramanParca.ciz(self, "taret_namlu", Transform2D(PI - aci if z.sola else aci, Vector2(k, -k if z.sola else k), 0.0, yer + KurulanTaret.NAMLU * k))


## Kahramanın `t`. karesi: çizilecek poz, ayakların kayması, saydamlık ve dönüklük (true: arkasını döner).
func _poz() -> Array:
	match kim:
		"komando":
			var geri := ATIS.komando.any(func(a: int) -> bool: return t >= a and t < a + 4)
			return [8 if t < 10 else (10 if t < 70 else 9), Vector2(0, 1.5 if geri else 0.0), 1.0, false]
		"hayalet":
			return [8 if t < 44 or t > 80 else 11, Vector2.ZERO, clampf(1.0 - (t - 12) / 14.0, 0.0, 1.0) if t < 44 else clampf((t - 44) / 14.0, 0.0, 1.0), t >= 44 and t <= 80]
		"muhendis":
			return [11 if t < 38 else 9, Vector2.ZERO, 1.0, false]
		"mavi":
			for z: Array in [[8, 26, 20.0], [40, 32, 28.0]]:      # iki sıçrayış: başlangıç, süre, yükseklik
				var k: float = (t - z[0]) / float(z[1])
				if k >= 0.0 and k < 1.0:
					return [12 if k < 0.5 else 13, Vector2(0, -4.0 * z[2] * k * (1.0 - k)), 1.0, false]
			return [8 if t < 72 else 10, Vector2.ZERO, 1.0, false]
		"kamuflaj":
			return [14 if t < 18 else (11 if t < 38 else 9), Vector2.ZERO, 1.0, false]
		"mor":
			var h := smoothstep(8.0, 40.0, t) * (1.0 - smoothstep(100.0, 118.0, t))
			return [12 if h > 0.05 else 8, Vector2(0, -16.0 * h + sin(t * 0.12) * 1.5 * h), 1.0, false]
		"oncu07":
			return [8 if t < 40 else 10, Vector2(0, 1.5 if t >= 46 and t < 51 else 0.0), 1.0, t < 40 and t / 8 % 2 == 1]
		"kizil":
			return [8, Vector2.ZERO, 1.0, t >= 30 and t < 46]
	return [10, Vector2.ZERO, 1.0, false]


## Kahramanı `t_`. kareye getirir; `hd`: kahramanın HD çizimi, ayakları bu düğümün sıfırındadır.
func uygula(hd: Sprite2D, kim_: String, t_: int, sola_: bool) -> void:
	kim = kim_
	t = t_
	renk = Gorunum.isik_rengi(1) if kim == "komando" else Color(Gorunum.VURGU.get(kim, "ffffff"))
	if Erisim.sakin():      # hareket ve parlama istemeyen oyuncu: yalnız silah havada
		hd._kare(10, sola_)
		return
	var p := _poz()
	sola = sola_ != p[3]
	hd.kilic_elde = kim == "kizil"
	hd._kare(p[0], sola)
	hd.position += p[1]
	hd.modulate.a *= p[2]
	if kim == "kizil":
		_kilic_tut()
	if kim == "muhendis" and not _taret:
		_taret = Taret.new()
		add_child(_taret)
	if is_instance_valid(_kilic):      # hazırlıkta başka kahramana geçilince kılıç kalmasın
		_kilic.visible = kim == "kizil"
	if _taret:
		_taret.visible = kim == "muhendis"
		_taret.queue_redraw()
	queue_redraw()


## Kızıl Muhafız iki kez savurur, sonra kılıcı havada tutar.
func _kilic_tut() -> void:
	if not is_instance_valid(_kilic) or _kilic.is_queued_for_deletion():
		_kilic = KilicSavur.yeni(sola)
		_kilic.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(_kilic)
	_kilic.sol = sola
	_kilic.t = 0
	for a: int in ATIS.kizil:
		if t >= a:
			_kilic.t = clampi(t - a, 0, 9)
	_kilic.dik = t >= 52
	if _kilic.dik:
		_kilic.t = 1
	_kilic.queue_redraw()
	_kilic.get_child(0).queue_redraw()


func _x(p: Vector2) -> Vector2:
	return Vector2(-p.x if sola else p.x, p.y)


# ------------------------------------------------------------------ ışıklar --

## `an` karesinde `p` noktasından saçılıp düşen kıvılcımlar.
func _sacil(an: int, p: Vector2, c: Color, n := 24, guc := 1.0) -> void:
	var g := float(t - an)
	if g < 0.0 or g > 44.0:
		return
	if g < 7.0:
		CizHD.bulut(self, p, (9.0 + g * 1.6) * guc, Color(c.lightened(0.5), 0.8 - g * 0.1))
	for i in n:
		var hiz := Vector2.from_angle(i * 2.4) * (0.4 + 0.12 * (i * 7 % 11)) * guc
		var yer := p + hiz * g * (1.0 - g * 0.008) + Vector2(0, 0.012 * g * g)
		var a := 1.0 - g / 44.0
		HudHD.cizgi(self, PackedVector2Array([yer - hiz * 4.0 * a, yer]), Color(c, 0.55 * a), 0.7)
		CizHD.bulut(self, yer, 2.6 * a + 0.8, Color(c, a))
		HudHD.daire(self, yer, 0.7 * a + 0.1, Color(1, 1, 1, a))


func _halka(an: int, p: Vector2, c: Color, r := 34.0, yassi := 1.0) -> void:
	var g := (t - an) / 26.0
	if g < 0.0 or g >= 1.0:
		return
	var h := PackedVector2Array()
	for i in 37:
		h.append(p + Vector2.from_angle(TAU * i / 36.0) * r * (1.0 - (1.0 - g) * (1.0 - g)) * Vector2(1, yassi))
	HudHD.cizgi(self, h, Color(c, 0.35 * (1.0 - g)), 3.4)
	HudHD.cizgi(self, h, Color(c.lightened(0.5), 1.0 - g), 1.0)


## `an` karesinde ateşlenip `boy` kadar yükselen ve orada patlayan fişek.
func _fisek(an: int, bas: Vector2, uc: Vector2, c: Color, n := 24, guc := 1.0) -> void:
	const UCUS := 14.0
	var g := t - an
	if g >= 0 and g < 5:
		CizHD.bulut(self, bas, 9.0 - g, Color(c.lightened(0.6), 0.9))
	if g >= 0 and g < UCUS:
		var p := bas.lerp(uc, 1.0 - pow(1.0 - g / UCUS, 2.0))
		CizHD.isik(self, p.lerp(bas, 0.22), p, Color(c, 0.9), 1.6)
	_sacil(an + int(UCUS), uc, c, n, guc)


func _draw() -> void:
	if Erisim.sakin():
		return
	match kim:
		"komando":      # üç el selam atışı
			for i in 3:
				_fisek(ATIS.komando[i], _x(NAMLU), _x(Vector2([-34, 26, -4][i], [-96, -100, -112][i])), [Color("ffd45a"), renk, Color.WHITE][i])
		"hayalet":      # duman olup kaybolur, arkasını dönmüş belirir
			for an in [12, 42]:
				var g: float = (t - an) / 34.0
				if g >= 0.0 and g < 1.0:
					for i in 9:
						var yer := Vector2(sin(i * 2.1) * 9.0 * (1.0 + g), -4.0 - i * 4.6 - g * 10.0)
						CizHD.bulut(self, yer, 9.0 + 8.0 * g, Color(renk, 0.34 * sin(PI * g)))
			_halka(44, Vector2(0, -22), renk)
			if t >= 84 and t < 100:      # maskesi parlar
				CizHD.bulut(self, _x(Vector2(3, -42)), 8.0 * sin(PI * (t - 84) / 16.0), Color(renk, 0.9))
		"muhendis":      # taret kurar, taret havaya konfeti atar
			var yer := _x(TARET)
			for i in 4:
				_fisek(ATIS.muhendis[i], yer + KurulanTaret.NAMLU + Vector2(0, -12), yer + Vector2([-14, 16, -30, 4][i], [-84, -96, -100, -112][i]), [renk, Color("6fd6ff"), Color("ffe38a"), Color("9dff7a")][i], 18)
		"mavi":      # iki sıçrayış, her inişte enerji halkası
			_halka(34, Vector2.ZERO, renk, 30.0, 0.24)
			_halka(72, Vector2.ZERO, renk, 46.0, 0.24)
			_sacil(72, Vector2(0, -2), renk, 16)
			for i in 3:
				_halka(80 + i * 12, _x(NAMLU), Color("8ff0ff"), 24.0)
		"kamuflaj":      # yaprakların arasından doğrulur
			for i in 16:
				var g := fposmod(t * 0.011 + i * 0.37, 1.0)
				var a := smoothstep(0.0, 16.0, t) * sin(PI * g) * (1.0 - smoothstep(118.0, 136.0, t))
				var p := Vector2(cos(g * 7.0 + i * 1.7) * (12.0 + i % 5 * 5.0), -62.0 * g)
				var d := Vector2.from_angle(t * 0.05 + i) * 3.0
				var en := d.orthogonal() * 0.42
				draw_colored_polygon(PackedVector2Array([p - d, p + en, p + d, p - en]), Color([Color("8fae52"), Color("5f8a3a"), Color("c9a24a")][i % 3], a))
		"mor":      # havada süzülür
			var h := smoothstep(8.0, 40.0, t) * (1.0 - smoothstep(100.0, 118.0, t))
			CizHD.bulut(self, Vector2(0, -24.0 - 16.0 * h), 34.0, Color(renk, 0.42 * h))
			for i in 6:
				var p := Vector2.from_angle(t * 0.09 + TAU * i / 6.0) * Vector2(24, 8) + Vector2(0, -20.0 - 16.0 * h)
				CizHD.bulut(self, p, 5.0 * h, Color(renk.lightened(0.2), h))
				HudHD.daire(self, p, 1.1 * h, Color(1, 1, 1, h))
			_halka(40, Vector2(0, -38), renk)
			_halka(70, Vector2(0, -38), Color("ffd84a"))
			_halka(116, Vector2.ZERO, renk, 40.0, 0.24)
		"oncu07":      # topuğunda döner, işaret fişeği atar
			_fisek(ATIS.oncu07[0], _x(NAMLU), Vector2(0, -112), renk, 34, 1.5)
			_sacil(ATIS.oncu07[0] + 24, Vector2(0, -112), Color("ffe08a"), 18)
		"kizil":      # iki savuruş, kılıç havada
			if t >= 52:
				var g := smoothstep(52.0, 66.0, t) * (1.0 - smoothstep(120.0, 136.0, t))
				CizHD.bulut(self, _x(Vector2(5, -50)), 26.0 * g, Color("ff4a30", 0.5 * g))
				_halka(54, _x(Vector2(5, -52)), Color("ff6a4a"), 40.0)
				_sacil(54, _x(Vector2(5, -58)), Color("ffb06a"), 18)
