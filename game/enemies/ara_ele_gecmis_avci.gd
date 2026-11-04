## Mid-boss of level 18, "ELE GEÇMİŞ AVCI" ("Sideview Sci-Fi" spaceship by
## ansimuz, CC0, hive-violet): a fighter of the orbital fleet, its pilot taken
## by the spores. COCKPIT, GUN, ENGINE.
extends GenelPatron


func _kur() -> void:
	boss_adi = "ELE GEÇMİŞ AVCI"
	score = 11000
	serit = Serit.new("res://assets/v35/patron/ele_gecmis_avci", 106, 2.0, Vector2(54, 52))
	add_child(serit)
	govde = Rect2(-90, -40, 180, 76)
	ucan = true
	ucus_y = -112.0
	hiz = 1.6
	var kok := parca("KOKPİT", 40, Rect2(66, 30, 26, 20), Vector2(78, 30))
	var top := parca("TOP", 38, Rect2(84, 60, 18, 16), Vector2(100, 70))
	var motor := parca("MOTOR", 40, Rect2(26, 58, 30, 18), Vector2(40, 74))
	gerek = {"fuze": kok, "yelpaze": top, "bomba": motor}
	ayar = {"fuze": {"sayi": 3}, "yelpaze": {"adet": 5, "aci": 0.22, "tekrar": 3}, "bomba": {"sayi": 3},
		"dalis": {"yukseklik": 68}}
	saldiri_1 = ["yelpaze", "fuze", "dalis", "bomba", "cagir"]
	saldiri_2 = ["yelpaze", "dalis", "fuze", "bomba", "dalis", "yelpaze"]
