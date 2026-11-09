## Boss of level 15, "ANA YENGEÇ" ("Warped Caves" crab by ansimuz, CC0, at 4x):
## the mother of the cave crabs, as big as a truck. Charges, leaps, snaps its
## claws; stones fall from the cave roof. LEFT CLAW, RIGHT CLAW, then the BODY.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "ANA YENGEÇ"
	son = true
	puan = 22000
	# v5.10: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	var yeni := ResourceLoader.exists("res://assets/v57/patron/ana_yengec/Idle.png")
	if yeni:
		serit = Serit.new("res://assets/v57/patron/ana_yengec", 192, 1.0, Vector2(96, 190))
	else:
		serit = Serit.new("res://assets/v35/patron/ana_yengec", 48, 4.0, Vector2(23, 47))
	add_child(serit)
	govde = Rect2(-56, -100, 112, 100)
	hiz = 1.6
	var sol: PatronParcasi
	var sag: PatronParcasi
	var gov: PatronParcasi
	if yeni:
		sol = parca("SOL KISKAÇ", 36, Rect2(24, 41, 56, 56), Vector2(50, 59))
		sag = parca("SAĞ KISKAÇ", 36, Rect2(112, 41, 56, 56), Vector2(142, 59))
		gov = parca("GÖVDE", 58, Rect2(76, 97, 42, 40), Vector2(96, 127))
	else:
		sol = parca("SOL KISKAÇ", 36, Rect2(9, 24, 10, 14), Vector2(12, 30))
		sag = parca("SAĞ KISKAÇ", 36, Rect2(27, 24, 10, 14), Vector2(34, 30))
		gov = parca("GÖVDE", 58, Rect2(15, 22, 16, 14), Vector2(23, 28))
	kilit = {gov: [sol, sag]}
	gerek = {"ates": sag, "bomba": sol, "yelpaze": gov}
	ayar = {"ates": {"sayi": 4, "ara": 9, "hiz": 2}, "bomba": {"sayi": 3},
		"yelpaze": {"adet": 6, "aci": 0.24, "v": 1.5, "tekrar": 2}}
	yagmur_attrs = 1
	saldiri_1 = ["hucum", "ates", "yagmur", "sicra", "bomba"]
	saldiri_2 = ["hucum", "sicra", "yelpaze", "yagmur", "ates", "hucum"]
	temas = {"hucum": [2], "sicra": [2]}
