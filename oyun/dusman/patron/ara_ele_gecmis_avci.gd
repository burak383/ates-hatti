## Mid-boss of level 18, "ELE GEÇMİŞ AVCI" ("Sideview Sci-Fi" spaceship by
## ansimuz, CC0, hive-violet): a fighter of the orbital fleet, its pilot taken
## by the spores. COCKPIT, GUN, ENGINE.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "ELE GEÇMİŞ AVCI"
	puan = 11000
	# v5.8: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/ele_gecmis_avci", 212, 1.0, Vector2(106, 104))
	add_child(serit)
	govde = Rect2(-92, -40, 184, 80)
	gorunur_kutu = Rect2(-98, -51, 194, 104)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	ucan = true
	ucus_y = -112.0
	hiz = 1.6
	var kok: PatronParcasi
	var top: PatronParcasi
	var motor: PatronParcasi
	kok = parca("KOKPİT", 40, Rect2(117, 72, 38, 24), Vector2(136, 74))
	top = parca("TOP", 38, Rect2(105, 135, 30, 22), Vector2(133, 146))
	motor = parca("MOTOR", 40, Rect2(20, 80, 26, 30), Vector2(23, 95))
	gerek = {"fuze": kok, "yelpaze": top, "bomba": motor}
	ayar = {"fuze": {"sayi": 3}, "yelpaze": {"adet": 5, "aci": 0.22, "tekrar": 3}, "bomba": {"sayi": 3},
		"dalis": {"yukseklik": 68}}
	saldiri_1 = ["yelpaze", "fuze", "dalis", "bomba", "cagir"]
	saldiri_2 = ["yelpaze", "dalis", "fuze", "bomba", "dalis", "yelpaze"]
	if Ayar.zorluk == Ayar.ZOR:
		# Dron ve füze saldırıları arasında kaçış alanı bırak.
		saldiri_1 = ["yelpaze", "fuze", "dalis", "bomba"]
		ayar.dalis.merge({"alt_sinir": 68.0, "uyari": 45}, true)
		ayar.fuze.merge({"bosluk": 78.0, "uyari": 46}, true)
		saldiri_2 = ["yelpaze", "dalis", "fuze", "bomba", "yelpaze"]
	else:
		ayar.dalis.merge({"alt_sinir": 72.0, "uyari": 48}, true)
		saldiri_1 = ["yelpaze", "fuze", "dalis", "bomba"]
		ayar.bomba.sayi = 2
		ayar.fuze.merge({"sayi": 2, "bosluk": 84.0, "uyari": 52}, true)
		saldiri_2 = ["yelpaze", "dalis", "fuze", "bomba", "yelpaze"]
