## 25. bölümün patronu, KASIRGA ARÇURA: ormansız kalmış orman ruhu. KASIRGA (FIRTINA ile KRİSTAL yağmuru): rüzgâr bir yana iterken
## kristaller sırayla iner; rüzgâra karşı yürü, boş kalan yerde dur.
extends "res://oyun/dusman/patron/boss_orman_ruhu.gd"


func _kur() -> void:
	super._kur()
	Uyanis.uyandir(self, "KASIRGA ARÇURA", Color(1.3, 1.02, 1.42, 0.72), Color("ffd2f6"), 1.15)
	saldiri_1 = ["kasirga", "kokler", "ates", "bomba"]
	saldiri_2 = ["kasirga", "yelpaze", "kokler", "dalis", "kasirga"]


func _kasirga() -> void:
	match adim:
		0:
			_hazirlan(44, sesi)
		1:
			t -= 1
			if t > 0:
				return
			_vurus()
			dunya.ses("jet_gecis")
			target_x = 1.0 if act_no % 2 == 0 else -1.0
			hamle(pos, {"gecer": true, "uyari": 9999, "omur": 200, "is_adi": "kasirga", "itme": func(_x): return target_x * 26.0, "ciz": _ruzgar_ciz})
			adim = 2
			t = 200
			_kalan = 0
		2:
			t -= 1
			if t > 50 and t % (30 if phase2() else 38) == 0:
				# Rüzgârın götürdüğü yön ile oyuncunun üstü sırayla işaretlenir.
				var x := oyuncu_x() + (target_x * 40.0 if _kalan % 2 == 1 else 0.0)
				Uyanis.dusur(self, x, Hamle.KRISTAL, 23.0, 40, Color(1.0, 0.6, 0.95))
				_kalan += 1
			if t <= 0:
				_end_act()
