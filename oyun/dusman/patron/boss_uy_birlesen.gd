## 27. bölümün patronu, BİRLEŞEN ZİHİN (ikinci aşama): İlk Zihin'in, Kovan'dan çaldığı bedenle uyanışı. KIYAMET (ZİHİN halkası ile
## PENCE): halkanın boşluğu yeşil izle görünür, sen ona koşarken arkana bacaklar iner.
extends "res://oyun/dusman/patron/boss_kovan_zihni.gd"


func _kur() -> void:
	super._kur()
	Uyanis.uyandir(self, "BİRLEŞEN ZİHİN", Color(1.5, 1.28, 0.8, 0.78), Color("fff6c8"), 1.4)
	puan = 100000
	ayar.lazer = {"alcak": false, "uyari": 62, "sure": 24}
	saldiri_1 = ["kiyamet", "ates", "pence", "fuze"]
	saldiri_2 = ["kiyamet", "yelpaze", "pence", "lazer", "kiyamet", "yagmur"]


func _kiyamet() -> void:
	match adim:
		0:
			_hazirlan(48, sesi)
			_kalan = 3 if phase2() else 2
		1:
			t -= 1
			if t > 0:
				return
			_vurus()
			dunya.ses("zihin_dalga")
			var merkez := nokta(Vector2(104, 96))
			var yon := 1.0 if _kalan % 2 == 0 else -1.0
			var yer := clampf(oyuncu_x() + yon * 50.0, dunya.cam.x + 26.0, pos.x - 100.0)
			izle(yer, 96, 36.0, Color(0.45, 1.0, 0.6), true)
			var aci_ := (Vector2(yer, floor_y - 16.0) - merkez).angle()
			var halka := hamle(merkez, {"gecer": true, "uyari": 9999, "omur": 170, "ciz": _halka_ciz.bind(aci_), "adim": _halka_vur.bind(aci_)})
			if halka:
				halka.set_meta("bosluk", yer)
			# Boşluğun iki yanına bacak: geç kalan ezilir.
			for yan in [-1.0, 1.0]:
				hamle(Vector2(ekranda_x(yer + yan * 62.0), floor_y), {"gecer": true, "uyari": 58, "omur": 84, "kutu": Rect2(-6, -230, 12, 230),
					"adim": _bacak_adim, "ciz": _bacak_ciz})
			_kalan -= 1
			t = 96
			if _kalan <= 0:
				adim = 2
				t = 126
		2:
			t -= 1
			if t <= 0:
				_end_act()
