## 23. bölümün patronu, KUŞATMA YÜRÜTECİ: caddeleri kapatan yürüteç. KUŞATMA (KESELER ile Demir Zihin'in IZGARA'sı): iki yanına
## kese atar, sonra ışık parmaklıkları iner; açık gözde dur, keseleri çatlamadan vur.
extends "res://oyun/dusman/patron/boss_yuruyen_kovan.gd"

const KIZIL := Color(1.0, 0.28, 0.22)


func _kur() -> void:
	super._kur()
	Uyanis.uyandir(self, "KUŞATMA YÜRÜTECİ", Color.TRANSPARENT, Color.WHITE, 1.2, "kusatma_yuruteci")
	gerek["kusatma"] = gerek["keseler"]
	saldiri_1 = ["kusatma", "ates", "hucum", "yelpaze"]
	saldiri_2 = ["kusatma", "yelpaze", "sicra", "kusatma", "ates", "hucum"]


func _kusatma() -> void:
	match adim:
		0:
			_hazirlan(40, sesi)
			_kalan = 4 if phase2() else 3
			_tekrar = _kalan
		1:
			t -= 1
			if t > 0:
				return
			if _kalan <= 0:
				_end_act()
				return
			_vurus()
			if _kalan == _tekrar:
				dunya.ses("creature_jump")
				var bas := nokta(Vector2(77, 34))
				for yan in [-1.0, 1.0]:
					var hedef := ekranda_x(oyuncu_x() + yan * 88.0, 24.0)
					hamle(bas, {"resim": Hamle.KESE, "boy": 25.0, "r": 8.0, "g": 0.13, "sek": 0.0, "don": 0.05, "omur": 210, "dayanik": 5,
						"v": Vector2((hedef - bas.x) / 56.0, (floor_y - 8.0 - bas.y) / 56.0 - 0.065 * 56.0), "adim": _kese_adim, "bitis": _kese_ac})
			var kay := 30.0 * float((_kalan + varyant) % 2)
			for i in 7:
				var x: float = dunya.cam.x + 18.0 + kay + i * 60.0
				if x < dunya.cam.x + Dunya.VIEW.x - 8.0:
					Uyanis.direk(self, x, 50, KIZIL, 7.0, 13)
			_kalan -= 1
			t = 72
