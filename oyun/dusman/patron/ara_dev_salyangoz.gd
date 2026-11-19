## Mid-boss of level 16, "DEV SALYANGOZ" (spit-snail by surt and Emcee Flesher,
## at 4x): a spitter the jungle has fed for a hundred years. Spits fans of acid
## and lobs globs. Its EYES and its MOUTH (the shell is armour).
extends VeriPatronu


func _kur() -> void:
	boss_adi = "DEV SALYANGOZ"
	puan = 9000
	# v5.10: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/dev_salyangoz", 136, 1.0, Vector2(68, 135))
	add_child(serit)
	govde = Rect2(-64, -116, 128, 116)
	hiz = 0.5
	var goz: PatronParcasi
	var agiz: PatronParcasi
	# v5.37: denge ölçümü: NORMAL 7 sn (KOLAY 2 sn); can ~1,4 kat (GÖZLER 30 -> 42, AĞIZ 36 -> 50)
	goz = parca("GÖZLER", 42, Rect2(108, 51, 24, 27), Vector2(122, 60))
	agiz = parca("AĞIZ", 50, Rect2(102, 80, 27, 24), Vector2(124, 90))
	gerek = {"yelpaze": agiz, "bomba": goz}
	ayar = {"yelpaze": {"adet": 5, "aci": 0.22, "v": 1.4, "tekrar": 3}, "bomba": {"sayi": 3}}
	saldiri_1 = ["yelpaze", "bomba", "hucum", "yelpaze"]
	saldiri_2 = ["yelpaze", "bomba", "yelpaze", "hucum", "bomba"]
	temas = {"hucum": [2]}
