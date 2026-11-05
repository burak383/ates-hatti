## Mid-boss of level 7, "BATAKLIK YARATIĞI" (art: "Sideview Sci-Fi" alien
## walker by ansimuz, CC0, swamp green, 3x): crawls out of the bog. Charges,
## leaps on you (shockwaves), spits fans of acid from its MOUTH and calls the
## swamp wasps with the sac on its BACK. Shoot both to pieces.
extends GenelPatron


func _kur() -> void:
	boss_adi = "BATAKLIK YARATIĞI"
	score = 9000
	var resim := "res://assets/v2/patron/bataklik_yaratigi"
	# v4.0: met again in the 2nd stage (the sewers) it is Albastı, the hag of
	# the marshes the spores woke
	if level and level.bolum_no >= 11:
		boss_adi = "ALBASTI"
		resim = "res://assets/v40/patron/albasti"
	serit = Serit.new(resim, 60, 3.0, Vector2(32, 57))
	add_child(serit)
	govde = Rect2(-42, -60, 84, 60)
	hiz = 1.6
	var agiz := parca("AĞIZ", 54, Rect2(33, 29, 15, 14), Vector2(46, 37))
	var sirt := parca("SIRT", 58, Rect2(18, 27, 15, 13), Vector2(25, 30))
	gerek = {"yelpaze": agiz, "cagir": sirt}
	ayar = {"yelpaze": {"adet": 5, "aci": 0.26, "v": 1.6, "tekrar": 2}}
	yardimci = "drone"
	saldiri_1 = ["hucum", "yelpaze", "sicra", "cagir", "yelpaze"]
	saldiri_2 = ["hucum", "yelpaze", "sicra", "hucum", "cagir"]
	temas = {"hucum": [2], "sicra": [2]}
