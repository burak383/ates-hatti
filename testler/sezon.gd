## Sezon yolu ve özel gün etkinlikleri: puan, ödül, ay ve yıl geçişi, bozuk kayıt.
extends Node

var say := 0
var hata := 0


func dene(ok: bool, ne: String) -> void:
	say += 1
	if not ok:
		hata += 1
		print("HATA ", ne)


func _bos() -> void:
	Ayar.sezon = {}
	Ayar.etkinlik = {}
	Ayar.kredi = 0
	Ayar.gorunum_acik = []
	Magaza.deneme = ""


func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	Magaza.sabit_gun = Sezon._gun(2027, 3, 5)      # etkinliksiz gün
	_bos()
	dene(Sezon.adim() == 0 and Sezon.isle().is_empty() and not Sezon.etkin_mi() and Sezon.etkinlik().ad == "ÇOCUK BAYRAMI" and Sezon.kalan_gun() == 27, "boş sezon")
	for i in 65:
		Sezon.olay("dusman")
	dene(Sezon.adim() == 0, "bir puan eksik")
	Magaza.deneme = "y_kalp"
	Sezon.olay("dusman")
	Magaza.deneme = ""
	dene(Sezon.adim() == 0, "deneme koşusu sayılmaz")
	Sezon.olay("dusman")
	Sezon.olay("merdiven")
	dene(Sezon.adim() == 1 and Sezon.isle().size() == 1 and Ayar.kredi == 20 and Sezon.isle().is_empty(), "ilk adım bir kez ödenir")
	for i in 200:
		Sezon.olay("bolum")
	dene(Ayar.sezon.puan == Sezon.esik(25) and Sezon.adim() == 25, "puan sınırda durur")
	var l := Sezon.isle()
	var toplam: int = Sezon.KREDI.reduce(func(a: int, b: int) -> int: return a + b)
	dene(l.size() == 24 and Ayar.kredi == toplam and Ayar.gorunum_acik == [Sezon.urun().substr(2)] and Magaza.tak(Sezon.urun()) == "takildi" and Sezon.isle().is_empty(), "bütün yol")
	Ayar.silah_renk = "sl_asil"
	# ay değişir
	var once := Sezon.urun()
	Magaza.sabit_gun = Sezon._gun(2027, 4, 1)
	dene(Sezon.adim() == 0 and Sezon.urun() != once and Sezon.isle().is_empty() and Sezon.kalan_gun() == 30, "yeni ay baştan başlar")
	# aynı ürün ikinci kez kazanılırsa kredi
	_bos()
	Ayar.gorunum_acik = [Sezon.urun().substr(2)]
	Ayar.sezon = {"no": Sezon.no(), "puan": Sezon.esik(25), "alinan": 24}
	Sezon.isle()
	dene(Ayar.kredi == Sezon.TEKRAR and Ayar.gorunum_acik.size() == 1, "ürün varsa kredi")
	# yılbaşı iki yıla yayılır
	_bos()
	Magaza.sabit_gun = Sezon._gun(2026, 12, 31)
	var k: String = Sezon.etkinlik().kimlik
	dene(Sezon.etkin_mi() and k == "yeniyil_2026", "yılbaşı etkin")
	dene(Sezon.duyur() and not Sezon.duyur() and Sezon.sus().size() == 2, "bir kez duyurulur")
	for i in 260:
		Sezon.olay("dusman")
	Sezon.isle()
	Magaza.sabit_gun = Sezon._gun(2027, 1, 5)
	dene(Sezon.etkinlik().kimlik == k and Sezon.durum().say[0] == 250 and Sezon.durum().alinan == 17, "yıl geçişinde sayaç sürer")
	for i in 5:
		Sezon.olay("patron")
		Sezon.olay("bolum")
	Ayar.sezon.alinan = Sezon.adim()
	Ayar.kredi = 0
	dene(Sezon.isle().size() == 3 and Ayar.kredi == 200 and "sl_seker" in Ayar.gorunum_acik and Sezon.isle().is_empty(), "görevler ve hediye bir kez")
	Magaza.sabit_gun = Sezon._gun(2027, 1, 6)
	dene(not Sezon.etkin_mi() and Sezon.etkinlik().kimlik == "dostluk_2027", "etkinlik biter, sıradaki gelir")
	# takvim: çakışma yok, ürünler tanımlı
	var son := 0
	var dolu := {}
	for g in 730:
		Magaza.sabit_gun = Sezon._gun(2027, 1, 1) + g
		var e := Sezon.etkinlik()
		dene(e.bas >= son or dolu.has(e.kimlik), "etkinlikler çakışmaz " + e.kimlik)
		if not dolu.has(e.kimlik):
			dolu[e.kimlik] = true
			son = e.son
	dene(dolu.size() >= 14, "iki yılın etkinlikleri")
	_bos()
	for u in Sezon.URUN + Sezon.ETKINLIK.map(func(e: Array) -> String: return e[6]):
		dene(Magaza.bilgi(u).has("yol") and not Magaza.bilgi(u).has("fiyat") and Magaza.al(u) == "" and Gorunum.RAF[u.left(1)][1].any(func(r: Dictionary) -> bool: return r.id == u.substr(2)), "ödül satılmaz " + u)
	for e in Sezon.ETKINLIK:
		for g in e[5]:
			dene(Sezon.GOREV_AD.has(g[0]), "görev adı " + g[0])
	# kayıt süzgeci
	dene(Sezon.suz_sezon({"no": 5.0, "puan": 1e9, "alinan": -3}) == {"no": 5, "puan": Sezon.esik(25), "alinan": 0} and Sezon.suz_sezon({"no": "x"}) == {} and Sezon.suz_sezon(null) == {}, "bozuk sezon")
	dene(Sezon.suz_etkinlik({"no": "a_1", "say": [1.0, "x", 1e9], "alinan": 255.0}) == {"no": "a_1", "say": [1, 0, 9999], "alinan": 31} and Sezon.suz_etkinlik({"no": "a", "say": [1]}) == {}, "bozuk etkinlik")
	Magaza.sabit_gun = -1
	_bos()
	print("SEZON ", say - hata, "/", say, " hata=", hata)
	get_tree().quit(int(hata > 0))
