## Ana menüden açılan SEZON sayfası: ayın ödül yolu ve süren ya da sıradaki özel gün etkinliği (Sezon).
class_name SezonSayfasi
extends Node2D

const SEKMELER := [["yol", "SEZON YOLU"], ["gun", "ETKİNLİK"]]
const EN := 292.0                  # sol taraf; sağda büyük ödülün kartı durur
const KART := Rect2(302, 14, 96, 120)
const HUCRE := Vector2(35, 31)

var gun := false                   # ETKİNLİK sekmesi


## Büyük ödülün ürün kimliği.
func odul() -> String:
	return Sezon.etkinlik().urun if gun else Sezon.urun()


func _ready() -> void:
	if gun:
		_etkinlik()
	else:
		_yol()


func _yaz(metin: String, x: float, y: float, renk := BaslikEkrani.CELIK_YAZI, boy := 0.8, hiza := Yazi.Hiza.SOL, en := 0.0) -> void:
	var w := Yazi.new()
	w.text = metin
	w.color = renk
	w.golge = true
	w.hiza = hiza
	w.scale = Vector2.ONE * (boy if en == 0.0 else minf(boy, en / maxf(1.0, Yazi.width_of(metin))))
	w.position = Vector2(x, y)
	add_child(w)


func _yol() -> void:
	var a := Sezon.adim()
	_yaz(Dil.cevir("ADIM %d / 25") % a, 0, 0, BaslikEkrani.SARI)
	_yaz(Dil.cevir("%d GÜN KALDI") % Sezon.kalan_gun(), EN, 0, BaslikEkrani.SOLUK, 0.8, Yazi.Hiza.SAG)
	for i in 24:
		var h := _hucre(i)
		_yaz(str(i + 1), h.position.x + 3, h.position.y + 2, BaslikEkrani.SOLUK, 0.55)
		_yaz(str(Sezon.KREDI[i]), h.end.x - 3, h.position.y + 18, Color("ffe6a6") if i >= a else Color("8cf0a0"), 0.8, Yazi.Hiza.SAG)
	_yaz(Dil.cevir("ADIM %d / 25") % 25, KART.get_center().x, 0, BaslikEkrani.SARI, 0.8, Yazi.Hiza.ORTA, KART.size.x)


func _hucre(i: int) -> Rect2:
	return Rect2(Vector2(i % 8, i / 8) * (HUCRE + Vector2(1.6, 4.5)) + Vector2(0, 30), HUCRE)


func _etkinlik() -> void:
	var e := Sezon.etkinlik()
	var acik := Sezon.etkin_mi()
	var kalan: int = (e.son if acik else e.bas) - Magaza.bugun()
	_yaz(e.ad, 0, 0, BaslikEkrani.SARI, 1.0, Yazi.Hiza.SOL, 190)
	_yaz(Dil.cevir("%d GÜN KALDI" if acik else "%d GÜN SONRA") % kalan, EN, 1, BaslikEkrani.SOLUK, 0.8, Yazi.Hiza.SAG)
	for i in e.gorev.size():
		var g: Array = e.gorev[i]
		var n: int = Sezon.durum().say[i] if acik else 0
		var y: float = 24.0 + i * 37.0
		var bitti: bool = n >= g[1]
		_yaz(Sezon.GOREV_AD[g[0]], 8, y + 5, BaslikEkrani.CELIK_YAZI, 0.9, Yazi.Hiza.SOL, 150)
		_yaz("%d / %d" % [n, g[1]], EN - 70, y + 6, Color("8cf0a0") if bitti else BaslikEkrani.SOLUK, 0.8, Yazi.Hiza.SAG)
		_yaz("+%d" % Sezon.GOREV_KREDI, EN - 8, y + 5, Color("8cf0a0") if bitti else Color("ffe6a6"), 0.9, Yazi.Hiza.SAG)
	_yaz("ÜÇ GÖREV BİTİNCE", KART.get_center().x, 1, BaslikEkrani.SARI, 0.8, Yazi.Hiza.ORTA, KART.size.x)


func _cubuk(r: Rect2, oran: float) -> void:
	CizHD.levha(self, r, Color("16223a"), Color("0b1120"), 2.0, Color("4d6488"), 0.5)
	if oran > 0.0:
		CizHD.levha(self, Rect2(r.position + Vector2(0.6, 0.6), Vector2(maxf(3.0, (r.size.x - 1.2) * minf(1.0, oran)), r.size.y - 1.2)), Color("ffb648"), Color("c8641e"), 1.6, Color.TRANSPARENT, 0.0)


func _tik(p: Vector2) -> void:
	HudHD.cizgi(self, PackedVector2Array([p + Vector2(-3, 0), p + Vector2(-0.8, 2.4), p + Vector2(3.4, -2.8)]), Color("8cf0a0"), 1.6)


func _para(p: Vector2, c: Color) -> void:
	HudHD.yay(self, p, 3.2, 0, TAU, c, 1.1)
	HudHD.daire(self, p, 1.2, c)


func _draw() -> void:
	if gun:
		for i in 3:
			var y: float = 24.0 + i * 37.0
			var bitti: bool = Sezon.etkin_mi() and Sezon.durum().say[i] >= Sezon.etkinlik().gorev[i][1]
			CizHD.levha(self, Rect2(0, y, EN, 32), Color("2a4436") if bitti else Color("1d2942"), Color("14241d") if bitti else Color("10182a"), 3.0, Color("4d6488"), 0.6)
			_cubuk(Rect2(8, y + 22, EN - 16, 5), Sezon.durum().say[i] / float(Sezon.etkinlik().gorev[i][1]) if Sezon.etkin_mi() else 0.0)
			_para(Vector2(EN - 42, y + 11), Color("ffc868"))
		return
	var a := Sezon.adim()
	var bas := Sezon.esik(a)
	_cubuk(Rect2(0, 15, EN, 8), (Ayar.sezon.puan - bas) / float(Sezon.esik(a + 1) - bas) if a < 25 else 1.0)
	for i in 24:
		var h := _hucre(i)
		var alindi := i < a
		var buyuk := i % 5 == 4
		CizHD.levha(self, h, Color("2a4436") if alindi else (Color("4a3a1c") if buyuk else Color("1d2942")), Color("14241d") if alindi else (Color("2a1e0c") if buyuk else Color("10182a")), 2.5,
			Color("ffc868") if i == a or buyuk and not alindi else Color("3c4f70"), 1.2 if i == a else 0.6)
		if alindi:
			_tik(h.position + Vector2(HUCRE.x - 8, 8))
		_para(h.position + Vector2(6.5, 22), Color("8cf0a0") if alindi else Color("ffc868"))
