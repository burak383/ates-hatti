## 24. bölümün patronu, YILDIRIM TOPU: raya bindirilmiş yörünge lazeri. KOR NİŞANI (YÖRÜNGE ile LOKOMOTİF'in KÖMÜR'ü): nişan üstünde
## kilitlenirken namludan kor topları yuvarlanır; kordan zıplarken nişandan da çık.
extends "res://oyun/dusman/patron/boss_yorunge_lazeri.gd"


func _kur() -> void:
	super._kur()
	Uyanis.uyandir(self, "YILDIRIM TOPU", Color.TRANSPARENT, Color.WHITE, 1.1, "yildirim_topu")
	namlu_mili = Vector2(142, 170)
	saldiri_1 = ["kor", "tarama", "lazer", "yelpaze"]
	saldiri_2 = ["kor", "tarama", "yorunge", "lazer", "kor", "yelpaze"]


func _kor() -> void:
	match adim:
		0:
			_hazirlan(34, sesi)
			_kalan = 3 if phase2() else 2
		1:
			t -= 1
			if t > 0:
				return
			if _kalan <= 0:
				adim = 2
				t = 64
				return
			_vurus()
			dunya.ses("cannon")
			var x := ekranda_x(oyuncu_x())
			hamle(Vector2(x, floor_y), {"gecer": true, "uyari": 74, "omur": 90, "adim": _nisan_adim.bind(0.0), "ciz": _nisan_ciz})
			var agiz := nokta(Vector2(242, 163))
			Parcacik.duman(agiz, 3)
			hamle(agiz, {"resim": Hamle.KOMUR, "boy": 22.0, "r": 7.0, "g": 0.13, "don": -0.16, "omur": 420,
				"v": Vector2(-1.9 - 0.4 * (_kalan % 2), -2.2), "sek": 1.4, "adim": _kor_adim.bind(1.5 + 0.3 * (varyant % 2))})
			_kalan -= 1
			t = 92
		2:
			t -= 1
			if t <= 0:
				_end_act()


func _kor_adim(h: Hamle, yer_hizi: float) -> void:
	if h.dokunus >= 1:
		h.v.x = -yer_hizi * Ayar.mermi_ayari()
	if h.yas % 5 == 0:
		Parcacik.kor(h.global_position, 1)
