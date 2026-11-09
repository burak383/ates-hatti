## v5 motoru: oyunun silahları. Eski kodlar (Player.Weapon 0-6) aynı sırada
## kalır ki kapsüller ve kayıtlar uyumlu olsun.
class_name Silahlar
extends RefCounted

const NORMAL := 0
const HIZLI := 1       # H
const YAYILIM := 2     # Y
const LAZER := 3       # L
const ALEV := 4        # A
const GUDUMLU := 5     # G
const ROKET := 6       # R
const SIMSEK := 7      # Z  v5.4 zincir şimşek: vurduğundan yakındakilere sıçrar
const SEKME := 8       # B  v5.4 sekmeli bomba: yerde seker, değince / sonunda patlar

static var _liste: Array = []


static func tum() -> Array:
	if _liste.is_empty():
		_liste = [
			_yap("normal", "", Color(0.55, 0.85, 1.0), "duz", 0.1, false, 4, 1, 0.0, 252.0, 1, 1.6, "oyuncu_normal", "fire_0"),
			_yap("hizli", "H", Color(0.6, 1.0, 0.75), "duz", 0.11, true, 6, 1, 0.0, 300.0, 1, 1.2, "oyuncu_hizli", "fire_1"),
			_yap("yayilim", "Y", Color(1.0, 0.55, 0.45), "duz", 0.17, false, 10, 5, 10.0, 252.0, 1, 2.8, "oyuncu_yayilim", "fire_2"),
			_yap("lazer", "L", Color(0.5, 0.75, 1.0), "lazer", 0.17, false, 5, 5, 0.0, 420.0, 1, 4.0, "oyuncu_lazer", "fire_3"),
			_yap("alev", "A", Color(1.0, 0.6, 0.2), "alev", 0.17, false, 2, 1, 0.0, 300.0, 2, 2.2, "oyuncu_alev", "fire_4"),
			_yap("gudumlu", "G", Color(0.75, 1.0, 0.5), "gudumlu", 0.2, false, 3, 1, 0.0, 204.0, 1, 2.8, "oyuncu_gudumlu", "fire_5"),
			_yap("roket", "R", Color(1.0, 0.7, 0.35), "roket", 0.33, false, 2, 1, 0.0, 144.0, 2, 4.5, "oyuncu_roket", "fire_6"),
			_yap("simsek", "Z", Color(0.55, 0.95, 1.0), "simsek", 0.22, false, 2, 1, 0.0, 460.0, 1, 3.2, "oyuncu_lazer", "fire_7"),
			_yap("sekme", "B", Color(1.0, 0.85, 0.4), "sekme", 0.36, false, 3, 1, 0.0, 190.0, 2, 3.6, "oyuncu_roket", "fire_8"),
		]
	return _liste


static func al(no: int) -> SilahVerisi:
	var l := tum()
	return l[clampi(no, 0, l.size() - 1)]


static func _yap(k: String, h: String, r: Color, t: String, ar: float, s: bool, sn: int, ad: int,
		y: float, hz: float, hs: int, i: float, p: String, ses: String) -> SilahVerisi:
	var v := SilahVerisi.new()
	v.kimlik = k
	v.harf = h
	v.renk = r
	v.tur = t
	v.aralik = ar
	v.surekli = s
	v.sinir = sn
	v.adet = ad
	v.yayilim = y
	v.hiz = hz
	v.hasar = hs
	v.isi = i
	v.parlak = p
	v.ses = ses
	return v
