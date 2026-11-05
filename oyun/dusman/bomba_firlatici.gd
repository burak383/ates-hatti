## Bomba fırlatıcı: dekorun ardından bomba atar (görünmez, vurulmaz).
## attrs bit 0-1: seride bomba - 1; bit 5: bombalar sola düşer.
extends Dusman

var _seri := 0
var _kalan := 0
var _bekle := 0
var _acik := false


func kur() -> void:
	can.zirhli = true
	_seri = attrs & 3
	_kalan = _seri


func davran(_delta: float) -> void:
	var sx: float = global_position.x - dunya.cam.x
	if not _acik:
		if sx < Dunya.VIEW.x - 32.0:
			_acik = true
			_bekle = ilk_ates(1)
		return
	if sx < 32.0:
		queue_free()
		return
	_bekle -= 1
	if _bekle > 0:
		return
	dunya.dogur("grenade", global_position, ((attrs << 2) & 0x80) | 0x02)
	_bekle = 0x18
	_kalan -= 1
	if _kalan < 0:
		_kalan = _seri
		_bekle = ates_arasi(0x63)
