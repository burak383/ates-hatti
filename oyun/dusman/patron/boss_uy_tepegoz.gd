## 22. bölümün patronu, AYAZ TEPEGÖZ: Öteki Dünya'da hiç uyutulmamış Tepegöz. ÇIĞ (DEPREM ile KAR MEKANİĞİ'nin buz yağmuru):
## her adımında bütün zemin çarpar, aynı anda tavandan buz iner; izlerin dışında zıpla.
extends "res://oyun/dusman/patron/boss_kadim_bekci.gd"


func _kur() -> void:
	super._kur()
	Uyanis.uyandir(self, "AYAZ TEPEGÖZ", Color(0.78, 1.08, 1.5, 0.72), Color("9ff6ff"), 1.05)
	saldiri_1 = ["cig", "hucum", "bakis", "ates"]
	saldiri_2 = ["cig", "yelpaze", "bakis", "sicra", "cig", "lazer"]


func _cig() -> void:
	match adim:
		0:
			_hazirlan(48, sesi)
			_kalan = 3 if phase2() else 2
			_deprem_iz(t)
			_buz(48)
		1:
			t -= 1
			if t > 0:
				return
			_vurus()
			dunya.ses("slam")
			dunya.salla(18 / 60.0)
			for i in 5:
				Parcacik.duman(Vector2(dunya.cam.x + 40.0 + i * 86.0, floor_y), 2, Color(0.9, 0.97, 1.0, 0.6))
			darbe(Vector2(dunya.cam.x, floor_y), Rect2(0, -7, Dunya.VIEW.x, 7), 5)
			_kalan -= 1
			adim = 2
			t = 46
		2:
			t -= 1
			if t <= 0:
				if _kalan > 0:
					_hazirlan(44)
					_deprem_iz(t)
					_buz(40)
					return
				_end_act()


## Buz, zemin vurduktan sonra iner: önce zıpla, sonra izden çık.
func _buz(uyari: int) -> void:
	for k in ([-1, 0, 1] if varyant != 1 else [-2, -1, 1, 2]):
		Uyanis.dusur(self, oyuncu_x() + k * 58.0, Hamle.BUZ_PARCA, 24.0, uyari, Color(0.55, 0.9, 1.0))
