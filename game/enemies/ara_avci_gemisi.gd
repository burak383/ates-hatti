## Mid-boss of level 8, "AVCI GEMİSİ" (art: "Warped Vehicles" hover ship by
## ansimuz, CC0, gunmetal and red): hunts the train from the air. Bursts from
## its twin GUNS, homing rockets from its COCKPIT pods, shells dropped from
## its ENGINE, and low swoops along the roofs (lie down under it or dash).
extends GenelPatron


func _kur() -> void:
	boss_adi = "AVCI GEMİSİ"
	score = 10000
	serit = Serit.new("res://assets/v2/patron/avci_gemisi", 176, 1.0, Vector2(85, 94))
	add_child(serit)
	govde = Rect2(-66, -26, 136, 50)
	ucan = true
	ucus_y = -96.0
	hiz = 1.8
	var top := parca("TOP", 26, Rect2(138, 72, 22, 28), Vector2(158, 86))
	var kok := parca("KOKPİT", 26, Rect2(92, 63, 46, 20), Vector2(112, 64))
	var motor := parca("MOTOR", 30, Rect2(60, 86, 26, 20), Vector2(72, 104))
	gerek = {"ates": top, "fuze": kok, "bomba": motor}
	ayar = {"ates": {"sayi": 6, "ara": 7, "hiz": 2}, "fuze": {"sayi": 3}, "bomba": {"sayi": 3},
		"dalis": {"yukseklik": 46}}
	saldiri_1 = ["ates", "dalis", "fuze", "bomba"]
	saldiri_2 = ["ates", "dalis", "fuze", "dalis", "bomba"]
