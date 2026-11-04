## Mid-boss of level 16, "DEV SALYANGOZ" (spit-snail by surt and Emcee Flesher,
## at 4x): a spitter the jungle has fed for a hundred years. Spits fans of acid
## and lobs globs. Its EYES and its MOUTH (the shell is armour).
extends GenelPatron


func _kur() -> void:
	boss_adi = "DEV SALYANGOZ"
	score = 9000
	serit = Serit.new("res://assets/v35/patron/dev_salyangoz", 32, 4.0, Vector2(15, 31))
	add_child(serit)
	govde = Rect2(-64, -116, 128, 116)
	hiz = 0.5
	var goz := parca("GÖZLER", 30, Rect2(22, 2, 10, 12), Vector2(27, 6))
	var agiz := parca("AĞIZ", 36, Rect2(22, 16, 10, 12), Vector2(30, 22))
	gerek = {"yelpaze": agiz, "bomba": goz}
	ayar = {"yelpaze": {"adet": 5, "aci": 0.22, "v": 1.4, "tekrar": 3}, "bomba": {"sayi": 3}}
	saldiri_1 = ["yelpaze", "bomba", "hucum", "yelpaze"]
	saldiri_2 = ["yelpaze", "bomba", "yelpaze", "hucum", "bomba"]
	temas = {"hucum": [2]}
