## v5.52: DOKUNMATİK DÜĞMELER (iOS / dokunmatik ekran).
## Pencerenin üstünde (Ekran'ın CanvasLayer'ı) çizilir; oyunun kendi girdi
## eylemlerine (right/left/down/up, jump, fire, dash, select, start)
## Input.action_press / action_release ile bağlanır, oyun mantığına dokunmaz.
##  * Sol altta kayan joystick (8 yön), sağ altta ATEŞ (büyük) / ZIPLA / ATIL,
##    sağ üstte DURAKLAT (start) ve SİLAH (select; basılı tut = aşırı yük).
##  * Çoklu dokunma: her parmak ayrı bir denetime bağlanır.
##  * Yalnız dokunmatik cihazda ya da --dokunmatik-test ile görünür. Kol takılırsa
##    gizlenir, ekrana dokunulunca geri gelir. 2 oyuncuda yalnız 1. oyuncuyu sürer.
##  * Menülerde (BaslikEkrani) yalnız sol üstte GERİ düğmesi görünür; satırlara
##    dokunma Ekran -> Main.menu_tikla -> BaslikEkrani.tikla yoludur.
##  * --dokunmatik-sim "kare:tip:parmak:x:y;..." (tip d=bas, s=sürükle, b=bırak):
##    test için sahte InputEventScreenTouch / ScreenDrag gönderir.
class_name Dokunmatik
extends Node2D

## 2 oyunculu yolun (Main._oyuncu_tuslari) okuduğu bit maskesi (yalnız 1. oyuncu).
static var bitler := 0

const EYLEM_BIT := {"right": Girdi.SAG, "left": Girdi.SOL, "down": Girdi.ASAGI, "up": Girdi.YUKARI,
	"jump": Girdi.ZIPLA, "fire": Girdi.ATES, "dash": Girdi.ATIL, "select": Girdi.SELECT, "start": Girdi.START}

const KOYU := Color(0.07, 0.04, 0.12)
const CERCEVE := {"ates": Color("ff6a5a"), "zipla": Color("ffc060"), "atil": Color("7fd8ff"),
	"select": Color("c9b6ff"), "start": Color("f2ead8"), "geri": Color("f2ead8")}

# 9x9 / 11x9 piksel simgeleri ('#' dolu)
const SIMGE := {
	"ates": ["....#....", "....#....", "..#.#.#..", "...###...", "####.####", "...###...", "..#.#.#..", "....#....", "....#...."],
	"zipla": ["....#....", "...###...", "..#####..", ".#######.", "....#....", "....#....", "....#....", "....#....", "........."],
	"atil": ["##..##...", ".##..##..", "..##..##.", "...##..##", "..##..##.", ".##..##..", "##..##...", ".........", "........."],
	"select": [".....#...", "......#..", "#########", "......#..", ".....#...", ".........", "...#.....", "..#......", "#########", "..#......", "...#....."],
	"start": [".##...##.", ".##...##.", ".##...##.", ".##...##.", ".##...##.", ".##...##.", ".##...##.", ".##...##.", "........."],
	"devam": ["##.......", "####.....", "######...", "########.", "########.", "######...", "####.....", "##.......", "........."],
	"menu": ["#########", "#.......#", "#.#####.#", "#.......#", "#.#####.#", "#.......#", "#.#####.#", "#.......#", "#########"],
	"geri": ["....#....", "...##....", "..###....", ".####....", "#########", ".####....", "..###....", "...##....", "....#...."],
}

var ana: Node                       # Main
var ekran: Ekran                    # v5.53: resmin yeri (düğme yerleşimi)
var _ust_yer := 3
var _gorunur_istek := false         # cihaz dokunmatik mi / test bayrağı
var _kol_var := false
var _gizli := false                 # kol takılı: gizle (dokunuşta geri gelir)
var _guvenli := Rect2()
var _u := 40.0                      # birim (piksel)
var _kontrol := {}                  # kimlik -> [merkez, yarıçap]
var _stick_alan := Rect2()
var _stick_r := 80.0
var _dokunus := {}                  # parmak -> {"tip": "stick"/"dugme", "id", "orig", "pos"}
var _basili := {}                   # eylem -> true (şu an Input'a basılı gönderilen)
var _doku := {}                     # önbellek: "kimlik|basili" -> Texture2D
var _mod := ""
var _son_mod := ""
var _sim: Array = []
var _kare := 0


## Bu cihazda dokunmatik denetimler kullanılabilir mi (menüde satırları göstermek için de)?
static func kullanilabilir() -> bool:
	return OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--dokunmatik-test") or DisplayServer.is_touchscreen_available()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var a := OS.get_cmdline_user_args()
	var test := a.has("--dokunmatik-test")
	_gorunur_istek = OS.has_feature("mobile") or test
	# masaüstünde dokunmatik ekran varsa ilk gerçek dokunuşa kadar gizli
	_kol_var = not Input.get_connected_joypads().is_empty() and not test
	_gizli = _kol_var
	Input.joy_connection_changed.connect(_kol_degisti)
	Ayar.degisti.connect(_yerlestir)
	get_viewport().size_changed.connect(_yerlestir)
	var si := a.find("--dokunmatik-sim")
	if si >= 0 and si + 1 < a.size():
		for kayit in a[si + 1].split(";", false):
			var p := kayit.split(":")
			if p.size() >= 5:
				_sim.append([int(p[0]), p[1], int(p[2]), Vector2(float(p[3]), float(p[4]))])
	Dil.dokunmatik_ayarla(gorunur_mu())
	_yerlestir()


func _kol_degisti(_dev: int, _bagli: bool) -> void:
	_kol_var = not Input.get_connected_joypads().is_empty()
	_gizli = _kol_var
	if _gizli:
		_hepsini_birak()
	Dil.dokunmatik_ayarla(gorunur_mu())
	queue_redraw()


func gorunur_mu() -> bool:
	if not (_gorunur_istek or _dokunmatik_goruldu) or _gizli:
		return false
	return true


var _dokunmatik_goruldu := false


# ------------------------------------------------------------ yerleşim ----

func _yerlestir() -> void:
	var pencere := get_viewport().get_visible_rect().size
	_guvenli = Ekran.guvenli_alan(pencere)
	var carpan := float(Ayar.dokunmatik_boyut) / 100.0
	# v5.53: birim resmin yüksekliğine göre (iPad 4:3'te alt/üst siyah bant düğmeleri şişirmesin)
	var taban := minf(_guvenli.size.x, _guvenli.size.y)
	if ekran != null and ekran.resim != null and ekran.resim.size.y > 1.0:
		taban = minf(taban, ekran.resim.size.y)
	_u = clampf(taban * 0.105 * carpan, 18.0, 140.0)
	var u := _u
	var s := _guvenli
	var m := 0.55 * u
	_kontrol.clear()
	_kontrol["ates"] = [Vector2(s.end.x - m - 1.35 * u, s.end.y - m - 1.35 * u), 1.35 * u]
	_kontrol["zipla"] = [Vector2(s.end.x - m - 4.5 * u, s.end.y - m - 1.0 * u), 1.0 * u]
	_kontrol["atil"] = [Vector2(s.end.x - m - 3.6 * u, s.end.y - m - 4.0 * u), 0.9 * u]
	_ust_dugmeler(s, u, m)
	_kontrol["geri"] = [Vector2(s.position.x + m + 0.7 * u, s.position.y + m + 0.7 * u), 0.7 * u]
	_stick_r = 1.9 * u
	_serit_hesapla()
	_stick_alan = Rect2(s.position.x, s.position.y + s.size.y * 0.3, s.size.x * 0.42, s.size.y * 0.7)
	_doku.clear()
	_doku_isit()
	queue_redraw()


## v5.62: basılı / bırakılmış düğme dokuları baştan üretilir: ilk dokunuşta (LANCZOS yeniden boyutlama
## + doku yükleme, telefonda birkaç ms) takılma olmasın; hızlı art arda dokunuşta her yeni durum için olurdu.
func _doku_isit() -> void:
	if not gorunur_mu():
		return
	for bas in [false, true]:
		_doku_al("stick_taban", _stick_r, "", bas)
		_doku_al("stick_ok", _stick_r, "", bas)
		_doku_al("stick_kol", _stick_r * 0.45, "", bas)
		for id in _kontrol:
			var c: Array = _kontrol[id]
			_doku_al(id, float(c[1]), id, bas)
		for id in ["start", "select"]:
			var c: Array = _kontrol[id]
			_doku_al(id, float(c[1]), "devam" if id == "start" else "menu", bas)


## v5.53: DURAKLAT / SİLAH, HUD'un (skor / 1UP, resmin üst ~32 oyun pikseli) üstüne binmesin:
##  1) resmin üstünde siyah bant yeterliyse (iPad 4:3) bandın içinde, yan yana (gerekirse küçülür);
##  2) yanlarda siyah bant yeterliyse (19,5:9) sağ bandda, üst üste;
##  3) yoksa (16:9) sağ üstte, HUD'un hemen altında yan yana.
func _ust_dugmeler(s: Rect2, u: float, m: float) -> void:
	var resim := s
	if ekran != null and ekran.resim != null and ekran.resim.size.x > 1.0:
		resim = Rect2(ekran.resim.position, ekran.resim.size).intersection(s)
	var k := resim.size.x / 426.0
	var ust_bant := resim.position.y - s.position.y
	var sag_bant := s.end.x - resim.end.x
	var r := 0.7 * u
	var yer := 3
	var kucuk := minf(r, (ust_bant - 0.2 * u) / 2.0)
	if ust_bant >= 1.0 and kucuk >= 0.45 * u:
		yer = 1
		r = kucuk
	elif sag_bant >= 1.55 * u + 0.3 * m:
		yer = 2
	var cs := s.end.x - m - r                      # sağ düğmenin merkezi (x)
	match yer:
		1:
			var cy := s.position.y + ust_bant / 2.0
			_kontrol["start"] = [Vector2(cs, cy), r]
			_kontrol["select"] = [Vector2(cs - 2.3 * r - 0.3 * u, cy), r]
		2:
			var cx := resim.end.x + sag_bant / 2.0
			_kontrol["start"] = [Vector2(cx, s.position.y + m + r), r]
			_kontrol["select"] = [Vector2(cx, s.position.y + m + 3.3 * r), r]
		_:
			var cy2 := resim.position.y + 33.0 * k + 0.25 * u + r
			_kontrol["start"] = [Vector2(cs, cy2), r]
			_kontrol["select"] = [Vector2(cs - 2.3 * r - 0.3 * u, cy2), r]
	_ust_yer = yer
	_kontrol["geri"] = [Vector2(s.position.x + m + 0.7 * u, s.position.y + m + 0.7 * u), 0.7 * u]


## Alttaki boş şerit (oyun koordinatı, x aralığı): joystick'in sağı ile sağ düğmelerin solu arası.
## Telsiz kutusu dokunmatikte bu şeride sığar.
static var serit := Vector2(0.0, 426.0)


func _serit_hesapla() -> void:
	var sol := _guvenli.position.x + 0.55 * _u + 2.0 * _stick_r + 0.4 * _u
	var zc: Array = _kontrol["zipla"]
	var sag: float = zc[0].x - float(zc[1])
	if ekran != null and ekran.resim != null and ekran.resim.size.x > 1.0:
		serit = Vector2(clampf(ekran.oyun_noktasi(Vector2(sol, 0)).x, 0.0, 426.0),
			clampf(ekran.oyun_noktasi(Vector2(sag, 0)).x, 0.0, 426.0))
	else:
		serit = Vector2(0.0, 426.0)


func _dinlenme_merkezi() -> Vector2:
	return Vector2(_guvenli.position.x + 0.55 * _u + _stick_r + 0.4 * _u, _guvenli.end.y - 0.55 * _u - _stick_r)


# ------------------------------------------------------------- kipler ----

func _menu_modu() -> bool:
	if ana == null:
		return false
	# v5.58: TAM SÜRÜM ekranı da menü gibi: düğmeler gizli, dokunmalar satırlara
	var se = ana.get("_satin_ekrani")
	return ana.get("screen") is BaslikEkrani or (se != null and is_instance_valid(se))


func _baslik_sayfa() -> String:
	var b = ana.get("screen") if ana else null
	return str(b.sayfa) if b is BaslikEkrani else ""


func _duraklatildi() -> bool:
	var d = ana.get("dunya") if ana else null
	return d != null and is_instance_valid(d) and bool(d.duraklatildi)


## O an görünen denetimlerin kimlikleri.
func _gorunen() -> Array:
	if not gorunur_mu():
		return []
	if _menu_modu():
		var sy := _baslik_sayfa()
		return [] if sy in ["ana", "giris", ""] else ["geri"]
	if _duraklatildi():
		return ["start", "select"]
	if _gecis_sahnesi():
		return ["start"]
	return ["ates", "zipla", "atil", "start", "select"]


## v5.53: hikâye / harita / jenerik: yalnız ilerlet (ekrana dokun) ve atla (start); joystick ve
## ATEŞ / ZIPLA / ATIL yazıyı örtmesin.
func _gecis_sahnesi() -> bool:
	var sc = ana.get("screen") if ana else null
	if sc is CanvasLayer and sc.get_child_count() > 0:
		var n = sc.get_child(0)
		return n is HikayeEkrani or n is HaritaEkrani or n is Jenerik
	return false


func _stick_acik() -> bool:
	return gorunur_mu() and not _menu_modu() and not _duraklatildi() and not _gecis_sahnesi()


func _process(_d: float) -> void:
	_kare += 1
	while not _sim.is_empty() and int(_sim[0][0]) <= _kare:
		var k: Array = _sim.pop_front()
		var ev: InputEvent
		if k[1] == "s":
			var sd := InputEventScreenDrag.new()
			sd.index = k[2]
			sd.position = k[3]
			ev = sd
		else:
			var st := InputEventScreenTouch.new()
			st.index = k[2]
			st.position = k[3]
			st.pressed = k[1] == "d"
			ev = st
		Input.parse_input_event(ev)
	Dil.dokunmatik_ayarla(gorunur_mu())      # v5.53: ipuçları dokunmatik / klavye-kol arasında geçer
	_mod = "%s|%s|%s|%s|%s" % [_menu_modu(), _duraklatildi(), gorunur_mu(), _baslik_sayfa(), _gecis_sahnesi()]
	if _mod != _son_mod:
		_son_mod = _mod
		if not _stick_acik() and not _dokunus.is_empty():
			# kip değişti: gereksiz basılı kalmasın
			for p in _dokunus.keys():
				if _dokunus[p].tip == "stick" or not (_dokunus[p].id in _gorunen()):
					_dokunus.erase(p)
			_esitle()
		queue_redraw()
	if visible and not _dokunus.is_empty():
		queue_redraw()


# --------------------------------------------------------------- girdi ----

## Ekran._input'tan gelen her dokunma olayı; bir denetim tüketirse true.
func girdi(e: InputEvent) -> bool:
	if e is InputEventScreenTouch:
		var st := e as InputEventScreenTouch
		if st.pressed:
			if not _dokunmatik_goruldu and not _gorunur_istek:
				_dokunmatik_goruldu = true
				_yerlestir()
			if _gizli:
				_gizli = false
				queue_redraw()
			return _bas(st.index, st.position)
		return _birak(st.index)
	if e is InputEventScreenDrag:
		var sd := e as InputEventScreenDrag
		return _surukle(sd.index, sd.position)
	return false


func _bas(idx: int, p: Vector2) -> bool:
	if not gorunur_mu():
		return false
	var en_yakin := ""
	var en_d := 1e9
	for id in _gorunen():
		var c: Array = _kontrol[id]
		var d: float = p.distance_to(c[0])
		if d <= float(c[1]) * 1.2 and d < en_d:
			en_d = d
			en_yakin = id
	if en_yakin != "":
		_dokunus[idx] = {"tip": "dugme", "id": en_yakin}
		_esitle()
		queue_redraw()
		return true
	if _stick_acik() and _stick_alan.has_point(p):
		var o := p
		var r := _stick_r
		o.x = clampf(o.x, _guvenli.position.x + r, _guvenli.end.x - r)
		o.y = clampf(o.y, _guvenli.position.y + r, _guvenli.end.y - r)
		_dokunus[idx] = {"tip": "stick", "id": "stick", "orig": o, "pos": p}
		_esitle()
		queue_redraw()
		return true
	# boş yere dokunma: menü dışı sahnelerde (hikâye, jenerik...) "A" (ZIPLA) darbesi
	if not _menu_modu() and _dunya_yok():
		_darbe("jump")
		return true
	return false


func _dunya_yok() -> bool:
	var d = ana.get("dunya") if ana else null
	return d == null or not is_instance_valid(d)


func _surukle(idx: int, p: Vector2) -> bool:
	if not _dokunus.has(idx):
		return false
	var d: Dictionary = _dokunus[idx]
	if d.tip == "stick":
		d.pos = p
		_esitle()
		queue_redraw()
	return true


func _birak(idx: int) -> bool:
	if not _dokunus.has(idx):
		return false
	var d: Dictionary = _dokunus[idx]
	_dokunus.erase(idx)
	_esitle()
	queue_redraw()
	# GERİ: bırakınca menüde bir adım geri
	if d.id == "geri" and ana and ana.has_method("esc"):
		ana.esc()
	return true


## Parmakların durumundan basılı eylem kümesini çıkarır, Input'a yansıtır.
func _esitle() -> void:
	var olmali := {}
	for idx in _dokunus:
		var d: Dictionary = _dokunus[idx]
		if d.tip == "stick":
			var v: Vector2 = d.pos - d.orig
			var r := _stick_r
			if v.length() >= 0.3 * r:
				var ax := absf(v.x)
				var ay := absf(v.y)
				# v5.62: aşağı bölgesi geniş (35 derece): yere yatmak için joystick'i tam dik tutmak gerekmesin
				var yatay_sinir := 0.7 if v.y > 0.0 else 0.414
				if ax >= yatay_sinir * ay:
					olmali["right" if v.x > 0.0 else "left"] = true
				if ay >= 0.414 * ax:
					olmali["down" if v.y > 0.0 else "up"] = true
		else:
			match d.id:
				"ates": olmali["fire"] = true
				"zipla": olmali["jump"] = true
				"atil": olmali["dash"] = true
				"select": olmali["select"] = true
				"start": olmali["start"] = true
	for a in EYLEM_BIT:
		var iste: bool = olmali.has(a) or _darbede.has(a)
		if iste and not _basili.has(a):
			Input.action_press(a)
			_basili[a] = true
		elif not iste and _basili.has(a):
			Input.action_release(a)
			_basili.erase(a)
	var b := 0
	for a in _basili:
		b |= int(EYLEM_BIT[a])
	bitler = b


var _darbede := {}


## Kısa bir basış (menü dışı sahnelerde ekranın boş yerine dokunma = A).
func _darbe(eylem: String) -> void:
	_darbede[eylem] = true
	_esitle()
	await get_tree().create_timer(0.12).timeout
	_darbede.erase(eylem)
	_esitle()


func _hepsini_birak() -> void:
	_dokunus.clear()
	_darbede.clear()
	_esitle()


func _exit_tree() -> void:
	bitler = 0


# -------------------------------------------------------------- çizim ----

func _draw() -> void:
	if not gorunur_mu():
		return
	var alfa := float(Ayar.dokunmatik_alfa) / 100.0
	var tutulan := {}
	for idx in _dokunus:
		tutulan[_dokunus[idx].id] = true
	# joystick
	if _stick_acik():
		var orig := _dinlenme_merkezi()
		var kn := orig
		for idx in _dokunus:
			var d: Dictionary = _dokunus[idx]
			if d.tip == "stick":
				orig = d.orig
				kn = orig + (d.pos - orig).limit_length(_stick_r)
		var tab := _doku_al("stick_taban", _stick_r, "", false)
		draw_texture(tab, orig - tab.get_size() / 2.0, Color(1, 1, 1, alfa))
		# v5.56: yön okları tabandan ayrı katman: taban alfa ayarına uyar, oklar en az %80 görünür
		if not Gosterge.ESKI_HUD_V554 and Gosterge.ht("dugme_koyu") != null:
			var ok := _doku_al("stick_ok", _stick_r, "", tutulan.has("stick"))
			draw_texture(ok, orig - ok.get_size() / 2.0, Color(1, 1, 1, clampf(alfa + 0.45, 0.8, 1.0)))
		var kr := _stick_r * 0.45
		var kt := _doku_al("stick_kol", kr, "", tutulan.has("stick"))
		draw_texture(kt, kn - kt.get_size() / 2.0, Color(1, 1, 1, minf(1.0, alfa + 0.15)))
	var paused := _duraklatildi()
	for id in _gorunen():
		var c: Array = _kontrol[id]
		var bas: bool = tutulan.has(id)
		var simge: String = id
		if id == "start" and paused:
			simge = "devam"
		elif id == "select" and paused:
			simge = "menu"
		var t := _doku_al(id, float(c[1]), simge, bas)
		draw_texture(t, c[0] - t.get_size() / 2.0, Color(1, 1, 1, minf(1.0, alfa + (0.25 if bas else 0.0))))


## Piksel sanatı yuvarlak düğme dokusu (önbellekli).
func _doku_al(id: String, r: float, simge: String, bas: bool) -> Texture2D:
	var anahtar := "%s|%s|%s" % [id, simge, bas]
	if _doku.has(anahtar):
		return _doku[anahtar]
	if not Gosterge.ESKI_HUD_V554 and Gosterge.ht("dugme_koyu") != null:
		_doku[anahtar] = _doku_kit(id, r, simge, bas)
		return _doku[anahtar]
	var p := maxi(2, roundi(_u / 11.0))          # bir "oyun pikseli"nin ekran boyu
	var n := maxi(5, int(ceil(r * 2.0 / p)))
	if n % 2 == 0:
		n += 1
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var mid := (n - 1) / 2.0
	var cer: Color = CERCEVE.get(simge if CERCEVE.has(simge) else id, Color("f2ead8"))
	if id == "stick_taban" or id == "stick_kol":
		cer = Color("f2ead8")
	var dolgu := KOYU
	if bas:
		dolgu = KOYU.lerp(cer, 0.45)
	for y in n:
		for x in n:
			var d := Vector2(x - mid, y - mid).length()
			var rr := n / 2.0
			if d <= rr:
				var c := dolgu
				if d > rr - 1.6:
					c = Color.BLACK                      # dış kontur
				elif d > rr - 3.3:
					c = cer                              # parlak halka
				elif id == "stick_taban" and d < rr * 0.12:
					c = cer.darkened(0.2)
				img.set_pixel(x, y, c)
	var sm: Array = SIMGE.get(simge, [])
	if not sm.is_empty():
		var sh: int = sm.size()
		var sw: int = (sm[0] as String).length()
		var kare := maxi(1, int(floor(n * 0.5 / sw)))   # simge pikseli, doku pikseli cinsinden
		var ox := int((n - sw * kare) / 2.0)
		var oy := int((n - sh * kare) / 2.0)
		var ic := Color.WHITE if not bas else Color("fff2a0")
		for yy in sh:
			for xx in sw:
				if (sm[yy] as String)[xx] == "#":
					for dy in kare:
						for dx in kare:
							img.set_pixel(ox + xx * kare + dx, oy + yy * kare + dy, ic)
	var tex := ImageTexture.create_from_image(img)
	# doku pikseli p ekran pikseli genişliğinde çizilsin: Image ölçeklenir
	var boyut := n * p
	var buyuk := img.duplicate() as Image
	buyuk.resize(boyut, boyut, Image.INTERPOLATE_NEAREST)
	tex = ImageTexture.create_from_image(buyuk)
	_doku[anahtar] = tex
	return tex


## v5.54: kullanıcının HUD kitinden yuvarlak düğme (koyu / basılı: turuncu), yumuşak ölçeklenmiş;
## simge eskisi gibi piksel sanatı (düğmenin rengiyle açık ton). Joystick tabanında 4 yön oku ipucu.
func _doku_kit(id: String, r: float, simge: String, bas: bool) -> Texture2D:
	var p := maxi(2, roundi(_u / 11.0))
	var n := maxi(5, int(ceil(r * 2.0 / p)))
	var boyut := maxi(12, n * p)
	var img: Image = Gosterge.ht("dugme_turuncu" if bas else "dugme_koyu").get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	img.resize(boyut, boyut, Image.INTERPOLATE_LANCZOS)
	if id == "stick_ok":
		img.fill(Color(0, 0, 0, 0))
		# v5.56: yön okları kitin soluk çizimi yerine kodla çizilen kalın V (chevron): açık krem dolgu,
		# koyu dış hat, neredeyse opak; kol basılıyken beyaz. Tabanı bastırmadan okunur.
		var c := Vector2(boyut / 2.0, boyut / 2.0)
		var ar := float(boyut) * 0.5 * 0.56
		var sz := float(boyut) * 0.085
		var kal := maxf(2.2, float(boyut) * 0.028)
		var dolgu := Color(1, 1, 1, 0.97) if bas else Color(1.0, 0.95, 0.82, 0.94)
		var cizgi := Color(0.06, 0.03, 0.03, 0.8)
		for d in [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
			var pos: Vector2 = c + (d as Vector2) * ar
			var pr := Vector2(-d.y, d.x)
			var uc: Vector2 = pos + d * sz * 0.6
			var k1: Vector2 = pos - d * sz * 0.5 + pr * sz * 1.05
			var k2: Vector2 = pos - d * sz * 0.5 - pr * sz * 1.05
			var x0 := maxi(0, int(pos.x - sz * 2.5))
			var y0 := maxi(0, int(pos.y - sz * 2.5))
			var x1 := mini(boyut - 1, int(pos.x + sz * 2.5))
			var y1 := mini(boyut - 1, int(pos.y + sz * 2.5))
			for yy in range(y0, y1 + 1):
				for xx in range(x0, x1 + 1):
					var q := Vector2(xx + 0.5, yy + 0.5)
					var dist := minf(_seg_uzak(q, k1, uc), _seg_uzak(q, uc, k2))
					var a_ic := clampf(kal * 0.5 - dist + 0.5, 0.0, 1.0)
					var a_dis := clampf(kal * 0.5 + 1.6 - dist + 0.5, 0.0, 1.0)
					if a_dis <= 0.0:
						continue
					var m := img.get_pixel(xx, yy).blend(Color(cizgi.r, cizgi.g, cizgi.b, cizgi.a * a_dis))
					m = m.blend(Color(dolgu.r, dolgu.g, dolgu.b, dolgu.a * a_ic))
					img.set_pixel(xx, yy, m)
	var sm: Array = SIMGE.get(simge, [])
	if not sm.is_empty():
		var ic := Image.create(n, n, false, Image.FORMAT_RGBA8)
		var sh: int = sm.size()
		var sw: int = (sm[0] as String).length()
		var kare := maxi(1, int(floor(n * 0.5 / sw)))
		var ox := int((n - sw * kare) / 2.0)
		var oy := int((n - sh * kare) / 2.0)
		var cer: Color = CERCEVE.get(simge if CERCEVE.has(simge) else id, Color("f2ead8"))
		var col := Color.WHITE if bas else cer.lightened(0.45)
		for yy in sh:
			for xx in sw:
				if (sm[yy] as String)[xx] == "#":
					for dy in kare:
						for dx in kare:
							ic.set_pixel(ox + xx * kare + dx, oy + yy * kare + dy, col)
		ic.resize(boyut, boyut, Image.INTERPOLATE_NEAREST)
		img.blend_rect(ic, Rect2i(0, 0, boyut, boyut), Vector2i(0, 0))
	return ImageTexture.create_from_image(img)


static func _seg_uzak(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)
