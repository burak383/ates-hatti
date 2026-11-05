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


static func cevir(s: String) -> String:
	if s == "" or not ingilizce():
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
				sonuc += cevir(p) if sira[k] == "s" else p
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
			var c := cevir(satirlar[j])
			degisti = degisti or c != satirlar[j]
			satirlar[j] = c
		if degisti:
			return "\n".join(satirlar)
	if ", " in s:
		var ogeler := s.split(", ")
		var degisti2 := false
		for j in ogeler.size():
			var c := cevir(ogeler[j])
			degisti2 = degisti2 or c != ogeler[j]
			ogeler[j] = c
		if degisti2:
			return ", ".join(ogeler)
	return s
