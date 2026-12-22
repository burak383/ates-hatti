## Bataklık gaz bacası: fokurdar, parlar, sonra soluna yere çöken zehirli
## bir gaz bulutu salar. Yok edilemez. attrs: evre (x 30 kare).
extends Dusman

const ARA := 210
const UYAR := 50

var _t := 0
var _evre := 0


func kur() -> void:
	can.zirhli = true
	yere_otur(0)
	global_position.y = floorf((global_position.y + 15.0) / 16.0) * 16.0
	_t = 40 + attrs * 30
	sprite.position.y = -10.0      # zemin çizgisi


func _ekran_disi() -> bool:
	return global_position.x - dunya.cam.x < -200


func davran(_delta: float) -> void:
	_t -= 1
	var sx: float = global_position.x - dunya.cam.x
	match _evre:
		0:
			if _t <= 0 and sx < Dunya.VIEW.x - 40 and sx > 40:
				_evre = 1
				_t = UYAR
				dunya.ses("gas")
		1:
			if _t <= 0:
				dunya.dogur("zehir_gazi", global_position + Vector2(70, -20), int(global_position.y))
				_evre = 0
				_t = ates_arasi(ARA)
	anahtar = "baca_%d" % (1 if _evre == 1 and Erisim.bit(_t, 2) == 0 else 0)
