## Mid-boss of level 7, "BATAKLIK YARATIĞI" (art: "Sideview Sci-Fi" alien
## walker by ansimuz, CC0, swamp green, 3x): crawls out of the bog. Charges,
## leaps on you (shockwaves), spits fans of acid from its MOUTH and calls the
## swamp wasps with the sac on its BACK. Shoot both to pieces.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "BATAKLIK YARATIĞI"
	puan = 9000
	# v4.0: met again in the 2nd stage (the sewers) it is Albastı, the hag of
	# the marshes the spores woke
	if dunya and dunya.bolum_no >= 12:
		boss_adi = "ALBASTI"
	# v5.11: Stable Diffusion ile çizildi, bacak animasyonu araclar/grafik/sd/serit_yap.py
	# (yuruyen_serit); yoksa eski hali. Albastı aynı çizimin soluk renklisi.
	var klasor:= "res://assets/v57/patron/" + ("albasti" if boss_adi == "ALBASTI" else "bataklik_yaratigi")
	serit = IskeletSerit.olustur(klasor, 120, 1.0, Vector2(60, 119))
	add_child(serit)
	govde = Rect2(-42, -60, 84, 60)
	hiz = 1.6
	# v5.53: zayıf nokta kutuları büyütüldü (AĞIZ 28x20 -> 36x26, SIRT 22x16 -> 30x22): NORMAL ölçümü 57 / 29 sn
	var agiz: PatronParcasi = parca("AĞIZ", 54, Rect2(41, 91, 36, 26), Vector2(59, 104))
	var sirt: PatronParcasi = parca("SIRT", 58, Rect2(49, 51, 30, 22), Vector2(63, 60))
	gerek = {"yelpaze": agiz, "cagir": sirt}
	ayar = {"yelpaze": {"adet": 5, "aci": 0.26, "v": 1.6, "tekrar": 2}}
	yardimci = "drone"
	saldiri_1 = ["hucum", "yelpaze", "sicra", "cagir", "yelpaze"]
	saldiri_2 = ["hucum", "yelpaze", "sicra", "hucum", "cagir"]
	temas = {"hucum": [2], "sicra": [2]}
