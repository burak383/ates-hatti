## 24. bölümün ara patronu, FIRTINA GEMİSİ: fırtınanın içinden rayları gözler. ŞİMŞEK HATTI (BORDA ile YÖRÜNGE ışını):
## yıldırımlar bir uçtan öbür uca yürür; iki yıldırımın arasından ters yöne geç.
extends "res://oyun/dusman/patron/ara_savas_gemisi.gd"

const YILDIRIM := Color(0.62, 0.8, 1.0)


func _kur() -> void:
	super._kur()
	Uyanis.uyandir(self, "FIRTINA GEMİSİ", Color(0.82, 0.9, 1.35, 0.74), Color("9fc4ff"), 0.75)
	saldiri_1 = ["simsek", "borda", "fuze", "dalis"]
	saldiri_2 = ["simsek", "hali", "borda", "simsek", "cagir"]


func _simsek() -> void:
	match adim:
		0:
			_hazirlan(44, "warning")
			_kalan = 6 if varyant != 2 else 8
			_tekrar = 1 if act_no % 2 == 0 else -1
			_giris_x = dunya.cam.x + (30.0 if _tekrar > 0 else Dunya.VIEW.x - 30.0)
		1:
			t -= 1
			if t > 0:
				return
			if _kalan <= 0:
				adim = 2
				t = 50
				return
			_vurus()
			Uyanis.direk(self, _giris_x, 44, YILDIRIM, 15.0, 11)
			# Dalga geçerken arkasında ikinci bir yıldırım: durulan yer değişsin.
			if phase2():
				Uyanis.direk(self, dunya.cam.x + Dunya.VIEW.x - (_giris_x - dunya.cam.x), 44, YILDIRIM, 15.0, 11)
			_giris_x += _tekrar * (366.0 / (5.0 if varyant != 2 else 7.0))
			_kalan -= 1
			t = 24
		2:
			t -= 1
			if t <= 0:
				_end_act()
