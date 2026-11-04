## Boss of level 15, "ANA YENGEÇ" ("Warped Caves" crab by ansimuz, CC0, at 4x):
## the mother of the cave crabs, as big as a truck. Charges, leaps, snaps its
## claws; stones fall from the cave roof. LEFT CLAW, RIGHT CLAW, then the BODY.
extends GenelPatron


func _kur() -> void:
	boss_adi = "ANA YENGEÇ"
	son = true
	score = 22000
	serit = Serit.new("res://assets/v35/patron/ana_yengec", 48, 4.0, Vector2(23, 47))
	add_child(serit)
	govde = Rect2(-56, -100, 112, 100)
	hiz = 1.6
	var sol := parca("SOL KISKAÇ", 36, Rect2(9, 24, 10, 14), Vector2(12, 30))
	var sag := parca("SAĞ KISKAÇ", 36, Rect2(27, 24, 10, 14), Vector2(34, 30))
	var gov := parca("GÖVDE", 58, Rect2(15, 22, 16, 14), Vector2(23, 28))
	kilit = {gov: [sol, sag]}
	gerek = {"ates": sag, "bomba": sol, "yelpaze": gov}
	ayar = {"ates": {"sayi": 4, "ara": 9, "hiz": 2}, "bomba": {"sayi": 3},
		"yelpaze": {"adet": 6, "aci": 0.24, "v": 1.5, "tekrar": 2}}
	yagmur_attrs = 1
	saldiri_1 = ["hucum", "ates", "yagmur", "sicra", "bomba"]
	saldiri_2 = ["hucum", "sicra", "yelpaze", "yagmur", "ates", "hucum"]
	temas = {"hucum": [2], "sicra": [2]}
