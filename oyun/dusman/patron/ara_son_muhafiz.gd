## Mid-boss of level 10, "SON MUHAFIZ" (art: "Sideview Sci-Fi" mech-unit by
## ansimuz, CC0, black armour and a red core): the core's last guard, a
## faster, angrier brother of the Kar Mekaniği. Bursts from its chest core,
## homing rockets from its eye, debris from the ceiling, leaps and charges.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "SON MUHAFIZ"
	puan = 12000
	# v5.11: Stable Diffusion ile çizildi, bacak animasyonu araclar/grafik/sd/serit_yap.py
	# (yuruyen_serit); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/son_muhafiz", 146, 1.0, Vector2(73, 145))
	add_child(serit)
	govde = Rect2(-40, -128, 80, 128)
	hiz = 1.7
	var zor := Ayar.zorluk == Ayar.ZOR
	var goz: PatronParcasi = parca("GÖZ", 46 if zor else 39, Rect2(61, 29, 20, 18), Vector2(71, 38))
	var cek: PatronParcasi = parca("ÇEKİRDEK", 58 if zor else 48, Rect2(61, 57, 20, 18), Vector2(71, 66))
	gerek = {"ates": cek, "fuze": goz, "yagmur": goz}
	ayar = {"ates": {"sayi": 7, "ara": 7, "hiz": 2}, "fuze": {"sayi": 3}}
	yagmur_attrs = 2
	saldiri_1 = ["ates", "sicra", "fuze", "hucum", "yagmur"]
	saldiri_2 = ["ates", "sicra", "hucum", "fuze", "sicra", "yagmur"]
	temas = {"hucum": [2], "sicra": [2]}
	if not zor:
		ayar.ates.merge({"sayi": 5, "ara": 10}, true)
		ayar.fuze.merge({"sayi": 2, "bosluk": 84.0, "uyari": 56}, true)
		ayar["sicra"] = {"uyari": 46}
		ayar["hucum"] = {"uyari": 52}
		saldiri_2 = ["ates", "sicra", "fuze", "hucum", "yagmur"]
