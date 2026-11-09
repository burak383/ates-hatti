## v5.5: en iyiler listesinin bir satırı (sıra, ad, puan, bölüm, ek bilgi)
## hizalı sütunlarda. Ad girişi ve menüdeki EN İYİLER sayfası kullanır.
class_name SkorSatiri
extends Node2D

var _sira: Yazi
var _ad: Yazi
var _puan: Yazi
var _bolum: Yazi
var _ek: Yazi


func kur(sira: int, ad: String, puan: int, bolum: int, renk: Color, ek := "", x0 := 104.0) -> void:
	_sira = _y(Vector2(x0 + 16, 0), "%d." % sira, renk, Yazi.Hiza.SAG)
	_ad = _y(Vector2(x0 + 24, 0), ad, renk)
	_puan = _y(Vector2(x0 + 168, 0), str(puan), renk, Yazi.Hiza.SAG)
	_bolum = _y(Vector2(x0 + 178, 0), "B%d" % bolum, renk.darkened(0.15))
	_ek = _y(Vector2(x0 + 206, 0), ek, renk.darkened(0.3))


func ad_yaz(ad: String) -> void:
	_ad.text = ad


func _y(p: Vector2, t: String, c: Color, h := Yazi.Hiza.SOL) -> Yazi:
	var y := Yazi.new()
	y.position = p
	y.text = t
	y.color = c
	y.hiza = h
	add_child(y)
	return y
