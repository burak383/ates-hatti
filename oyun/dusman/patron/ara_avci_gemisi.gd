## Mid-boss of level 8, "AVCI GEMİSİ" (art: "Warped Vehicles" hover ship by
## ansimuz, CC0, gunmetal and red): hunts the train from the air. Bursts from
## its twin GUNS, homing rockets from its COCKPIT pods, shells dropped from
## its ENGINE, and low swoops along the roofs (lie down under it or dash).
extends VeriPatronu


func _kur() -> void:
	boss_adi = "AVCI GEMİSİ"
	puan = 10000
	var yeni := ResourceLoader.exists("res://assets/v57/patron/avci_gemisi/Idle.png")
	# v5.7: Stable Diffusion ile çizildi (araclar/grafik/sd); yoksa eski resim
	serit = Serit.new("res://assets/v57/patron/avci_gemisi", 176, 1.0, Vector2(88, 88)) if yeni else Serit.new("res://assets/v2/patron/avci_gemisi", 176, 1.0, Vector2(85, 94))
	add_child(serit)
	govde = Rect2(-66, -24, 132, 48) if yeni else Rect2(-66, -26, 136, 50)
	ucan = true
	ucus_y = -96.0
	hiz = 1.8
	var top := parca("TOP", 30, Rect2(145, 90, 14, 14) if yeni else Rect2(138, 72, 22, 28), Vector2(158, 97) if yeni else Vector2(158, 86))
	var kok := parca("KOKPİT", 30, Rect2(57, 74, 26, 20) if yeni else Rect2(92, 63, 46, 20), Vector2(69, 76) if yeni else Vector2(112, 64))
	var motor := parca("MOTOR", 34, Rect2(21, 88, 24, 22) if yeni else Rect2(60, 86, 26, 20), Vector2(27, 108) if yeni else Vector2(72, 104))
	gerek = {"ates": top, "fuze": kok, "bomba": motor}
	ayar = {"ates": {"sayi": 6, "ara": 7, "hiz": 2}, "fuze": {"sayi": 3}, "bomba": {"sayi": 3},
		"dalis": {"yukseklik": 46}}
	saldiri_1 = ["ates", "dalis", "fuze", "bomba"]
	saldiri_2 = ["ates", "dalis", "fuze", "dalis", "bomba"]
