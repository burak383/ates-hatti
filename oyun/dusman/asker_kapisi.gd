## Asker kapısı: görünmez bir kapı; ekrana girince oyuncuya doğru ikişer
## asker gönderir, sonra bir süre bekler.
extends Dusman

var _acik := false
var _bekle := 1
var _tur_kalan := 1
var _isinlandi:= false


func kur() -> void:
	can.zirhli = true
	global_position.x -= 4.0


func davran(_delta: float) -> void:
	if not _acik:
		if global_position.x - dunya.cam.x < Dunya.VIEW.x - 24.0:
			_acik = true
		return
	_bekle -= 1
	if _bekle > 0:
		return
	var o = en_yakin_oyuncu()
	var saga: bool = o != null and o.global_position.x > global_position.x
	if o == null or absf(o.global_position.x - global_position.x) >= 24.0:
		if not dunya.kalabalik_izni():
			_bekle = 1
			return
		if not _isinlandi and dunya.ekranda(global_position, -20.0):


			_isinlandi = true
			_bekle = 16
			var e:= OyuncuGorunum.DogusIsini.new()
			e.position = global_position + Vector2(0, 15)
			e.ust = dunya.cam.y - global_position.y - 24.0
			e.renk = Color(1.0, 0.35, 0.3)
			dunya.efektler.add_child(e)
			dunya.ses("dogus")
			return
		_isinlandi = false
		if dunya.dogur("soldier", global_position, 129 if saga else 0):
			dunya.kalabalik_dogdu()
	_bekle = 0x20
	_tur_kalan -= 1
	if _tur_kalan < 0:
		_tur_kalan = 1
		_bekle = ates_arasi(0x80)
