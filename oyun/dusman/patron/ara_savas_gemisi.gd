## Mid-boss of level 9, "SAVAŞ GEMİSİ" (art: "Sideview Sci-Fi" spaceship by
## ansimuz, CC0, 2x): guards the station's hull. Rockets from its COCKPIT
## pods, fans from its nose GUN, shells from its ENGINES, swoops low over the
## hull (lie down) and calls fighters.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "SAVAŞ GEMİSİ"
	puan = 11000
	# v5.7: Stable Diffusion ile çizildi (araclar/grafik/sd); yoksa eski resim
	serit = IskeletSerit.olustur("res://assets/v57/patron/savas_gemisi", 200, 1.0, Vector2(100, 100))
	add_child(serit)
	govde = Rect2(-92, -26, 184, 52)
	ucan = true
	ucus_y = -112.0
	hiz = 1.5
	var kok:= parca("KOKPİT", 42, Rect2(120, 79, 26, 20), Vector2(132, 81))
	var top:= parca("TOP", 40, Rect2(180, 93, 16, 16), Vector2(195, 101))
	var motor:= parca("MOTOR", 44, Rect2(4, 81, 26, 22), Vector2(8, 93))
	gerek = {"fuze": kok, "yelpaze": top, "bomba": motor}
	ayar = {"fuze": {"sayi": 3}, "yelpaze": {"adet": 5, "aci": 0.22, "tekrar": 3}, "bomba": {"sayi": 3},
		"dalis": {"yukseklik": 68}}
	yardimci = "drone"
	saldiri_1 = ["yelpaze", "fuze", "dalis", "bomba", "cagir"]
	saldiri_2 = ["yelpaze", "fuze", "dalis", "yelpaze", "bomba", "dalis"]
	if Ayar.zorluk == Ayar.ZOR:
		ayar.dalis.merge({"alt_sinir": 66.0, "uyari": 44}, true)
		ayar.yelpaze.tekrar = 2
	else:
		ayar.dalis.merge({"uyari": 48, "alt_sinir": 70.0}, true)
		ayar.fuze.sayi = 2
		ayar.yelpaze.tekrar = 2
