## Mid-boss of level 18, "ELE GEÇMİŞ AVCI" ("Sideview Sci-Fi" spaceship by
## ansimuz, CC0, hive-violet): a fighter of the orbital fleet, its pilot taken
## by the spores. COCKPIT, GUN, ENGINE.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "ELE GEÇMİŞ AVCI"
	puan = 11000
	# v5.8: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	var yeni := ResourceLoader.exists("res://assets/v57/patron/ele_gecmis_avci/Idle.png")
	if yeni:
		serit = Serit.new("res://assets/v57/patron/ele_gecmis_avci", 212, 1.0, Vector2(106, 104))
	else:
		serit = Serit.new("res://assets/v35/patron/ele_gecmis_avci", 106, 2.0, Vector2(54, 52))
	add_child(serit)
	govde = Rect2(-92, -40, 184, 80) if yeni else Rect2(-90, -40, 180, 76)
	ucan = true
	ucus_y = -112.0
	hiz = 1.6
	var kok: PatronParcasi
	var top: PatronParcasi
	var motor: PatronParcasi
	if yeni:
		kok = parca("KOKPİT", 40, Rect2(117, 72, 38, 24), Vector2(136, 74))
		top = parca("TOP", 38, Rect2(105, 135, 30, 22), Vector2(133, 146))
		motor = parca("MOTOR", 40, Rect2(20, 80, 26, 30), Vector2(23, 95))
	else:
		kok = parca("KOKPİT", 40, Rect2(66, 30, 26, 20), Vector2(78, 30))
		top = parca("TOP", 38, Rect2(84, 60, 18, 16), Vector2(100, 70))
		motor = parca("MOTOR", 40, Rect2(26, 58, 30, 18), Vector2(40, 74))
	gerek = {"fuze": kok, "yelpaze": top, "bomba": motor}
	ayar = {"fuze": {"sayi": 3}, "yelpaze": {"adet": 5, "aci": 0.22, "tekrar": 3}, "bomba": {"sayi": 3},
		"dalis": {"yukseklik": 68}}
	saldiri_1 = ["yelpaze", "fuze", "dalis", "bomba", "cagir"]
	saldiri_2 = ["yelpaze", "dalis", "fuze", "bomba", "dalis", "yelpaze"]
