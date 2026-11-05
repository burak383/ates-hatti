## Ayakta duran keskin nişancı: oyuncuya döner, üç açıdan biriyle nişan
## alır, seri atar. attrs bit 0-1: seride kaç atış.
extends Dusman

const NAMLU := [Vector2(10, -13), Vector2(13, -4), Vector2(10, 0)]

var _seri := 0
var _kalan := 0
var _bekle := 0
var _tepme := 0


func kur() -> void:
	puan = 500
	kutular(2)
	_seri = attrs & 3
	_kalan = _seri
	_bekle = ilk_ates(1)
	kod = 0x24
	yere_otur()


func davran(_delta: float) -> void:
	var o = en_yakin_oyuncu()
	var sol: bool = o == null or o.global_position.x < global_position.x
	kod_attr = (attrs & 0x20) | 0x01 | (0x40 if sol else 0)
	if _tepme > 0:
		_tepme -= 1
		kod_attr |= 0x04
	var f := 1
	if o:
		var dy: float = global_position.y - hedef_noktasi(o).y
		if absf(dy) >= 16.0:
			f = 0 if dy > 0 else 2
	kod = 0x23 + f
	_bekle -= 1
	if _bekle > 0:
		return
	var n: Vector2 = NAMLU[f]
	if sol:
		n.x = -n.x
	var m := nisanla_ates(global_position + n, 3)
	_tepme = 4 if m else 0
	_bekle = 0x0c
	_kalan -= 1
	if _kalan <= 0:
		_kalan = _seri
		_bekle = ates_arasi(0x60)


func oldu() -> void:
	dusus_baslat(0x23)
