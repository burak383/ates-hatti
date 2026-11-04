## Mid-boss of level 19, "KOVAN MUHAFIZI" ("Sideview Sci-Fi" mech by ansimuz,
## CC0, black and magenta): one of Demir Zihin's last machines, now the hive's
## door-keeper. EYE, then CORE.
extends GenelPatron


func _kur() -> void:
	boss_adi = "KOVAN MUHAFIZI"
	score = 12000
	serit = Serit.new("res://assets/v35/patron/kovan_muhafizi", 96, 2.0, Vector2(45, 95))
	add_child(serit)
	govde = Rect2(-40, -128, 80, 128)
	hiz = 1.5
	var goz := parca("GÖZ", 46, Rect2(39, 31, 16, 13), Vector2(47, 40))
	var cek := parca("ÇEKİRDEK", 58, Rect2(40, 45, 16, 14), Vector2(49, 51))
	gerek = {"ates": cek, "lazer": goz, "yelpaze": cek}
	ayar = {"ates": {"sayi": 6, "ara": 8, "hiz": 2}, "lazer": {"alcak": false},
		"yelpaze": {"adet": 6, "aci": 0.22, "v": 1.5, "tekrar": 2}}
	saldiri_1 = ["ates", "sicra", "lazer", "hucum", "yelpaze"]
	saldiri_2 = ["lazer", "sicra", "ates", "hucum", "yelpaze", "sicra"]
	temas = {"hucum": [2], "sicra": [2]}
