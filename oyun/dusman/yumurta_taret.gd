## Yumurta tareti: üç bacaklı beyaz bir yumurta. Kapalıyken kabuğu zırhtır;
## birkaç saniyede bir yükselir, bir yarık açar, üç nişanlı atış yapar ve
## kapanır: açıkken vur. 6 isabet. Dokunmak zararsız.
extends Dusman

const BEKLE := 120
const NAMLU := Vector2(-12, -36)

var _sola := true
var _t := 0
var _evre := 0
var _atis := 0
var _kare := 0
var _tepme := -1                  # v5.39: atıştan beri kare (geri tepme)


func kur() -> void:
	puan = 800
	can.kur(6)
	kutular(0, Rect2(-15, -52, 30, 52), Rect2(-15, -52, 30, 52))
	govde_kutu.monitorable = false
	yere_otur(0)
	_sola = oyuncu_solda()
	_t = ilk_ates(50)
	can.zirhli = true


func davran(_delta: float) -> void:
	# v5.39: yaylı geri tepme (yumurta atış yönünün tersine 1-2 px, ayakları sabit sayılır)
	if _tepme >= 0:
		_tepme += 1
		sprite.position = Vector2((1.0 if _sola else -1.0) * TaretEfekt.tepme(_tepme, 1.5), 0)
		if _tepme > 30:
			_tepme = -1
			sprite.position = Vector2.ZERO
	renk = TaretEfekt.nabiz(dunya, can)
	_t -= 1
	var sx: float = global_position.x - dunya.cam.x
	match _evre:
		0:
			_kare = (dunya.frame >> 4) & 1
			if _t <= 0 and sx < Dunya.VIEW.x - 20 and sx > 20:
				_sola = oyuncu_solda()
				_evre = 1
				_t = 15
				dunya.ses("door")
		1:
			_kare = 2 + mini(2, (15 - _t) / 5)
			if _t <= 0:
				_evre = 2
				_atis = 3
				_t = 10
				can.zirhli = false
		2:
			_kare = 5 if _t > 4 else 4
			if _t <= 0:
				if _atis <= 0:
					_evre = 3
					_t = 12
					can.zirhli = true
					return
				var agiz := global_position + Vector2(NAMLU.x if _sola else -NAMLU.x, NAMLU.y)
				nisanla_ates(agiz, 1)
				TaretEfekt.alev(dunya, agiz, Vector2.LEFT if _sola else Vector2.RIGHT, Color(1.0, 0.8, 0.4))
				_tepme = 0
				_atis -= 1
				_t = 16
		3:
			_kare = 4 - mini(2, (12 - _t) / 4)
			if _t <= 0:
				_evre = 0
				_t = ates_arasi(BEKLE)
	anahtar = "yumurta_%d" % _kare
	kod_attr = 0 if _sola else 64


func oldu() -> void:
	# v5.39: kabuk parçaları yay çizip düşer
	TaretEfekt.parcala(dunya, global_position + Vector2(0, -26), _vurus_yonu if _vurus_yonu != Vector2.ZERO else Vector2.UP, 10)
	dunya.patlama(global_position + Vector2(0, -30), true, true)
	patla(true)
