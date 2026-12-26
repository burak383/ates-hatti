## 12.67 tuş atama: TUŞLAR sayfasında seçilen klavye tuşları ve kol düğmeleri. Bütün giriş kodu (InputMap, iki kişilik okuma,
## ipucu simgeleri) buradan okur. Kolun yön tuşları, sol çubuğu ve tetikleri (atıl) değişmez.
class_name Tuslar

const ADLAR := {"left": "SOL", "right": "SAĞ", "up": "YUKARI", "down": "AŞAĞI", "jump": "ZIPLA", "fire": "ATEŞ", "turbo": "SÜREKLİ ATEŞ", "dash": "ATIL",
	"select": "SİLAH DEĞİŞTİR", "start": "BAŞLA, DURAKLAT"}
const KLAVYE := {"left": [KEY_LEFT], "right": [KEY_RIGHT], "up": [KEY_UP], "down": [KEY_DOWN], "jump": [KEY_Z], "fire": [KEY_X], "turbo": [KEY_V],
	"dash": [KEY_C, KEY_SPACE], "select": [KEY_SHIFT, KEY_BACKSLASH], "start": [KEY_ENTER]}
## Xbox düzeni (SDL): A ya da Y zıplar, X ateş, B sürekli ateş, LB ya da RB atılır.
const KOL := {"jump": [0, 3], "fire": [2], "turbo": [1], "dash": [9, 10], "select": [4], "start": [6]}
const YASAK_TUS := [KEY_ESCAPE, KEY_F11, KEY_META, KEY_ALT, KEY_PRINT]
const YASAK_KOL := [JOY_BUTTON_GUIDE, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]

static var klavye := KLAVYE.duplicate(true)
static var kol := {}
static var bekleyen := ""          # yeni tuşu beklenen eylem


## Oyunun yanındaki kontroller.cfg kol düğmelerinin başlangıcını değiştirir.
static func _kol_basi() -> Dictionary:
	var out := KOL.duplicate(true)
	var cfg := ConfigFile.new()
	for yol in [OS.get_executable_path().get_base_dir().path_join("kontroller.cfg"), "res://kontroller.cfg"]:
		if cfg.load(yol) == OK:
			for e in out:
				var l := Array(str(cfg.get_value("gamepad", e, "")).split(",", false)).map(func(n: String) -> int: return int(n))
				if not l.is_empty():
					out[e] = l
			break
	return out


## Kayıttaki tabloyu alır (Ayar); bozuk ya da eksikse varsayılan kalır.
static func yukle(k, p) -> void:
	klavye = k.duplicate(true) if _gecerli(k, KLAVYE) else KLAVYE.duplicate(true)
	kol = p.duplicate(true) if _gecerli(p, KOL) else _kol_basi()
	uygula()


static func _gecerli(d, ornek: Dictionary) -> bool:
	return d is Dictionary and d.size() == ornek.size() and ornek.keys().all(func(e: String) -> bool:
		return d.get(e) is Array and not d[e].is_empty() and d[e].all(func(n) -> bool: return n is int))


static func uygula() -> void:
	for e in ADLAR:
		if not InputMap.has_action(e):
			InputMap.add_action(e, 0.5)
		InputMap.action_erase_events(e)
		for k in klavye[e]:
			var t := InputEventKey.new()
			t.physical_keycode = k
			InputMap.action_add_event(e, t)
		for b in kol.get(e, [{"right": JOY_BUTTON_DPAD_RIGHT, "left": JOY_BUTTON_DPAD_LEFT, "down": JOY_BUTTON_DPAD_DOWN, "up": JOY_BUTTON_DPAD_UP}.get(e)]):
			var d := InputEventJoypadButton.new()
			d.button_index = b
			d.device = -1
			InputMap.action_add_event(e, d)
	for x in [["right", JOY_AXIS_LEFT_X, 1.0], ["left", JOY_AXIS_LEFT_X, -1.0], ["down", JOY_AXIS_LEFT_Y, 1.0], ["up", JOY_AXIS_LEFT_Y, -1.0],
			["dash", JOY_AXIS_TRIGGER_RIGHT, 1.0], ["dash", JOY_AXIS_TRIGGER_LEFT, 1.0]]:
		var m := InputEventJoypadMotion.new()
		m.axis = x[1]
		m.axis_value = x[2]
		m.device = -1
		InputMap.action_add_event(x[0], m)
	TusIpucu.tuslar_degisti()


## Eyleme tek tuş verir. Tuş başka bir eylemdeyse o eylem öncekini alır: hiçbir eylem tuşsuz kalmaz.
static func ata(eylem: String, kod: int, kolda: bool) -> void:
	var t := kol if kolda else klavye
	if not t.has(eylem):
		return
	var onceki: Array = t[eylem].filter(func(n: int) -> bool: return n != kod)
	for e in t:
		if e != eylem and kod in t[e]:
			t[e].erase(kod)
			if t[e].is_empty():
				t[e] = onceki
	t[eylem] = [kod]
	uygula()
	Ayar.kaydet()


static func sifirla() -> void:
	yukle(null, null)
	Ayar.kaydet()


static func degisti_mi() -> bool:
	return klavye != KLAVYE or kol != _kol_basi()


## Beklerken basılan ilk uygun tuş atanır (Ayar._input).
static func olay(e: InputEvent) -> void:
	if bekleyen == "":
		return
	if e is InputEventKey and e.pressed and not e.echo:
		var k: int = e.physical_keycode if e.physical_keycode != 0 else e.keycode
		if not k in YASAK_TUS:
			ata(bekleyen, k, false)
			bekleyen = ""
	elif e is InputEventJoypadButton and e.pressed and kol.has(bekleyen) and not e.button_index in YASAK_KOL:
		ata(bekleyen, e.button_index, true)
		bekleyen = ""
