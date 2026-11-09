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
	var yeni := ResourceLoader.exists("res://assets/v57/patron/son_muhafiz/Idle.png")
	if yeni:
		serit = Serit.new("res://assets/v57/patron/son_muhafiz", 146, 1.0, Vector2(73, 145))
	else:
		serit = Serit.new("res://assets/v2/patron/son_muhafiz", 96, 2.0, Vector2(45, 95))
	add_child(serit)
	govde = Rect2(-40, -128, 80, 128)
	hiz = 1.7
	var goz: PatronParcasi = parca("GÖZ", 46, Rect2(61, 29, 20, 18), Vector2(71, 38)) if yeni \
		else parca("GÖZ", 46, Rect2(39, 31, 16, 13), Vector2(47, 40))
	var cek: PatronParcasi = parca("ÇEKİRDEK", 58, Rect2(61, 57, 20, 18), Vector2(71, 66)) if yeni \
		else parca("ÇEKİRDEK", 58, Rect2(40, 45, 16, 14), Vector2(49, 51))
	gerek = {"ates": cek, "fuze": goz, "yagmur": goz}
	ayar = {"ates": {"sayi": 7, "ara": 7, "hiz": 2}, "fuze": {"sayi": 3}}
	yagmur_attrs = 2
	saldiri_1 = ["ates", "sicra", "fuze", "hucum", "yagmur"]
	saldiri_2 = ["ates", "sicra", "hucum", "fuze", "sicra", "yagmur"]
	temas = {"hucum": [2], "sicra": [2]}
