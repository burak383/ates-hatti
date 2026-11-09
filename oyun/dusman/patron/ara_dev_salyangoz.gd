## Mid-boss of level 16, "DEV SALYANGOZ" (spit-snail by surt and Emcee Flesher,
## at 4x): a spitter the jungle has fed for a hundred years. Spits fans of acid
## and lobs globs. Its EYES and its MOUTH (the shell is armour).
extends VeriPatronu


func _kur() -> void:
	boss_adi = "DEV SALYANGOZ"
	puan = 9000
	# v5.10: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	var yeni := ResourceLoader.exists("res://assets/v57/patron/dev_salyangoz/Idle.png")
	if yeni:
		serit = Serit.new("res://assets/v57/patron/dev_salyangoz", 136, 1.0, Vector2(68, 135))
	else:
		serit = Serit.new("res://assets/v35/patron/dev_salyangoz", 32, 4.0, Vector2(15, 31))
	add_child(serit)
	govde = Rect2(-64, -116, 128, 116)
	hiz = 0.5
	var goz: PatronParcasi
	var agiz: PatronParcasi
	if yeni:
		goz = parca("GÖZLER", 30, Rect2(108, 51, 24, 27), Vector2(122, 60))
		agiz = parca("AĞIZ", 36, Rect2(102, 80, 27, 24), Vector2(124, 90))
	else:
		goz = parca("GÖZLER", 30, Rect2(22, 2, 10, 12), Vector2(27, 6))
		agiz = parca("AĞIZ", 36, Rect2(22, 16, 10, 12), Vector2(30, 22))
	gerek = {"yelpaze": agiz, "bomba": goz}
	ayar = {"yelpaze": {"adet": 5, "aci": 0.22, "v": 1.4, "tekrar": 3}, "bomba": {"sayi": 3}}
	saldiri_1 = ["yelpaze", "bomba", "hucum", "yelpaze"]
	saldiri_2 = ["yelpaze", "bomba", "yelpaze", "hucum", "bomba"]
	temas = {"hucum": [2]}
