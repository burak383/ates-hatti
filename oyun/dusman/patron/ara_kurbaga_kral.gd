## Mid-boss of level 14, "KURBAĞA KRAL" (frogman by Redshrike, Evert and
## Puffalotti, CC-BY): the oldest of the frogmen, crowned with coral. Leaps at
## you (shockwaves), charges with its trident. Its CROWN and its TRIDENT.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "KURBAĞA KRAL"
	puan = 9000
	# v5.11: Stable Diffusion ile çizildi, bacak animasyonu araclar/grafik/sd/serit_yap.py
	# (yuruyen_serit); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/kurbaga_kral", 110, 1.0, Vector2(55, 109))
	add_child(serit)
	govde = Rect2(-48, -78, 96, 78)
	gorunur_kutu = Rect2(-31, -91, 62, 88)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	hiz = 1.5
	var tac: PatronParcasi = parca("TAÇ", 40, Rect2(39, 16, 22, 12), Vector2(49, 20))
	var zip: PatronParcasi = parca("ZIPKIN", 46, Rect2(76, 18, 14, 18), Vector2(83, 22))
	gerek = {"ates": zip, "yelpaze": tac}
	ayar = {"ates": {"sayi": 3, "ara": 8, "hiz": 2}, "yelpaze": {"adet": 5, "aci": 0.3, "v": 1.3, "tekrar": 2}}
	saldiri_1 = ["sicra", "ates", "hucum", "yelpaze"]
	saldiri_2 = ["sicra", "hucum", "ates", "sicra", "yelpaze"]
	temas = {"hucum": [2], "sicra": [2]}
