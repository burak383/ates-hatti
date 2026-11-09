## Mid-boss of level 9, "SAVAŞ GEMİSİ" (art: "Sideview Sci-Fi" spaceship by
## ansimuz, CC0, 2x): guards the station's hull. Rockets from its COCKPIT
## pods, fans from its nose GUN, shells from its ENGINES, swoops low over the
## hull (lie down) and calls fighters.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "SAVAŞ GEMİSİ"
	puan = 11000
	var yeni := ResourceLoader.exists("res://assets/v57/patron/savas_gemisi/Idle.png")
	# v5.7: Stable Diffusion ile çizildi (araclar/grafik/sd); yoksa eski resim
	serit = Serit.new("res://assets/v57/patron/savas_gemisi", 200, 1.0, Vector2(100, 100)) if yeni else Serit.new("res://assets/v2/patron/savas_gemisi", 106, 2.0, Vector2(54, 52))
	add_child(serit)
	govde = Rect2(-92, -26, 184, 52) if yeni else Rect2(-90, -40, 180, 76)
	ucan = true
	ucus_y = -112.0
	hiz = 1.5
	var kok := parca("KOKPİT", 42, Rect2(120, 79, 26, 20) if yeni else Rect2(66, 30, 26, 20), Vector2(132, 81) if yeni else Vector2(78, 30))
	var top := parca("TOP", 40, Rect2(180, 93, 16, 16) if yeni else Rect2(84, 60, 18, 16), Vector2(195, 101) if yeni else Vector2(100, 70))
	var motor := parca("MOTOR", 44, Rect2(4, 81, 26, 22) if yeni else Rect2(26, 58, 30, 18), Vector2(8, 93) if yeni else Vector2(40, 74))
	gerek = {"fuze": kok, "yelpaze": top, "bomba": motor}
	ayar = {"fuze": {"sayi": 3}, "yelpaze": {"adet": 5, "aci": 0.22, "tekrar": 3}, "bomba": {"sayi": 3},
		"dalis": {"yukseklik": 68}}
	yardimci = "drone"
	saldiri_1 = ["yelpaze", "fuze", "dalis", "bomba", "cagir"]
	saldiri_2 = ["yelpaze", "fuze", "dalis", "yelpaze", "bomba", "dalis"]
