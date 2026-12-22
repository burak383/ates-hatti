## Mid-boss of level 6, "İKİ AYAKLI" (art: "Sideview Sci-Fi" bipedal unit by
## ansimuz, CC0, in desert camouflage): stalks the pipe yard. Fires bursts
## from its nose gun, sprays a fan from its cockpit, leaps to your side
## (shockwaves) and charges. Its GUN and COCKPIT are shot to pieces.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "İKİ AYAKLI"
	puan = 9000
	# v5.11: Stable Diffusion ile çizildi, bacak animasyonu araclar/grafik/sd/serit_yap.py
	# (yuruyen_serit); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/iki_ayakli", 96, 1.0, Vector2(48, 95))
	add_child(serit)
	# only the legs and the hull's belly stop bullets
	govde = Rect2(-34, -70, 68, 70)
	hiz = 1.5
	var top: PatronParcasi = parca("TOP", 36, Rect2(66, 47, 20, 18), Vector2(84, 61))
	kopuk[top] = Vector2(68, 56)
	var kok: PatronParcasi = parca("KOKPİT", 46, Rect2(30, 47, 24, 18), Vector2(42, 53))
	gerek = {"ates": top, "yelpaze": kok}
	ayar = {"ates": {"sayi": 4, "ara": 8, "hiz": 2}, "yelpaze": {"adet": 5, "aci": 0.24, "tekrar": 2}}
	saldiri_1 = ["ates", "sicra", "yelpaze", "hucum"]
	saldiri_2 = ["ates", "sicra", "yelpaze", "hucum", "sicra"]
	temas = {"hucum": [2], "sicra": [2]}
