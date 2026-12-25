## 26. bölümün patronu, KARANLIK ANASI: kuyunun dibindeki Su Anası. GİRDAP (DALGA ile Kovan Çekirdeği'nin ÇEKİM'i): karadelik seni
## ortaya çekerken dalga gelir; dalgayı havada karşıla.
extends "res://oyun/dusman/patron/boss_derin_kraken.gd"


func _kur() -> void:
	super._kur()
	Uyanis.uyandir(self, "KARANLIK ANASI", Color(0.78, 0.86, 1.5, 0.74), Color("58f0ff"), 1.15)
	saldiri_1 = ["girdap", "kamci", "ates", "bomba"]
	saldiri_2 = ["girdap", "kamci", "yelpaze", "girdap", "lazer"]


func _girdap() -> void:
	match adim:
		0:
			_hazirlan(50, sesi)
		1:
			t -= 1
			if t > 0:
				return
			_vurus()
			dunya.ses("zihin_dalga")
			Uyanis.delik(self, Vector2(dunya.cam.x + 120.0, floor_y - 92.0), 220, 30.0)
			_kalan = 2 if phase2() else 1
			adim = 2
			t = 56
		2:
			t -= 1
			if t > 0:
				return
			if _kalan <= 0:
				_end_act()
				return
			dunya.ses("dalga_kabar")
			hamle(Vector2(pos.x - 88.0, floor_y), {"gecer": true, "uyari": 16, "omur": 400, "kutu": Rect2(-15, -30, 34, 30),
				"adim": _dalga_adim, "ciz": _dalga_ciz})
			_kalan -= 1
			t = 112 if _kalan > 0 else 128
