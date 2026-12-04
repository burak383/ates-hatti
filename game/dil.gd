## v4.0: the game's languages. The scripts are written in Turkish; with
## English chosen (AYARLAR > DİL / LANGUAGE) every text drawn by Yazi passes
## through `cevir`: the exact text from assets/dil/en.json, else a pattern
## ("BÖLÜM %d", "%s PATLADI!": the %s part is translated too), else line by
## line, else a comma list item by item. A text not found stays Turkish.
class_name Dil
extends RefCounted

static var _tablo := {}
static var _desenler: Array = []       # [RegEx, key, english]
static var _yuklu := false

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
	_yuklu = true
	var yol := "res://assets/dil/en.json"
	if not FileAccess.file_exists(yol):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(yol))
	if not d is Dictionary:
		return
	_tablo = d
	for k in d:
		if "%d" in k or "%s" in k:
			var desen := "^" + _kacir(k).replace("%d", "(-?\\d+)").replace("%s", "(.+?)") + "$"
			var r := RegEx.new()
			if r.compile(desen) == OK:
				_desenler.append([r, k, d[k]])


static func _kacir(s: String) -> String:
	var out := ""
	for ch in s:
		if ch in "\\.^$|?*+()[]{}":
			out += "\\" + ch
		else:
			out += ch
	return out


static func ingilizce() -> bool:
	return Ayar.dil == "en"


## v5.56: çeviri + (dokunmatik değilken) düğme simgeleri (TusIpucu: klavye / Xbox / PlayStation / Switch).
static func cevir(s: String) -> String:
	if s == "":
		return s
	var r := _cevir(s)
	if dokunmatik:
		return r
	if "\n" in r:
		var satirlar := r.split("\n")
		for j in satirlar.size():
			satirlar[j] = TusIpucu.uygula(satirlar[j])
		return "\n".join(satirlar)
	return TusIpucu.uygula(r)


static func _cevir(s: String) -> String:
	if dokunmatik:
		s = _dok(s)
	if not ingilizce():
		return s
	if not _yuklu:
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
	return s
