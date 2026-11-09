## Mid-boss of level 5, "KAR MEKANİĞİ" (art: "Sideview Sci-Fi" mech-unit by
## ansimuz, CC0, recoloured frost-white): drops from the ice cliffs. Fires
## bursts from its chest core, stamps the floor so icicles fall from the
## roof (red marks show where), leaps to your side (shockwaves) and charges.
## Its EYE and CHEST CORE are shot to pieces one by one.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "KAR MEKANİĞİ"
	puan = 8000
	# v5.11: Stable Diffusion ile çizildi, bacak animasyonu araclar/grafik/sd/serit_yap.py
	# (yuruyen_serit); yoksa eski hali
	var yeni := ResourceLoader.exists("res://assets/v57/patron/kar_mekanigi/Idle.png")
	if yeni:
		serit = Serit.new("res://assets/v57/patron/kar_mekanigi", 146, 1.0, Vector2(73, 145))
	else:
		serit = Serit.new("res://assets/v2/patron/kar_mekanigi", 96, 2.0, Vector2(45, 95))
	add_child(serit)
	govde = Rect2(-40, -128, 80, 128)
	hiz = 1.3
	var goz: PatronParcasi = parca("GÖZ", 26, Rect2(61, 29, 20, 18), Vector2(71, 38)) if yeni \
		else parca("GÖZ", 26, Rect2(39, 31, 16, 13), Vector2(47, 40))
	var cek: PatronParcasi = parca("ÇEKİRDEK", 34, Rect2(61, 57, 20, 18), Vector2(71, 66)) if yeni \
		else parca("ÇEKİRDEK", 34, Rect2(40, 45, 16, 14), Vector2(49, 51))
	gerek = {"ates": cek, "yagmur": goz}
	ayar = {"ates": {"sayi": 5, "ara": 10, "hiz": 1}}
	saldiri_1 = ["ates", "yagmur", "sicra", "ates", "hucum"]
	saldiri_2 = ["ates", "yagmur", "sicra", "hucum", "yagmur"]
	temas = {"hucum": [2], "sicra": [2]}
