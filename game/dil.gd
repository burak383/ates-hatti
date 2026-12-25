## Oyunun dilleri. Betikler Türkçe yazılır; başka dil seçiliyse Yazi'nin çizdiği her metin `cevir`den geçer:
## assets/dil/<dil>.json içinde birebir metin, yoksa kalıp ("BÖLÜM %d", "%s PATLADI!": %s de çevrilir), yoksa satır satır,
## yoksa virgüllü liste öğe öğe. Dilde olmayan metin İngilizcesiyle, o da yoksa Türkçe kalır (`eksik` listesine girer).
class_name Dil
extends RefCounted

## Seçilebilir diller; Ayar.dil -> menüde görünen ad.
const ADLAR := {"tr": "TÜRKÇE", "en": "ENGLISH", "de": "DEUTSCH", "fr": "FRANÇAIS", "es": "ESPAÑOL", "it": "ITALIANO", "pt": "PORTUGUÊS", "ja": "日本語", "ko": "한국어", "ru": "РУССКИЙ", "ar": "العربية"}

static var _tablo := {}
static var _desenler: Array = []       # [RegEx, key, english]
static var _yuklu := ""               # tablodaki dil
static var eksik := {}                 # çevirisi bulunamayan metinler (yalnız editörde toplanır, testler/menu_tur.gd yazar)
static var _cikan := {}                # çeviri sonucu: yeniden sorulursa eksik sayılmaz

## v5.53: dokunmatik denetimler görünürken ipuçları klavye/kol tuşları yerine ekrandaki
## düğmeleri anlatır. Dokunmatik katman (Dokunmatik) görünürlüğü değişince `dokunmatik_ayarla`
## çağırır; Yazi'ler `Ayar.girdi_degisti` ile metinlerini canlı yeniler.
static var dokunmatik := false

## Tam eşleşme: özgün (klavye/kol) metin -> dokunmatik metin.
const DOK_TAM := {
	"> / SOL ÇUBUK": "JOYSTICK",
	"Z / A": "ZIPLA",
	"X / X": "ATEŞ",
	"YUKARI + ATEŞ": "JOYSTICK YUKARI + ATEŞ",
	"AŞAĞI": "JOYSTICK AŞAĞI",
	"START'A BAS": "EKRANA DOKUN",
	"START": "DOKUN",
	"{start}": "DOKUN",
	"{asagi}": "JOYSTICK AŞAĞI",
}
## Parça değiştirme (sırayla; uzun olan önce): [aranan, yerine].
const DOK_PARCA := [
	["HAZIR!  BAŞLAMAK İÇİN START YA DA A", "HAZIR!  BAŞLAMAK İÇİN EKRANA DOKUN"],
	["START: DEVAM     SELECT: ANA MENÜ", "DEVAM / ANA MENÜ DÜĞMESİNE DOKUN"],
	["A: İLERİ   START: ATLA", "EKRANA DOKUN: İLERİ   DURAKLAT: ATLA"],
	["ZIPLA / ATEŞ: HIZLANDIR", "EKRANA DOKUN: HIZLANDIR"],
	["ZIPLA / ATEŞ: GEÇ", "EKRANA DOKUN: GEÇ"],
	["YUKARI/AŞAĞI: HARF   SAĞ: SONRAKİ   SOL: SİL   START: TAMAM", "JOYSTICK: HARF / SONRAKİ / SİL   DURAKLAT: TAMAM"],
	["SELECT BASILI TUT: AŞIRI YÜKLEME", "SİLAH BASILI TUT: AŞIRI YÜKLEME"],
	["SELECT: SİLAH DEĞİŞTİR", "SİLAH DÜĞMESİ: DEĞİŞTİR"],
	["KAÇIŞ: C / LB-RB / AŞAĞI+ZIPLA = ATIL", "KAÇIŞ: ATIL DÜĞMESİ"],
	["KAÇIŞ: C / LB-RB = ATIL", "KAÇIŞ: ATIL DÜĞMESİ"],
	["C / LB-RB", "ATIL"],
	["START: ", "DURAKLAT: "],
	["SELECT: ", "SİLAH: "],
]


## Bir giriş adının (klavye / kol / dokunmatik) etiketi: tek merkez. `ad`: ilerle, zipla, ates,
## yukari_ates, yat, atil, silah, duraklat, dokun; `normal` dokunmatik değilken döner.
static func tus(ad: String, normal := "") -> String:
	if not dokunmatik:
		return normal
	match ad:
		"ilerle": return "JOYSTICK"
		"zipla": return "ZIPLA"
		"ates": return "ATEŞ"
		"yukari_ates": return "JOYSTICK YUKARI + ATEŞ"
		"yat": return "JOYSTICK AŞAĞI"
		"atil": return "ATIL"
		"silah": return "SİLAH"
		"duraklat": return "DURAKLAT"
		"dokun": return "EKRANA DOKUN"
	return normal


static func dokunmatik_ayarla(v: bool) -> void:
	if v == dokunmatik:
		return
	dokunmatik = v
	Ayar.girdi_degisti.emit()


static func izle(f: Callable) -> void:
	if not Ayar.girdi_degisti.is_connected(f):
		Ayar.girdi_degisti.connect(f)


static func _dok(s: String) -> String:
	if DOK_TAM.has(s):
		return DOK_TAM[s]
	for p in DOK_PARCA:
		if s.contains(p[0]):
			s = s.replace(p[0], p[1])
	return s


static func _yukle() -> void:
	_yuklu = Ayar.dil
	_tablo = {}
	_desenler = []
	for d in ["en", Ayar.dil]:
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dil/%s.json" % d))
		if j is Dictionary:
			_tablo.merge(j, true)
	for k in _tablo:
		if "%d" in k or "%s" in k:
			var r := RegEx.new()
			if r.compile("^" + _kacir(k).replace("%d", "(-?\\d+)").replace("%s", "(.+?)") + "$") == OK:
				_desenler.append([r, k, _tablo[k]])


static func _kacir(s: String) -> String:
	var out := ""
	for ch in s:
		if ch in "\\.^$|?*+()[]{}":
			out += "\\" + ch
		else:
			out += ch
	return out


## 12.26: Label, Button ve LineEdit metinleri (ağ ekranları) motorun çeviri yolundan dil tablosuna bakar.
class Ceviri extends Translation:
	func _get_message(kaynak: StringName, _baglam: StringName) -> StringName:
		var r := Dil._cevir(String(kaynak))
		if Ayar.dil == "ar" and r != String(kaynak):
			r = "\u2067" + r + "\u2069"          # denetimler soldan sağa dizilir, içindeki cümle sağdan sola
		return &"" if r == String(kaynak) else StringName(r)


static var _ceviri: Ceviri


static func denetimler() -> void:
	if _ceviri:
		TranslationServer.remove_translation(_ceviri)
	_ceviri = Ceviri.new()
	_ceviri.locale = Ayar.dil
	TranslationServer.add_translation(_ceviri)
	TranslationServer.set_locale(Ayar.dil)
	# seçim sayfasında bütün dillerin adı okunur: iki yazı da yedekte durur, seçili dil önce
	var yedek: Array[Font] = []
	for d: String in (["ko", "ja"] if Ayar.dil == "ko" else ["ja", "ko"]):
		yedek.append(load("res://assets/yazi/cjk_%s.otf" % d))
	yedek.append(load("res://assets/yazi/kiril.ttf"))
	yedek.append(load("res://assets/yazi/arapca.ttf"))
	for f: Font in [Yazi.HD_FONT, Gosterge.HUD_FONT, HudHD.F_PIKSEL, ThemeDB.fallback_font]:
		f.fallbacks = yedek
	DisplayServer.window_set_title("Ateş Hattı" if turkce() else "Line of Fire")


## Japonca, Korece, Arapça ve Rusça: yazı her görünümde HD çizilir, harfleri assets/yazi/cjk_<dil>.otf, arapca.ttf ve kiril.ttf taşır (araclar/grafik/yazi_cjk.py).
static func genis() -> bool:
	return Ayar.dil in ["ja", "ko", "ar", "ru"]


## Cihazın dili bizde varsa o, yoksa İngilizce.
static func cihaz() -> String:
	var d := OS.get_locale_language()
	return d if ADLAR.has(d) else "en"


static func turkce() -> bool:
	return Ayar.dil == "tr"


static func ingilizce() -> bool:
	return Ayar.dil == "en"


## v5.56: çeviri + (dokunmatik değilken) düğme simgeleri (TusIpucu: klavye / Xbox / PlayStation / Switch).
static func cevir(s: String) -> String:
	if s == "":
		return s
	var r := _cevir(s)
	if OS.has_feature("editor") and r != s:
		_cikan[r] = true
	if dokunmatik:
		return r
	if "\n" in r:
		var satirlar := r.split("\n")
		for j in satirlar.size():
			satirlar[j] = TusIpucu.uygula(satirlar[j])
		return "\n".join(satirlar)
	return TusIpucu.uygula(r)


## 12.48: iki dilli tablolar (telsiz, hat adları, final): Türkçesi anahtardır; öteki dillerin tablosunda yoksa İngilizcesi.
static func iki(tr: String, en: String) -> String:
	if turkce():
		return tr
	if ingilizce():
		return en
	var c := _cevir(tr)
	return c if c != tr else en


static func _cevir(s: String) -> String:
	if dokunmatik:
		s = _dok(s)
	if turkce():
		return s
	if _yuklu != Ayar.dil:
		_yukle()
	if _tablo.has(s):
		return _tablo[s]
	for d in _desenler:
		var m: RegExMatch = d[0].search(s)
		if m == null:
			continue
		var out: String = d[2]
		# fill the english text's placeholders with the matched parts in order
		var parcalar := []
		for i in range(1, m.get_group_count() + 1):
			parcalar.append(m.get_string(i))
		var anahtar: String = d[1]
		var sira := []
		var i := 0
		while i < anahtar.length() - 1:
			if anahtar[i] == "%" and (anahtar[i + 1] == "d" or anahtar[i + 1] == "s"):
				sira.append(anahtar[i + 1])
				i += 2
			else:
				i += 1
		var k := 0
		var sonuc := ""
		i = 0
		while i < out.length():
			if i < out.length() - 1 and out[i] == "%" and (out[i + 1] == "d" or out[i + 1] == "s") and k < parcalar.size():
				var p: String = parcalar[k]
				sonuc += _cevir(p) if sira[k] == "s" else p
				k += 1
				i += 2
			else:
				sonuc += out[i]
				i += 1
		return sonuc
	if "\n" in s:
		var satirlar := s.split("\n")
		var degisti := false
		for j in satirlar.size():
			var c := _cevir(satirlar[j])
			degisti = degisti or c != satirlar[j]
			satirlar[j] = c
		if degisti:
			return "\n".join(satirlar)
	if ", " in s:
		var ogeler := s.split(", ")
		var degisti2 := false
		for j in ogeler.size():
			var c := _cevir(ogeler[j])
			degisti2 = degisti2 or c != ogeler[j]
			ogeler[j] = c
		if degisti2:
			return ", ".join(ogeler)
	if OS.has_feature("editor") and s.length() > 2 and s.to_lower() != s.to_upper() and not _cikan.has(s):
		eksik[s] = true
	return s
