## Mid-boss of level 6, "İKİ AYAKLI" (art: "Sideview Sci-Fi" bipedal unit by
## ansimuz, CC0, in desert camouflage): stalks the pipe yard. Fires bursts
## from its nose gun, sprays a fan from its cockpit, leaps to your side
## (shockwaves) and charges. Its GUN and COCKPIT are shot to pieces.
extends GenelPatron


func _kur() -> void:
	boss_adi = "İKİ AYAKLI"
	score = 9000
	serit = Serit.new("res://assets/v2/patron/iki_ayakli", 80, 2.0, Vector2(38, 79))
	add_child(serit)
	# only the legs and the hull's belly stop bullets
	govde = Rect2(-34, -70, 68, 70)
	hiz = 1.5
	var top := parca("TOP", 18, Rect2(48, 45, 18, 12), Vector2(64, 51))
	var kok := parca("KOKPİT", 22, Rect2(35, 24, 25, 18), Vector2(52, 30))
	gerek = {"ates": top, "yelpaze": kok}
	ayar = {"ates": {"sayi": 4, "ara": 8, "hiz": 2}, "yelpaze": {"adet": 5, "aci": 0.24, "tekrar": 2}}
	saldiri_1 = ["ates", "sicra", "yelpaze", "hucum"]
	saldiri_2 = ["ates", "sicra", "yelpaze", "hucum", "sicra"]
	temas = {"hucum": [2], "sicra": [2]}
