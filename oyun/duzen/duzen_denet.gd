## 12.52: bölümün oynanabilirlik denetimi. `hizli` haritaya bakar (her işlemden sonra), düğümün kendisi test botunun yol haritasıyla
## (YolHaritasi, gerçek fizik) başlangıçtan çıkışa yol arar ve her karede yalnız birkaç milisaniye çalışır.
class_name DuzenDenet
extends Node

signal bitti
const BUTCE_US := 9000
const EN_COK_SORUN := 40
const DUZ_PATRON := 22          # patronun solunda düz zemin (sütun)
const DUZ_ARA := 18
const UCAN := ["U", "W", "Y", "O", "A", "S"]     # altında zemin aranmayanlar

var sorunlar: Array = []        # [{x, y, metin}]
var ilerleme := 0.0
var surer := false
var _yol: Arama
var _kap: SubViewport
var _bas := Vector2.ZERO
var _bekle := 0


static func _ekle(l: Array, x: int, y: int, metin: String) -> void:
	if l.size() < EN_COK_SORUN:
		l.append({"x": x, "y": y, "metin": metin})


## Patronun solunda kaç sütun aynı hizada, üstü açık zemin var.
static func _duz(v: DuzenVeri, x: int, g: int, yon: int) -> int:
	var n := 0
	while n < 60 and v.zemin_satiri(x + yon * (n + 1), g - 2) == g:
		if range(3, 8).any(func(k: int) -> bool: return v.kati(x + yon * (n + 1), g - k)):
			break
		n += 1
	return n


static func hizli(v: DuzenVeri) -> Array:
	var l := []
	var b := v.bul("*")
	if b.x < 0:
		_ekle(l, 4, v.boy - 5, "BAŞLANGIÇ YOK")
	elif v.zemin_satiri(b.x, b.y) == v.boy:
		_ekle(l, b.x, b.y, "BAŞLANGICIN ALTINDA ZEMİN YOK")
	if v.cikis() < 24:
		_ekle(l, v.en - 1, v.boy - 4, "SAĞ KENARDA ZEMİN YOK")
	for ara in [false, true]:
		var p := v.bul("Q" if ara else "@")
		if p.x < 0:
			continue
		var g := v.zemin_satiri(p.x, p.y)
		if g == v.boy:
			_ekle(l, p.x, p.y, "ALTINDA ZEMİN YOK")
			continue
		var gerek := DUZ_ARA if ara else DUZ_PATRON
		var sol := _duz(v, p.x, g, -1)
		var sag := v.en - 1 - p.x
		if sol < gerek:
			_ekle(l, p.x - sol - 1, g, "PATRONUN SOLUNDA %d SÜTUN DÜZ ZEMİN GEREKİR" % gerek)
		if sag < 5 or _duz(v, p.x, g, 1) < 4:
			_ekle(l, p.x, p.y, "PATRONUN SAĞINDA 5 SÜTUN DÜZ ZEMİN GEREKİR")
		elif not ara and sag > 16:
			_ekle(l, p.x, p.y, "PATRON SAĞ KENARA EN ÇOK 16 SÜTUN UZAK OLABİLİR")
	var q := v.bul("Q")
	var a := v.bul("@")
	if q.x >= 0 and a.x >= 0 and a.x - q.x < 34:
		_ekle(l, q.x, q.y, "ARA PATRON PATRONA ÇOK YAKIN")
	for y in v.boy:
		for x in v.en:
			var c: String = v.zemin[y][x]
			if c == "." or DuzenVeri.KATI.contains(c) or not (DuzenListe.dusman_mi(c) or c in ["}", "'", "!"]) or c in ["@", "Q"]:
				continue
			if c in ["P", "\""]:
				if not (v.h(x - 1, y) + v.h(x + 1, y) + v.h(x, y + 1)).contains("~"):
					_ekle(l, x, y, "SU YÜZEYİNE KONMALI")
			elif c in ["}", "'"]:
				if not v.kati(x, y - 1) and v.h(x, y - 1) != "=":
					_ekle(l, x, y, "TAVANIN HEMEN ALTINA KONMALI")
				elif c == "}" and v.zemin_satiri(x, y) == v.boy:
					_ekle(l, x, y, "ALTINDA ZEMİN YOK")
			elif not c in UCAN and v.zemin_satiri(x, y) == v.boy:
				_ekle(l, x, y, "ALTINDA ZEMİN YOK")
	return l


## Yol haritasının adım adım çalışan araması. Var olan bir yolu çabuk bulsun diye hedefe yakın yeri önce açar.
class Arama extends YolHaritasi:
	var g := {}
	var yigin: Array = []
	var kapali := {}
	var uzak := 0            # ulaşılan en sağdaki yer (düğüm)
	var sonuc := 0           # 0 sürüyor, 1 yol var, -1 yok
	var _ilk := 0

	func basla(bas: int) -> void:
		_ilk = bas
		uzak = bas
		g = {bas: 0.0}
		yigin = [[_h(bas), bas]]
		kapali.clear()

	func adim(us: int) -> void:
		var son := Time.get_ticks_usec() + us
		while sonuc == 0 and Time.get_ticks_usec() < son:
			if yigin.is_empty():
				if ayrintili:
					sonuc = -1
					return
				ayrintili = true      # ikinci turda daha çok zıplama açısı denenir
				for d in dugumler.values():
					d.kenar = null
				basla(_ilk)
			var k: int = _pop(yigin)[1]
			if kapali.has(k):
				continue
			kapali[k] = true
			if dugumler[k].x > dugumler[uzak].x:
				uzak = k
			if dugumler[k].x >= hedef_x:
				sonuc = 1
				return
			for e in kenarlar(k):
				var c: float = g[k] + e.maliyet
				if not g.has(e.to) or c < g[e.to]:
					g[e.to] = c
					_push(yigin, [c * 0.25 + _h(e.to), e.to])


## Denetimi başlatır; bitince `bitti` yayılır ve `sorunlar` doludur.
func denetle(v: DuzenVeri) -> void:
	_birak()
	sorunlar = hizli(v)
	ilerleme = 0.0
	surer = true
	var b := v.bul("*")
	if b.x < 0 or v.zemin_satiri(b.x, b.y) == v.boy or v.cikis() < 24:
		_son()
		return
	_kap = SubViewport.new()           # kendi fizik dünyası
	_kap.size = Vector2i(2, 2)
	_kap.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_kap)
	var d := DuzenDunya.new()
	d.visible = false
	_kap.add_child(d)
	d.ac(v, false)
	d.fizik_kur()
	_yol = Arama.new(d)
	var p := v.bul("@")
	_yol.hedef_x = p.x * 16.0 + 8.0 - 150.0 if p.x >= 0 else v.cikis() * 16.0
	_bas = Vector2(b.x * 16.0 + 8.0, d.fizik.zemin_y(b.x * 16.0 + 8.0, b.y * 16.0 + 8.0))
	_bekle = 3


func _physics_process(_dt: float) -> void:
	if _yol == null:
		return
	if _bekle > 0:                      # gövdeler fizik uzayına yerleşsin
		_bekle -= 1
		if _bekle == 0:
			_yol.basla(_yol.dugum(_bas.x, _bas.y))
		return
	_yol.adim(BUTCE_US)
	var u: Dictionary = _yol.dugumler[_yol.uzak]
	ilerleme = clampf((u.x - _bas.x) / maxf(1.0, _yol.hedef_x - _bas.x), 0.0, 1.0)
	if _yol.sonuc != 0:
		if _yol.sonuc < 0:
			_ekle(sorunlar, floori(u.x / 16.0), floori(u.y / 16.0) - 1, "BURADAN İLERİ GEÇİLEMİYOR")
		_son()


func _son() -> void:
	_birak()
	surer = false
	bitti.emit()


func _birak() -> void:
	_yol = null
	if _kap:
		_kap.queue_free()
		_kap = null
