## Mid-boss of level 19, "KOVAN MUHAFIZI" ("Sideview Sci-Fi" mech by ansimuz,
## CC0, black and magenta): one of Demir Zihin's last machines, now the hive's
## door-keeper. EYE, then CORE.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "KOVAN MUHAFIZI"
	puan = 12000
	# v5.11: Stable Diffusion ile çizildi, bacak animasyonu araclar/grafik/sd/serit_yap.py
	# (yuruyen_serit); yoksa eski hali
	var yeni := ResourceLoader.exists("res://assets/v57/patron/kovan_muhafizi/Idle.png")
	if yeni:
		serit = Serit.new("res://assets/v57/patron/kovan_muhafizi", 146, 1.0, Vector2(73, 145))
	else:
		serit = Serit.new("res://assets/v35/patron/kovan_muhafizi", 96, 2.0, Vector2(45, 95))
	add_child(serit)
	govde = Rect2(-40, -128, 80, 128)
	hiz = 1.5
	var goz: PatronParcasi = parca("GÖZ", 46, Rect2(61, 29, 20, 18), Vector2(71, 38)) if yeni \
		else parca("GÖZ", 46, Rect2(39, 31, 16, 13), Vector2(47, 40))
	var cek: PatronParcasi = parca("ÇEKİRDEK", 58, Rect2(61, 57, 20, 18), Vector2(71, 66)) if yeni \
		else parca("ÇEKİRDEK", 58, Rect2(40, 45, 16, 14), Vector2(49, 51))
	gerek = {"ates": cek, "lazer": goz, "yelpaze": cek}
	ayar = {"ates": {"sayi": 6, "ara": 8, "hiz": 2}, "lazer": {"alcak": false},
		"yelpaze": {"adet": 6, "aci": 0.22, "v": 1.5, "tekrar": 2}}
	saldiri_1 = ["ates", "sicra", "lazer", "hucum", "yelpaze"]
	saldiri_2 = ["lazer", "sicra", "ates", "hucum", "yelpaze", "sicra"]
	temas = {"hucum": [2], "sicra": [2]}
