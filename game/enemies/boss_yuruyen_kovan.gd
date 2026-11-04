## Boss of level 12, "YÜRÜYEN KOVAN" ("Sideview Sci-Fi" bipedal unit by ansimuz,
## CC0, overgrown): an army walker the hive took over; the sacs on its back
## breed eye-wasps. Its GUN, the COCKPIT and the SACS.
extends GenelPatron


func _kur() -> void:
	boss_adi = "YÜRÜYEN KOVAN"
	son = true
	score = 20000
	serit = Serit.new("res://assets/v35/patron/yuruyen_kovan", 80, 2.0, Vector2(38, 79))
	add_child(serit)
	govde = Rect2(-50, -124, 100, 124)
	giris_tur = "sur"
	hiz = 1.1
	var top := parca("TOP", 34, Rect2(48, 45, 18, 12), Vector2(64, 51))
	var kese := parca("KESELER", 36, Rect2(10, 18, 30, 28), Vector2(22, 26))
	var kok := parca("KOKPİT", 46, Rect2(35, 24, 25, 18), Vector2(52, 30))
	kilit = {kok: [top]}
	gerek = {"ates": top, "cagir": kese, "yelpaze": kok, "bomba": kese}
	ayar = {"ates": {"sayi": 5, "ara": 9, "hiz": 1}, "yelpaze": {"adet": 6, "aci": 0.2, "v": 1.5, "tekrar": 2},
		"bomba": {"sayi": 3}}
	saldiri_1 = ["ates", "cagir", "hucum", "bomba", "yelpaze"]
	saldiri_2 = ["ates", "sicra", "bomba", "cagir", "yelpaze", "hucum"]
	temas = {"hucum": [2], "sicra": [2]}
