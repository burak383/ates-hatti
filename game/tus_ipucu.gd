## v5.56: ekran ipuçlarında düğme simgeleri. Son kullanılan aygıta göre (klavye / Xbox / PlayStation / Switch)
## ipucu metinlerindeki "Z / A", "START:", "LB-RB" gibi parçalar simgeli sürümle değişir.
##  * Aygıt: Input.get_joy_name / get_joy_guid (ad + SDL GUID üretici kimliği); son kullanılan aygıt
##    (tuş basışı -> klavye, kol düğmesi / çubuk -> o kolun stili); kol takılınca kol, çıkınca klavye.
##  * Düğmeler gerçek eşlemeden: kol için Tuslar. Kol düğmeleri SDL konumuyla adlandırılır (0 = alt, 1 = sağ, 2 = sol, 3 = üst):
##    Xbox A B X Y, PlayStation çarpı daire kare üçgen, Switch B A Y X (Nintendo yerleşimi).
##  * Simgeler assets/v556/tus/atlas.png (araclar/grafik/v556/tus.py); metinde özel karakterler
##    (U+E000 + sıra), Yazi çizer. Klavye tuşu: KAPAK + etiket + KAPAK_SON (Yazi tuş kapağı çizer).
##    Atlas yoksa düz metin ("A", "LB", "START") döner.
##  * Dokunmatik (Dil.dokunmatik) açıkken hiçbiri uygulanmaz (eski metin akışı).
##  * Test: --tus-stili xbox|ps|switch|klavye stili sabitler.
class_name TusIpucu
extends RefCounted

const KAPAK := ""
const KAPAK_SON := ""
const TABAN := 0xE000
const YOL := "res://assets/v556/tus/"
const HD := preload("res://assets/hd/tus.webp")
const STILLER := ["klavye", "xbox", "ps", "switch"]

static var stil := "klavye"
static var zorla := ""
static var texture: Texture2D = null
static var alan := {}              # simge adı -> Rect2i
static var _sira := {}             # simge adı -> kod noktası
static var _kod_ad := {}           # kod noktası -> ad
static var _yuklu := false
static var _onbellek := {}

## [regex (TR ve EN), şablon]. Uzun / özel olan önce. {jump} {fire} {turbo} {dash} {start} {select} {ls}
## {yukari} {asagi} {sol} {sag} {dpad_yukari} {dpad_asagi}
const KURALLAR := [
	["^> / SOL ÇUBUK$", "{yon}"],
	["^> / LEFT STICK$", "{yon}"],
	["^Z / A$", "{jump}"],
	["^X / X$", "{fire}"],
	["^YUKARI \\+ ATEŞ$", "{yukari} + {fire}"],
	["^UP \\+ FIRE$", "{yukari} + {fire}"],
	["^V / B \\(BASILI\\)$", "{turbo} (BASILI)"],
	["^V / B \\(HOLD\\)$", "{turbo} (HOLD)"],
	["^C / LB-RB$", "{dash}"],
	["^START'A BAS$", "{start} TUŞUNA BAS"],
	["^PRESS START$", "PRESS {start}"],
	["C / LB-RB", "{dash}"],
	["ZIPLA / ATEŞ:", "{jump} / {fire}:"],
	["JUMP / FIRE:", "{jump} / {fire}:"],
	["SELECT BASILI TUT", "{select} BASILI TUT"],
	["HOLD SELECT", "HOLD {select}"],
	["BAŞLAMAK İÇİN START YA DA A", "BAŞLAMAK İÇİN {start} YA DA {jump}"],
	["PRESS START OR A", "PRESS {start} OR {jump}"],
	["^A: ", "{jump}: "],
	["START: ", "{start}: "],
	["SELECT: ", "{select}: "],
]
static var _kurallar: Array = []


static func _yukle() -> void:
	if _yuklu:
		return
	_yuklu = true
	var a := Kayit.arglar()
	var i := a.find("--tus-stili")
	if i >= 0 and i + 1 < a.size() and a[i + 1] in STILLER:
		zorla = a[i + 1]
		stil = zorla
	var png := YOL + "atlas.png"
	var js := YOL + "atlas.json"
	if ResourceLoader.exists(png) and FileAccess.file_exists(js):
		texture = load(png)
		var d = JSON.parse_string(FileAccess.get_file_as_string(js))
		if d is Dictionary and texture != null:
			var adlar: Array = d.adlar
			for n in adlar.size():
				var r: Array = d.alan[adlar[n]]
				alan[adlar[n]] = Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3]))
				_sira[adlar[n]] = TABAN + n
				_kod_ad[TABAN + n] = adlar[n]
	for k in KURALLAR:
		var r := RegEx.new()
		if r.compile(k[0]) == OK:
			_kurallar.append([r, k[1]])
	if zorla == "":
		var pads := Input.get_connected_joypads()
		if not pads.is_empty():
			stil = kol_stili(pads[0])


static func hazir() -> bool:
	_yukle()
	return texture != null


## Simgeyi çizer; HD görünümde aynı yerleşimin 10 katı çözünürlüklü atlası kullanılır (araclar/grafik/hd_oto/parca59.py).
static func ciz(ci: CanvasItem, r: Rect2, kod: int, alfa: float) -> void:
	var a := Rect2(simge_alani(kod))
	if HDIsik.hd():
		ci.draw_texture_rect_region(HD, r, Rect2(a.position * 10.0, a.size * 10.0), Color(1, 1, 1, alfa))
	else:
		ci.draw_texture_rect_region(texture, r, a, Color(1, 1, 1, alfa))


## Simge karakteri mi? (Yazi)
static func simge_mi(kod: int) -> bool:
	return kod >= TABAN and kod < TABAN + 0x1F0 and _kod_ad.has(kod)


static func simge_alani(kod: int) -> Rect2i:
	return alan[_kod_ad[kod]]


# ------------------------------------------------------------ aygıt ----

## Kol adı / GUID'inden stil: sony -> ps, nintendo -> switch, diğer hepsi xbox (SDL varsayılanı).
static func kol_stili(cihaz: int) -> String:
	var ad := Input.get_joy_name(cihaz).to_lower()
	var guid := Input.get_joy_guid(cihaz).to_lower()
	for s in ["playstation", "dualshock", "dualsense", "ps3", "ps4", "ps5", "sony", "wireless controller"]:
		if ad.contains(s):
			return "ps"
	for s in ["nintendo", "switch", "joy-con", "joycon", "pro controller", "gamecube"]:
		if ad.contains(s):
			return "switch"
	for s in ["xbox", "xinput", "microsoft", "x-box"]:
		if ad.contains(s):
			return "xbox"
	# SDL GUID: 8-11. hanedin üretici kimliği (küçük sondan): 054c Sony, 057e Nintendo, 045e Microsoft
	if guid.length() >= 12:
		var v := guid.substr(8, 4)
		if v == "4c05":
			return "ps"
		if v == "7e05":
			return "switch"
	return "xbox"


static func _stil_ayarla(yeni: String) -> void:
	if zorla != "":
		return
	if yeni != stil:
		stil = yeni
		_onbellek.clear()
		Ayar.girdi_degisti.emit()


## Ayar._input: son kullanılan aygıt.
static func olay(e: InputEvent) -> void:
	_yukle()
	if e is InputEventKey:
		if e.pressed and not e.echo:
			_stil_ayarla("klavye")
	elif e is InputEventJoypadButton:
		if e.pressed:
			_stil_ayarla(kol_stili(e.device))
	elif e is InputEventJoypadMotion:
		if absf(e.axis_value) > 0.6:
			_stil_ayarla(kol_stili(e.device))


static func kol_degisti(cihaz: int, bagli: bool) -> void:
	_yukle()
	if bagli:
		_stil_ayarla(kol_stili(cihaz))
	elif Input.get_connected_joypads().is_empty():
		_stil_ayarla("klavye")



# ------------------------------------------------------------ eşleme ----

## Tuslar.uygula: atanan tuşlar ipuçlarında hemen görünür.
static func tuslar_degisti() -> void:
	_onbellek.clear()
	if Ayar:
		Ayar.girdi_degisti.emit()


## Simge karakteri; atlas yoksa / simge yoksa yedek metin.
static func _s(ad: String, yedek: String) -> String:
	if _sira.has(ad):
		return char(_sira[ad])
	return yedek


static func _dugme(idx: int) -> String:
	var tablo := {
		"xbox": {0: ["x_a", "A"], 1: ["x_b", "B"], 2: ["x_x", "X"], 3: ["x_y", "Y"], 4: ["x_view", "VIEW"],
			6: ["x_menu", "MENU"], 9: ["x_lb", "LB"], 10: ["x_rb", "RB"]},
		"ps": {0: ["p_cross", "ÇARPI"], 1: ["p_circle", "DAİRE"], 2: ["p_square", "KARE"], 3: ["p_triangle", "ÜÇGEN"],
			4: ["p_share", "SHARE"], 6: ["p_options", "OPTIONS"], 9: ["p_l1", "L1"], 10: ["p_r1", "R1"]},
		"switch": {0: ["s_b", "B"], 1: ["s_a", "A"], 2: ["s_y", "Y"], 3: ["s_x", "X"], 4: ["s_minus", "-"],
			6: ["s_plus", "+"], 9: ["s_l", "L"], 10: ["s_r", "R"]},
	}
	var t: Dictionary = tablo[stil]
	if t.has(idx):
		return _s(t[idx][0], t[idx][1])
	return {7: "L3", 8: "R3"}.get(idx, "(%d)" % idx)


static func _kol(eylem: String, hepsi := false) -> String:
	var l: Array = Tuslar.kol.get(eylem, [])
	if l.is_empty():
		return eylem.to_upper()
	if not hepsi:
		return _dugme(int(l[0]))
	var out: Array = []
	for b in l.slice(0, 2):
		out.append(_dugme(int(b)))
	return "/".join(out)


static func _tus_adi(k: int) -> String:
	match k:
		KEY_ENTER: return "ENTER"
		KEY_SHIFT: return "SHIFT"
		KEY_SPACE: return "SPACE"
		KEY_BACKSLASH: return "\\"
		KEY_ESCAPE: return "ESC"
	return OS.get_keycode_string(k).to_upper()


static func _klavye(eylem: String) -> String:
	var k: int = Tuslar.klavye[eylem][0]
	var ok: String = {KEY_LEFT: "sol", KEY_RIGHT: "sag", KEY_UP: "yukari", KEY_DOWN: "asagi"}.get(k, "")
	return _ok(ok) if ok != "" else KAPAK + _tus_adi(k) + KAPAK_SON


static func _ok(yon: String) -> String:
	return _s("k_" + yon, "<")


static func _coz(ad: String) -> String:
	match ad:
		"jump", "fire", "turbo", "start", "select":
			return _klavye(ad) if stil == "klavye" else _kol(ad)
		"dash":
			return _klavye(ad) if stil == "klavye" else _kol(ad, true)
		"yon":
			if stil == "klavye":
				return _klavye("left") + _klavye("right")
			return _s("ls", "SOL ÇUBUK") + " / " + _s("dpad_sag", "YÖN")
		"yukari":
			return _klavye("up") if stil == "klavye" else _s("dpad_yukari", "YUKARI")
		"asagi":
			return _klavye("down") if stil == "klavye" else _s("dpad_asagi", "AŞAĞI")
	return ad


## v5.56: KONTROLLER ekranının OYUN KOLU sütunu: son kullanılan aygıt klavye olsa bile kol simgeleri
## (bağlı ilk kolun stili, kol yoksa Xbox). Aynı simge tablosu (_dugme), böylece Switch'te B A Y X.
static func kol_sutunu(sablon: String) -> String:
	_yukle()
	var onceki := stil
	if stil == "klavye":
		var l := Input.get_connected_joypads()
		stil = kol_stili(int(l[0])) if not l.is_empty() else "xbox"
	var out := _doldur(sablon)
	stil = onceki
	return out


## TUŞLAR satırı: klavye tuşu ve kol düğmesi yan yana.
static func satir(eylem: String) -> String:
	_yukle()
	return _klavye(eylem) + "    " + (kol_sutunu("{%s}" % eylem) if Tuslar.kol.has(eylem) else _s("ls", ""))


## Kaynak metinlerde açık işaret: "{jump} {fire} {turbo} {dash} {start} {select} {yon} {yukari} {asagi}".
const ISARETLER := ["jump", "fire", "turbo", "dash", "start", "select", "yon", "yukari", "asagi"]


static func _doldur(sablon: String) -> String:
	for ad in ISARETLER:
		if sablon.contains("{" + ad + "}"):
			sablon = sablon.replace("{" + ad + "}", _coz(ad))
	return sablon


## Çevrilmiş (TR / EN) ipucu metnine simgeleri uygular. Dokunmatikte çağrılmaz.
static func uygula(s: String) -> String:
	if s.length() < 2:
		return s
	_yukle()
	var anahtar := s + "|" + stil
	if _onbellek.has(anahtar):
		return _onbellek[anahtar]
	var out := s
	for k in _kurallar:
		var r: RegEx = k[0]
		for _n in 4:                       # aynı satırda birden çok (START: ... START: ...)
			var m := r.search(out)
			if m == null:
				break
			out = out.substr(0, m.get_start()) + _doldur(k[1]) + out.substr(m.get_end())
	if out.contains("{"):
		out = _doldur(out)
	_onbellek[anahtar] = out
	return out
