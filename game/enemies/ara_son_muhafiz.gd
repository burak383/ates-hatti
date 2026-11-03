## Mid-boss of level 10, "SON MUHAFIZ" (art: "Sideview Sci-Fi" mech-unit by
## ansimuz, CC0, black armour and a red core): the core's last guard, a
## faster, angrier brother of the Kar Mekaniği. Bursts from its chest core,
## homing rockets from its eye, debris from the ceiling, leaps and charges.
extends GenelPatron


func _kur() -> void:
	boss_adi = "SON MUHAFIZ"
	score = 12000
	serit = Serit.new("res://assets/v2/patron/son_muhafiz", 96, 2.0, Vector2(45, 95))
	add_child(serit)
	govde = Rect2(-40, -128, 80, 128)
	hiz = 1.7
	var goz := parca("GÖZ", 30, Rect2(39, 31, 16, 13), Vector2(47, 40))
	var cek := parca("ÇEKİRDEK", 38, Rect2(40, 45, 16, 14), Vector2(49, 51))
	gerek = {"ates": cek, "fuze": goz, "yagmur": goz}
	ayar = {"ates": {"sayi": 7, "ara": 7, "hiz": 2}, "fuze": {"sayi": 3}}
	yagmur_attrs = 2
	saldiri_1 = ["ates", "sicra", "fuze", "hucum", "yagmur"]
	saldiri_2 = ["ates", "sicra", "hucum", "fuze", "sicra", "yagmur"]
	temas = {"hucum": [2], "sicra": [2]}
